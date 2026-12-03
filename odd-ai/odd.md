# BOUNDARYBOAR V4 — ODD description of the VisualWorks implementation

*ODD protocol (Grimm et al. 2006, 2010, 2020) written from the source code of the Cormas/VisualWorks model `BOUNDARYBOAR_V4.pst` (last saved on 2 December 2026, VisualWorks 7.6, written for Cormas kernel 2025.4.5), and of the Cormas kernel it runs on.*

**How to read this document**

* **Sections 1 to 11 describe what the V4 code does**, not what it was probably meant to do. Every equation, threshold, value and the order of execution come from the code. Where the two seem to differ, the code is described and the place is marked ⚠. All these places are collected in §8.
* **Section 12** explains what has to be implemented differently in Cormas Pharo, and what the existing Pharo port must change to become V4.
* **Section 13** gives recommendations for improving the model. Nothing of sections 12 and 13 is mixed into the description.
* Numbers marked **[replica]** come from an independent Python re-implementation written from this description and the code, on the V4 data files. VisualWorks could not be run for this document, so they are not yet checked against a VisualWorks run.
* Smalltalk names are kept as they are in the code, including their spelling. `Class>>selector` is an instance method.

## Contents

1. Purpose and patterns
2. Entities, state variables and scales
3. Process overview and scheduling
4. Design concepts
5. Initialization
6. Input data
7. Submodels
8. Implementation notes and known quirks
9. Parameter reference table
10. Output variables (probes) and map views
11. Pseudo-code and reference results
12. **What has to be implemented differently in Cormas Pharo**
13. **Recommendations for improving the model**

### What changed since the previous version of this document

The previous version described V3 as it was on 19 November 2026. Main differences in V4:

| topic | V3 (previous document) | V4 (this document) |
|---|---|---|
| farmers | measured damage, asked for fences, installed permanent fences, set up stands, asked the DDTM | **passive**: created, but take no action; a model parameter `farmerProtection` is stored in `fence` and has no effect ⚠ |
| hunting federation | fence budget | no budget, no action |
| hunting groups | had a satisfaction | no satisfaction |
| Montpellier hunting ban in 2018 | in `chooseScenarios` | removed; bans can only be set by hand |
| city policies | always decided by the cities from 2019 | only if `autonomousCityPolicy` is true; **false by default** |
| urban vegetation | function of tree and grass cover | one value per plot, `vegetIndex`, read from the cover table; it scales K only, no longer r |
| brush-cutting | moved .05 from trees to grass, on plots above a threshold, free | lowers `vegetIndex` by .1, on all built plots with vegetation, at a growing cost |
| modifier weights | different for each food source | .25 for K, .5 for r, −1 for fences |
| feeding intensity | associations came too late to count | associations are created first and **count** |
| dispersal | boars stopped everywhere were lost; permeability applied once | dispersal conserves the population; permeability is **applied twice** ⚠ |
| DDTM | hunts never killed and piled up; requests of cities and farmers | hunts kill and last one year; requests of cities only |
| randomness | one random draw (fences) | none: the model is deterministic |
| shrub encroachment, `coverPolicy` | present, rate 0 | removed |
| step method | `stepEvolutionFrom90Auto:` and a broken manual one | one method, `stepEvolutionFrom90:` |

---

## 1. Purpose and patterns

**Purpose.** BOUNDARYBOAR is a spatially explicit agent-based model of **wild boar (*Sus scrofa*) populations at the rural–urban interface** of a French Mediterranean metropolis. Two landscapes are provided, Montpellier (the working one) and Nîmes (⚠ it cannot be initialised in V4, §8.1), and a toy landscape of seven cells. The model couples:

* a **habitat**: land cover observed from 1990 to 2018 and extrapolated afterwards, yearly acorn production, and urban resources (waste, feeding by residents, urban vegetation). They give each cell a growth rate *r* and a carrying capacity *K*;
* a **boar population** per cell, which grows, disperses when it is crowded or hunted, and is killed by hunting and by cars. Roads, highways and rivers on the edges between cells slow, stop or attract boars;
* **management**: driven hunts of local hunting groups, and interventions of the State services (DDTM): driven hunts, stands and traps;
* **society**: residents' associations, municipalities, inter-municipal bodies, farmers and a hunting federation. In V4, only associations, municipalities and, if they are set by hand, inter-municipal bodies influence the dynamics.

It is meant to study how decisions made within **administrative and physical boundaries** shape the colonisation of urban areas by boars and the conflicts that follow.

**Patterns.** The code contains no calibration target. The probes suggest the patterns looked at: the number of boars in total and in towns, the hunting bag, road collisions, and local numbers near Montferrier and along the Mosson.

---

## 2. Entities, state variables and scales

![Class diagram](img/01_class_diagram.png)

### 2.1 Space

* A grid of **flat-top hexagons** (`Plot`), each with at most 6 neighbours, **closed** (no wrap-around).
  * Montpellier: 17 rows × 24 columns = **408 plots**.
  * Nîmes: 15 × 20 = **300 plots**.
  * Example: 3 × 3 without the two bottom corners = **7 plots**, a centre (id 5) and its six neighbours.
* The size of a plot is not in the code. All quantities are per plot.
* Rows and columns start at 1. **Odd columns are shifted half a cell down.** Ids are row-major: `id = (row − 1) · columns + column`.

| neighbour | even column *c* | odd column *c* | index in `neighbourhood` |
|---|---|---|---|
| NW | (r−1, c−1) | (r, c−1)   | 1 |
| SW | (r, c−1)   | (r+1, c−1) | 2 |
| S  | (r+1, c)   | (r+1, c)   | 3 |
| SE | (r, c+1)   | (r+1, c+1) | 4 |
| NE | (r−1, c+1) | (r, c+1)   | 5 |
| N  | (r−1, c)   | (r−1, c)   | 6 |

`Plot>>neighbourN`, `neighbourNE`… read the neighbourhood by these indexes. ⚠ They are only right with the neighbour order of kernel 2025.4.5 (§8.2).

![Hexagonal grid](img/04_hex_grid.png)

![Montpellier in 1990](img/07_map_mtp_1990.png)

![Montpellier in 2018](img/07_map_mtp_2018.png)

### 2.2 Time

* One step is **one year**, `t = year − 1990`. Initialisation is t = 0 (1990) and the first step is t = 1.
* Land cover follows observed maps until t = 28 (2018) and is extrapolated afterwards.
* The acorn series ends at t = 38. A run must stop at **t = 38** (2028): the next step raises an error (key not found).
* Cities and the DDTM act only when **t > 28**. Local hunting groups act every year.

![Timeline](img/08_timeline_acorns.png)

### 2.3 State variables

Defaults are in brackets. Variables that are declared but never used are listed in §8.7.

#### Plot

| variable | type | meaning |
|---|---|---|
| `cityName`, `cityTerritory` | text, CityTerritory | municipality |
| `administrativeName`, `administrativeTerritory` | text, AdministrativeTerritory | inter-municipal body, such as `MMM` (Montpellier Méditerranée Métropole) |
| `huntingUnit` | HuntingUnit | hunting unit (the name read from the table, then replaced by the aggregate) |
| `humanPopDensity` | category | `urbanDense`, `urbanSemiDense`, `ruralLowToVeryLow`, `noPop` |
| `livingStandard` | category | `veryLow`, `low`, `medium`, `high`, `veryHigh`, `NA` |
| `wasteAccessibility`, `initWasteAccessibility` | [0, 1] | access of boars to household waste, now and before any policy |
| `feedingIntensity`, `initFeedingIntensity` | [0, 1] | feeding of boars by residents, now and before any policy |
| `grainFeedingIntensity` | [0] | feeding with grain by hunters; never changed |
| `fenceIntensity` | [0] | mean protection of the farms of the plot; never changed ⚠ (§8.1) |
| `edgeN` … `edgeNW` | text | codes of the linear features on each edge: `R` road, `H` highway, `W` river, and combinations such as `RHW` |
| `arcs` | direction → (type → Arc) | the arcs on each edge, at most one of each type; an arc is shared by the two plots |
| `nbDDTMInterventionCity` | integer [0] | number of DDTM interventions so far |
| `currentMainCover` | cover type | the type with the largest fraction |
| `cover`, `popBoar` | Cover, PopBoar | one of each per plot |
| `natura`, `placeName` | boolean, text | read from the table, not used by the dynamics |

#### Cover (one per Plot)

| variable | meaning |
|---|---|
| `currentCover` | fraction of the plot for each of the 8 types `City, IndusZone, OpenLand, Forest, Agri, Wetland, Sea, BurntArea` |
| `history` | observed fractions at the horizons `#ninety`, `#twoThousand`, `#six`, `#twelve`, `#eighteen` (1990, 2000, 2006, 2012, 2018) |
| `evolutionSpeed` | yearly change of each fraction for the periods `v1` … `v4` between the horizons, and `v5` (after 2018) = `v4` |
| `vegetIndex`, `initVegetIndex` | how much the vegetation inside the urban fabric makes it a habitat, now and at the start |
| `agriComposition` | shares of `wine`, `grain` and `vegetables` in the farmland |
| `nbOfBrushcutting` [0], `brushcuttingYear` | record of brush-cutting |

Shared by all covers (class side): `r` = .4, `k` = 20, `rRefByCover`, `kRefByCover`, `modifiersByCover`, `modifiersValuesByParameter`, `acornSeries`, `acornAvailability` (the value of the year), `maxAcornUrbanReduction` = .7.

#### PopBoar (one per Plot)

| variable | meaning |
|---|---|
| `size` (*N* below) | number of boars, a real number |
| `previousSize` | *N* before the growth of the step (for the map of changes) |
| `nbArriving`, `nbLeaving` | flows of the dispersal in progress |

Class side (`popDynamicsParameters`): θ = `thetaDensityDep` = 1.5, `maxDispRateDensity` = .1, `speedDispRateDensity` = 5.

#### Arcs and nodes

Arcs lie on the edges between plots, from one `Node` to another, placed on the corners of a plot (Figure above). Node classes: `RoadNode`, `HighwayNode`, `RiverNode`.

| class | `permeability` | other variables |
|---|---|---|
| `Road` | .5 | `mortalityDispersion` .05, `mortalityNeighbors` .005, `collision` (boars killed in the step) |
| `Highway` | 0 | — |
| `River` | 1 | `attractivityRate` 1 |

#### Aggregates

They are sets of **contiguous** plots (or territories) that share a name. A name whose plots do not touch gives several aggregates, each with its own manager.

| aggregate | made of | manager | other variables |
|---|---|---|---|
| `CityTerritory` | plots with the same `cityName` | one `City` | `name`, `administrativeName`, `administrativeTerritory` |
| `AdministrativeTerritory` | CityTerritories with the same `administrativeName` | one `AdministrativeEntity` | `name` |
| `HuntingUnit` | plots with the same hunting unit | one `LocalHuntingGroup` | `name`, `tenYearsBagCount` (bags of driven hunts, at most the last 10 years) |

#### Human agents

| agent | number | state | role in V4 |
|---|---|---|---|
| `NeighborhoodAsso` | one per plot with City > .3 **in 2018** | `profil` = shares of `coexistence`, `ambivalent`, `worried`; `satisfaction`; `satisfactionHistory` (3 years); `interventionSatThreshold` [.9] | perceives boars, complains |
| `City` | one per CityTerritory | `wastePolicy`, `feedingPolicy` [0] in {0, .25, .5, .75, 1}; `nbBrushcuttingCampaigns` [0]; `huntingAllowed` [true] | asks the DDTM; chooses policies only with `autonomousCityPolicy` |
| `AdministrativeEntity` | one per AdministrativeTerritory | `huntingAllowed` [true], `coordination` [false] | acts only if one of them is changed by hand |
| `LocalHuntingGroup` | one per HuntingUnit | `huntingCapacity` (number of huntable plots) | organises driven hunts |
| `DDTM` | 1 | `interventionCapacity` = 5, `cityRequest` (plots) | intervenes in towns |
| `Farmer`: `Wine`, `Grain`, `Vegetable` | 0 to 4 per plot with farmland in 1990 (up to 7 in Nîmes) | `representedSurface`, `fence` (= `farmerProtection`) | none |
| `HuntingFederation` | 1 | `components` (the hunting groups) | none |

#### Regulations (located on a Plot)

Each has an `organizer`, a `lethality`, a `dispersionPressure` and `nbBoarsKilled` [0].

| class | `lethality` | `dispersionPressure` | created by | lasts |
|---|---|---|---|---|
| `Driven` (driven hunt, *battue*) | .1 | .3 | LocalHuntingGroup | until the group removes it |
| `Driven` | .1 | .3 | DDTM | the year |
| `Stand` (*affût*) | .4 | .1 | DDTM | the year |
| `Trapping` | .7 | .05 | DDTM | the year |

`DDTMRegulation` is a marker that shows where the DDTM intervened.

#### Model parameters

| parameter | default | effect |
|---|---|---|
| `autonomousCityPolicy` | false | cities choose their own policies from 2019 (§7.8) |
| `fixAcorn` | false | meant to keep acorns constant; **no effect** ⚠ (§8.1) |
| `farmerProtection` | 0 | meant to protect farmland; **no effect** ⚠ (§8.1) |

---

## 3. Process overview and scheduling

The step method is `stepEvolutionFrom90: t`. Agents of a class act one after the other in the order of their collection, never in random order.

![Schedule](img/02_schedule.png)

```
stepEvolutionFrom90(t):
 0  delete every Trapping; every Driven whose organizer is not a LocalHuntingGroup; every Stand;
    every DDTMRegulation. Road.collision := 0. DDTM.cityRequest := empty
 1  unless fixAcorn: acornAvailability := acornSeries[t]                        §7.1
 2  coverEvolution(t), which also sets acornAvailability := acornSeries[t]      §7.2
 3  every PopBoar: previousSize := N; then every PopBoar grows                  §7.4
 4  density-driven dispersal, synchronous                                       §7.5
 5  every NeighborhoodAsso: satisfaction, history                               §7.7
    if t > 28:
 6     applyCityPolicies                                                        §7.8
 7     every City: requestHuntDDTM                                              §7.9
 8     the DDTM organises its interventions                                     §7.9
 9  every LocalHuntingGroup updates its driven hunts                            §7.10
10  boarMortality                                                               §7.6
11  hunting-driven dispersal, synchronous                                       §7.5
    after the step, the kernel puts the new agents into the collections of the model
```

Two consequences of this order:

* *r*, *K*, saturation and attractivity are computed from the current state each time they are needed. There is no cached value.
* ⚠ A driven hunt created by a hunting group in step 9 is not yet in `theDrivens` in step 10. It kills nothing in its first year, but it already scares boars in step 11 (§8.3).

`stepExample`, for the example landscape, only resets the road collisions and does steps 3, 4, 10 and 11, with constant land cover and acorns (.5).

---

## 4. Design concepts

* **Basic principles.** Theta-logistic growth, with *r* and *K* from the composition of the habitat. Dispersal that rises exponentially with saturation and is filtered by barriers. Disturbance by hunting as a second cause of dispersal. Food from people and vegetation in towns attract boars, and a good acorn year keeps them in the woods.
* **Emergence.** The spread of boars, their presence in towns, hunting bags, collisions, the place of hunts and interventions and, with `autonomousCityPolicy`, the policies of cities.
* **Adaptation.** Hunting groups move their least efficient hunts to the plots with the most boars. Autonomous cities choose the policy with the best projected effect, net of its cost.
* **Objectives.** Autonomous cities: projected reduction of urban boars − .05 × cost. Hunting groups: hunt where boars are the most numerous.
* **Learning.** None. `tenYearsBagCount` and `satisfactionHistory` are recorded but no decision uses them.
* **Prediction.** Autonomous cities project the urban boars of next year by growth alone, without dispersal or mortality (§7.8).
* **Sensing.** Associations perceive how full of boars the urban part of their plot is. Cities see the associations and plots of their territory. Hunting groups know the boars of each plot of their unit. The DDTM knows how saturated each requested plot is.
* **Interaction.** Boars interact through the saturation and attractivity of neighbouring plots. People act on boars through the habitat (waste, feeding, vegetation) and through regulations (mortality and disturbance). Associations trigger the requests of their city to the DDTM.

  ![Interactions](img/06_decisions.png)

* **Stochasticity.** None. The code contains no random draw. Two runs with the same data and parameters can differ only through the order of elements that compare as equal (§8.4).
* **Collectives.** The three kinds of aggregates and their managers, and the federation of hunting groups.
* **Observation.** Probes and map views, §10.

---

## 5. Initialization

`initMtp90` and `initNimes90` run `initSpace…: #ninety` and then `initAgents`.

### 5.1 Space

1. `Plot initialize`: weights of waste (density .6, living standard .4) and of feeding (density .3, coexistence .7).
2. **Plots** from the plot table: grid size = the largest row and column; names, categories and edge codes of each plot.
3. **Covers** from the cover table. For each plot:
   1. `history[horizon][type]` from the columns `cover<Type>_<90|00|06|12|18>`;
   2. `currentCover := history[#ninety]` and `currentMainCover` (the first type met with the largest fraction; there is no tie in either landscape);
   3. `agriComposition` from `wine`, `grain`, `vegetable` (empty = 0);
   4. `vegetIndex` and `initVegetIndex` from the column `vegetIndex` (⚠ missing from `coverNimes.csv`, which stops the initialisation);
   5. `evolutionSpeed`: for consecutive horizons, `v_i[type] = (next − previous) / (number of years)`, with 10, 6, 6 and 6 years; `v5 := copy of v4`.
4. `Cover initialize`: reference tables, modifiers, acorn series (§9), and `acornAvailability := acornSeries[0]` = .5.
5. **Aggregates**: CityTerritories, AdministrativeTerritories, HuntingUnits (§2.3).
6. The space window is opened.
7. **Arcs**: for each plot in order of id, for N, NE, SE, S, SW, NW, for each letter of the edge code: if the neighbour exists and the edge has no arc of this type yet, create it between the two corners of the edge and store it on both plots. Each edge of the map gets one arc per type, although the table gives it on both sides.

### 5.2 Agents (`initAgents`)

1. **NeighborhoodAssos**: one on each plot whose **2018** City fraction is above .3.
   * `administrativeName = 'MMM'`: coexistence .5, ambivalent .2, worried .3.
   * Elsewhere: coexistence .1, ambivalent .5, worried .4.
2. **PopBoars**. If the main cover of the plot or of one of its neighbours is `City` or `IndusZone`, `N₀ = 0`. Otherwise
   `N₀ = 20 · (Forest · 1.5 · .02 + OpenLand · .8 · .01)`, for example .6 boar on a plot of pure forest. Montpellier starts with **30.9 boars** in all [replica].
3. **Waste and feeding** of each plot, §7.3. They were already computed in §5.1, before associations existed; this second time the coexistence of residents counts.
4. Satisfaction of each association, recorded in its history.
5. **Cities**, one per CityTerritory, with all policies at 0.
6. **AdministrativeEntities**, one per AdministrativeTerritory.
7. **Farmers**. For each plot with a 1990 Agri fraction *A* > 0: `total = 1 + floor(A · 2)`. For each crop with a share *p* ≥ .05: `n = max(1, round(p · total))` farmers of its class, each with `representedSurface = p · A / n` and `fence = farmerProtection`.
8. **DDTM**, with a capacity of 5. **HuntingFederation**. **LocalHuntingGroups**, one per HuntingUnit.

There is no regulation at t = 0.

| landscape | plots | cities | administrative territories | hunting units | associations | farmers (wine, grain, vegetables) | arcs (road, highway, river) |
|---|---|---|---|---|---|---|---|
| Montpellier | 408 | 92 | 7 | 5 | 53 (36 in MMM) | 560 (320, 182, 58) | 187, 62, 101 |
| Nîmes (if it could be initialised) | 300 | 72 (70 names) | 10 (8 names) | 6 | 42 (none in MMM) | 798 (329, 295, 174) | 182, 66, 66 |

### 5.3 Example landscape (`initExample`)

`exPlot.csv` and `exCover.csv` on a 3 × 3 grid, from which the plots (3, 1) and (3, 3) are removed. The plot with id 5 (row 2, column 2) has **20 boars** and the others 0. There is no population, no town and no association. Two other tables can replace them by changing the file name in `initSpaceExample:`: `exPlotRoads.csv` (roads on some edges) and `exCoverForest.csv` (forest everywhere).

---

## 6. Input data

Text tables in the `data` folder, separated by `;`, with a header. Numbers of the cover tables have a decimal comma. An empty field is read as nil.

### 6.1 Plot tables (`plotMtpBis.csv`, `plotNimes.csv`, `exPlot.csv`, `exPlotRoads.csv`)

```
fid;rowIndex;colIndex;natura;huntingUnit;edgeN;edgeNE;edgeSE;edgeS;edgeSW;edgeNW;placeName;humanPopDensity;livingStandard;cityTerritory;administrativeTerritory
```

The two last columns are swapped in `plotNimes.csv`; they are read by name. This file is encoded in Latin-1. Edge codes are the same on both sides of every inner edge.

### 6.2 Cover tables (`coverMtpBis.csv`, `exCover.csv`, `exCoverForest.csv`, `coverNimes.csv`)

```
fid;rowIndex;colIndex;
coverCity_90;coverIndusZone_90;coverOpenLand_90;coverForest_90;coverAgri_90;coverWetland_90;coverSea_90;coverBurntArea_90;
… the same 8 columns for _00, _06, _12 and _18 …
treeCity;grassCity;vegetIndex;wine;grain;vegetable
```

* `treeCity` and `grassCity` are no longer read. `vegetIndex` is filled in for the 408 plots of Montpellier, from 0 to .780.
* ⚠ `coverNimes.csv` has **no `vegetIndex` column**.
* In the Montpellier table the fractions of a plot sum to between .99 and **1.08**; 34 plots are above 1 in 2018.

![vegetIndex, K and boars in 2018](img/12_map_mtp_2018_boars.png)

### 6.3 Acorn series (in the code)

```
t : 0   1   2   3   4   5   6   7   8   9  10  11  12  13  14  15  16  17  18  19
a : .5  .6  .4  .5  .6  .5  .7  .5  .4  .5  .6  .4  .8  .5  .3  .7  .9  .4  .5  .8
t : 20  21  22  23  24  25  26  27  28  29  30  31  32  33  34  35  36  37  38
a : .3  .9  .4  .6  1.0 .2  .8  .3  .5  .9  .2  .8  .3  1.0 .2  .9  .4  .2  1.0
```

---

## 7. Submodels

*p_c* is the current fraction of cover type *c*, *a* is `acornAvailability`, `clamp(x, lo, hi) = min(max(x, lo), hi)`.

### 7.1 Acorns

One value for the whole map, `acornSeries[t]`.

### 7.2 Land cover (`coverEvolution: t`)

```
v = v1 if t ≤ 10;  v2 if t ≤ 16;  v3 if t ≤ 22;  v4 if t ≤ 28;  v5 if t ≤ 38;  none after
for each Cover, with speed = evolutionSpeed[v]:
    new_c = clamp(p_c + speed_c, 0, 1)                      for each type c
    if total = Σ new_c > 1:                                 the types that grow give the excess back
        for each c with speed_c > 0:
            new_c −= (total − 1) · speed_c / Σ{speed > 0}
    currentCover := new
if t is 10, 16, 22 or 28:   currentCover := copy of the observed map of 2000, 2006, 2012 or 2018
currentMainCover := type with the largest fraction
acornAvailability := acornSeries[t]
```

A total below 1 is left as it is. ⚠ Where the observed fractions already sum to more than 1, a growing type can become slightly negative (§8.5).

### 7.3 Habitat: *r* and *K*

![Habitat](img/05_habitat.png)

**Waste and feeding**, computed at initialisation and changed later only by city policies:

| `humanPopDensity` | density score for waste | density score for feeding |
|---|---|---|
| `urbanDense` | 1 | 1 |
| `urbanSemiDense` | .8 | .6 |
| `ruralLowToVeryLow` | .5 | .3 |
| other | 0 | 0 |

| `livingStandard` | `veryLow` | `low` | `medium` | `high` | `veryHigh` | other |
|---|---|---|---|---|---|---|
| living score | 1 | .8 | .6 | .4 | .2 | 0 |

```
initWasteAccessibility = min(1, .6 · densityScore + .4 · livingScore)
initFeedingIntensity   = min(1, .3 · feedingDensityScore + .7 · coexistence)
```

`coexistence` is the share of this profile in the association of the plot (.5 in MMM, .1 elsewhere), and 0 without an association.

**Base value of each type.** It is 0 when p_c ≤ 0, and otherwise:

| c | base for K | base for r | modifiers |
|---|---|---|---|
| Forest | 1.5 | 1 | acornAvailability, grainFeedingIntensity |
| OpenLand | .8 | .9 | acornAvailability, grainFeedingIntensity |
| Agri | .4 | .9 | acornAvailability, grainFeedingIntensity, fenceIntensity |
| Wetland | .5 | .8 | acornAvailability, grainFeedingIntensity |
| City | .2 · `vegetIndex` | .7 | wasteAccessibility, feedingIntensity |
| IndusZone | .1 · `vegetIndex` | .5 | wasteAccessibility |
| BurntArea | 0 | .2 | — |
| Sea | 0 | 0 | — |

| modifier | weight for K | weight for r | value |
|---|---|---|---|
| `acornAvailability` | .25 | .5 | the same everywhere |
| `grainFeedingIntensity` | .25 | .5 | always 0 |
| `wasteAccessibility` | .25 | .5 | of the plot |
| `feedingIntensity` | .25 | .5 | of the plot |
| `fenceIntensity` | −1 | −1 | always 0 ⚠ |

```
value_c(X)       = p_c · base_c(X) · Π over modifiers m of (1 + clamp(x_m · weight(X, m), −1, 1))
habitatQuality   = Σ_c value_c(K)          K = 20 · habitatQuality        (carryingCapacity)
habitatPotential = Σ_c value_c(r)          r = .4 · habitatPotential      (growthPotential)
```

A plot of pure forest with a = .5 has K = 20 · 1.5 · 1.125 = **33.75** and r = .4 · 1.25 = **.5**.

**Derived quantities**

```
saturation s      = clamp(N / K, 0, 1);  1 if K ≤ 0
attractivity      = K · (1 − s) · (1 + attractivityRate of a river on any edge of the plot, or 0)
urbanUseFactor    = 1 − .7 · a²
urbanBoars        = N · value_City(K) / habitatQuality · urbanUseFactor        (0 if habitatQuality ≤ 0)
maxUrbanBoars     = K · value_City(K) / habitatQuality · urbanUseFactor        (0 if habitatQuality ≤ 0)
isSuitableForBoar    : K > 0
isSuitableForHunting : K > 0 and p_City + p_IndusZone < .5
isHuntable           : isSuitableForHunting and the City of the plot has huntingAllowed
```

### 7.4 Growth

All PopBoars first store `previousSize := N`. Then, where K > 0:

```
N := N + r · N · (1 − (N / K)^1.5)
```

Where K ≤ 0, N does not change. ⚠ The method ends with `N < 0 ifTrue: [N := 0]`, but this only changes a local variable, so N can become negative until the dispersal that follows (§8.5).

![Response functions](img/09_response_functions.png)

### 7.5 Dispersal

![Dispersal](img/03_dispersal.png)

All PopBoars compute their flows from the same state (`repartition: pressure`), then all apply them (`dispersion`). For one PopBoar with N > 0:

1. **Candidates.**
   * Density: `C = min(N, N · D · H)`, with `D = .1 · (e^(5s) − 1) / (e^5 − 1)` and H = the mean of `1 − s_n` over the existing neighbours (0 without neighbours).
   * Hunting: `C = min(N, N · Σ dispersionPressure)` over the Drivens, Trappings and Stands on the plot.
2. **Welcoming directions**: the neighbour exists, K_n > 0 and s_n ≤ s.
3. **Split**: `flow_dir = C · attractivity_n / Σ attractivity` over the welcoming directions. Nobody leaves if the sum is 0.
4. **Arcs** (`stoppedByArc:for:`). For each direction, with x the boars still moving, for each arc of the edge (in the order of a hashed dictionary ⚠):

   ```
   stopped += x · (1 − permeability);     x := x − x · (1 − permeability)
   if Road:  killed := x · permeability · .05;   road.collision += killed
             x := x · permeability · (1 − .05)
   else:     x := x · permeability
   ```

   ⚠ The permeability is applied **twice**. Of 100 boars that meet a road, 50 are stopped, 1.25 are counted as killed and 23.75 cross. The remaining 25 appear in no account.
5. **Escape**: the boars stopped in all directions are shared equally between the welcoming directions where nobody was stopped, without meeting the arcs of these edges again. A direction that received no boar in point 3 counts as one where nobody was stopped, even if a road or highway lies there. If there is no such direction, the stopped boars do not move.
6. `nbLeaving += Σ` of the flows that arrive, and `nbArriving` of each neighbour grows by its flow.

Then, for every PopBoar, `N := max(0, N − nbLeaving + nbArriving)`.

Since only the boars that arrive are subtracted, **dispersal conserves the population**. The boars counted as killed on the road, those lost in the double permeability and those stopped without escape all stay at home, alive.

![Crossing an edge](img/10_road_crossing.png)

| arcs on the edge | stopped | counted as killed | cross |
|---|---|---|---|
| none, or river | 0 | 0 | 1 |
| road, or road and river | .5 | .0125 | .2375 |
| highway (with or without a river) | 1 | 0 | 0 |
| highway then road | 1 | 0 | 0 |
| road then highway | .7375 | .0125 | 0 |

### 7.6 Mortality (`boarMortality`)

```
1  every Driven in theDrivens:  nbBoarsKilled := N · .1
2  every HuntingUnit: append Σ nbBoarsKilled of all the Drivens on its plots to tenYearsBagCount (last 10)
3  every PopBoar:  N := max(0, N − Σ nbBoarsKilled of the Drivens on its plot)
4  every Stand in theStands:  nbBoarsKilled := min(N, N · .4);   then every PopBoar loses its kills
5  every Trapping in theTrappings:  nbBoarsKilled := N · .7;     then every PopBoar loses its kills
6  every PopBoar, for each of its 6 edges with a Road:  killed = N · .005;  collision += killed;  N −= killed
```

* Regulations of the same kind on a plot all kill from the same N. Two Drivens kill .2 N.
* The drivens of the DDTM count in the bag of the hunting unit.
* A road kills on **both** sides, since it belongs to the edges of both plots. The effects of several edges follow each other: a plot with roads on two edges loses 1 − .995².
* `roadCollision` adds these deaths, which are real, to the crossings of §7.5, which are only counted.

### 7.7 Neighbourhood associations

```
preferredSaturation = .5 · coexistence + .2 · ambivalent + 0 · worried       = .29 in MMM, .15 elsewhere
perceivedSaturation = urbanBoars / maxUrbanBoars                             (0 if both are 0)
satisfaction        = clamp(1 − |perceivedSaturation − preferredSaturation|, 0, 1)
```

`value_City(K)`, `habitatQuality` and `urbanUseFactor` cancel out, so `perceivedSaturation` **is simply N / K**, not capped at 1. The last 3 satisfactions are kept in `satisfactionHistory`.

### 7.8 City policies (`applyCityPolicies`, t > 28)

```
1  if autonomousCityPolicy:  every City: decidePolicy
2  every AdministrativeEntity:
      every City of the territory with huntingAllowed takes the huntingAllowed of the entity
      if coordination:  for wastePolicy, then feedingPolicy:
          max = highest level of the cities of the territory
          each city below max − .25 is raised to max − .25
3  every City:  feedingIntensity   := initFeedingIntensity   · (1 − feedingPolicy)     on all its plots
                wasteAccessibility := initWasteAccessibility · (1 − wastePolicy)       on all its plots
                if not autonomousCityPolicy and nbBrushcuttingCampaigns = 1:
                    brush-cut the whole territory     ⚠ raises an error, §8.1
```

**By default all policies are 0**, `autonomousCityPolicy` is false, hunting is allowed and there is no coordination, so none of this changes anything.

**`City>>decidePolicy`**

```
stop unless some association has satisfaction < .6 and perceivedSaturation > preferredSaturation
scenarios = waste if wastePolicy < 1;  feeding if feedingPolicy < 1;  brushcutting if there are priority plots
baseline  = projected urban boars without change
score(s)  = baseline − projected urban boars with s − .05 · cost(s)
take the scenario with the highest score, if it is above 0  (the first one if equal):
   waste:        wastePolicy   += .25
   feeding:      feedingPolicy += .25
   brushcutting: nbBrushcuttingCampaigns += 1; brush-cut the priority plots
```

A city makes at most one choice a year, and no policy ever goes down.

*Costs.* `policyCosts` = {.25 → 1, .5 → 2, .75 → 4, 1 → 8}. Waste and feeding cost the value of their next level. Brush-cutting costs the mean, over the priority plots, of `policyCosts` interpolated at the share of vegetation already cut, `(initVegetIndex − vegetIndex) / initVegetIndex`, with 0 at 0. A first campaign is therefore free.

*Priority plots.* Plots of the city with City + IndusZone > .3 and vegetIndex > 0, sorted by decreasing `vegetIndex`; the first `max(1, ceil(.2 · number))`.

*Brush-cutting* a plot: `vegetIndex −= min(.1, vegetIndex)`, `brushcuttingYear := t`, `nbOfBrushcutting += 1`. It does not grow back.

*Projection.* Sum over the plots of the city with City > 0, with the values that the scenario would give:

```
waste:        wasteAccessibility' = initWasteAccessibility · (1 − min(1, wastePolicy + .25))
feeding:      feedingIntensity'   = initFeedingIntensity   · (1 − min(1, feedingPolicy + .25))
brushcutting: vegetIndex'         = vegetIndex − min(.1, vegetIndex)          on the priority plots
N' = N + r' · N · (1 − (N / K')^1.5)                                          (N if K' ≤ 0)
projected urban boars = N' · value_City(K)' / habitatQuality' · urbanUseFactor    (0 if habitatQuality' ≤ 0)
```

### 7.9 DDTM (t > 28)

1. `City>>requestHuntDDTM`: each association with `perceivedSaturation > .9` has its plot added to `cityRequest`.
2. `DDTM>>organizeAdministrativeHunt`: the requested plots, by decreasing `perceivedSaturation`, until 5 interventions are made. On each plot:
   * `Driven` if the plot is suitable for hunting (even if hunting is not allowed);
   * otherwise `Trapping` if City + IndusZone > .8;
   * otherwise `Stand`.

   The plot gets a marker, and its `nbDDTMInterventionCity` grows by 1.
3. The intervention is added to `theDrivens`, `theStands` or `theTrappings` at once, so it kills in step 10 of the same year, scares boars in step 11, and is deleted at the start of next year.

### 7.10 Local hunting groups (every year)

```
huntingCapacity := number of huntable plots of the unit
1  delete its own Drivens on plots that are not huntable
2  relocation: n = ceil(.1 · number of plots it hunts)
   the n Drivens with the lowest nbBoarsKilled (of last year) move to
   the huntable plots without its own Driven that have the most boars
3  target = round((.025 + t · (.9 − .025) / 28) · huntable plots)     if t ≤ 28
          = round(.9 · huntingCapacity)                               if t > 28
   too many Drivens: delete those with the lowest nbBoarsKilled
   too few:          create Drivens on the huntable plots without its own Driven with the most boars
```

* `round` rounds halves up. The target never exceeds the number of huntable plots, and there is at most one Driven of the group per plot.
* A relocated Driven kills in the same year; a new one only from the next year ⚠. It starts with `nbBoarsKilled = 0`, so it is among the first to be moved the next year.
* In Montpellier in 2028, the units have 71, 64, 56, 139 and 1 huntable plots [replica].

### 7.11 Manual use

The model can be stepped by hand. The space window (`CustomGrid`) shows the map views, the values of the plots, the hunts, traps and stands. A plot offers `drivenOrga`, `standOrga`, `standNo`, `trappingOrga` and `trappingNo`, to place or remove a regulation by hand. ⚠ A regulation placed by hand has no organizer. It is deleted at the start of the next step, or only scares boars and is deleted one step later. **It never kills** (§8.3).

Policies, `huntingAllowed` and `coordination` can be changed by inspecting an agent.

---

## 8. Implementation notes and known quirks

Everything here is the actual behaviour of V4. Section 13 says what to do about it.

### 8.1 Parts that have no effect or raise an error

* **`fixAcorn` has no effect.** `stepEvolutionFrom90:` skips `updateAcornDisponibility:` when it is true, but `coverEvolution:` sets `acornAvailability` from the series every year in any case.
* **`farmerProtection` has no effect.** Each farmer stores it in `fence` at creation, but `Plot>>setFenceIntensity`, which would average it into `fenceIntensity`, is never called. `fenceIntensity` stays 0 and the weight −1 multiplies 0. The intended effect is *K* and *r* of Agri × (1 − mean fence).
* **Brush-cutting by hand raises an error.** When `autonomousCityPolicy` is false and the `nbBrushcuttingCampaigns` of a city is set to 1, `applyCityPolicies` sends `applyBrushcuttingPolicy:` with the CityTerritory itself, which does not understand `do:` (it should be its `components`). If it worked, it would cut all plots of the territory again every year, since the number stays 1.
* **`initNimes90` raises an error.** `coverNimes.csv` has no `vegetIndex` column, and `dico at: #vegetIndex` fails.
* **Steps after t = 38** raise an error: `acornSeries` has no value.
* **Broken probes and views** still call methods removed with the farmers' actions (§10).

### 8.2 Order of the neighbours in the kernel

`Plot>>neighbourN`, `neighbourNE`… use fixed indexes (N 6, NE 5, SE 4, S 3, SW 2, NW 1), which match kernel 2025.4.5, the version the model declares. Kernel 2025.6.14 orders the neighbours clockwise from the north (N 1, NE 2, SE 3, S 4, SW 5, NW 6). With it, the model would run without any error, but every road, highway and river would lie between the wrong plots, and dispersal would be wrong.

### 8.3 When new regulations become active

`newEntity:` sent by an **agent** puts the new entity into a waiting list, which the kernel empties into `theDrivens`, `theStands`… at the end of the step. The entity is on its plot at once, however. So:

* a Driven created by a hunting group kills nothing in its first year, but exerts its dispersion pressure and counts in `nbDriven`;
* the DDTM creates its interventions with `new` and adds them to the collections itself, so they act in the same year;
* a regulation placed by hand has no organizer. If it was placed before the kernel has registered it, it stays on its plot during one step, scares boars, kills nothing, and is deleted in the next step. Otherwise it is deleted at the start of the step.

### 8.4 Orders that the language does not fix

* **Arcs on one edge** are visited in the order of a hashed dictionary. This matters only on edges with both a road and a highway (17 of the 296 edges with arcs in Montpellier). Nobody crosses in any case, but with the road first some collisions are counted and fewer boars are stopped and sent elsewhere (table of §7.5). In two runs with opposite orders, total boars never differed by more than .5 % [replica].
* **Sorting** does not keep the order of equal elements. Ties are frequent among Drivens, since all new ones have `nbBoarsKilled = 0`, and in the first years among plots without boars.

### 8.5 Numbers

* **Negative N.** Growth can give a negative N where N is much larger than K. It happened on 3 occasions in the 38 years of the default run [replica], on plots with a very small K, and the dispersal that follows brings it back to 0 or more. The effect is negligible.
* **Negative fractions.** Where the observed fractions sum to more than 1, the correction of §7.2 makes 5 values of the whole run negative, down to −.0067 [replica]. `relativeKFor:` and `relativeRFor:` give them a base of 0.
* **Single precision.** `Float` literals of VisualWorks are 32-bit numbers, about 7 digits. Another platform with 64-bit numbers will not give exactly the same values, and a difference can change the order of two nearly equal plots.
* **Shared dictionary.** At t = 0, `currentCover` *is* the dictionary of `history at: #ninety`, so the steps of 1991 to 1999 overwrite the record of 1990. Nothing reads it later.

### 8.6 Things worth knowing when reading the results

* **Dispersal deaths are counted but not subtracted** (§7.5). In the default run the collisions of crossing boars add up to 26 over 38 years, next to 329 deaths of residents beside roads, which are subtracted [replica].
* **`perceivedSaturation` is N / K** (§7.7). It does not depend on how many boars are in town, and lowering *K* with a policy raises it.
* **The escape of stopped boars** ignores the arcs of the escape edges and the attractivity of the neighbours.
* **Two probes for urban boars**: `urbanPopBoarSize` divides by `habitatPotential` (from *r*) and ignores acorns, while `PopBoar>>urbanBoars`, used by associations and cities, divides by `habitatQuality` and applies `urbanUseFactor`.
* Removing cells in the example landscape removes the neighbours of some plots, which changes the mean H of their density dispersal.

### 8.7 Declared but never used

* Model: `acornSeries`, `acornDisponibility`, `isReady` (set, never read).
* Cover: `historicalInitDensityByCover` (the densities .02 and .01 are written in the method), `shrubEncroachmentRate` = .02, class-side `historicalBoarSuitability`.
* City: `budget`, `projectedSatisfactionFor:` and the methods around it (one calls `neighborhoodAssociations`, which does not exist), `meanFeedingIntensity`, `meanWasteAccessibility`.
* PopBoar: `nbKilledHuntingIntensity`, `setNbLeaving:`. LocalHuntingGroup: `components`. Trapping: `impactOnMigration`. Road and River: `barrierEffect`.
* `treeCity` and `grassCity` in the tables, and the older tables `plot.csv`, `cover.csv`, `plotMtp.csv`, `coverMtp.csv`.

---

## 9. Parameter reference table

| parameter | value | where | § |
|---|---|---|---|
| `autonomousCityPolicy` | false | model | 7.8 |
| `fixAcorn` | false (no effect) | model | 8.1 |
| `farmerProtection` | 0 (no effect) | model | 8.1 |
| k (reference capacity per plot) | 20 | Cover class | 7.3 |
| r (reference growth rate) | .4 per year | Cover class | 7.3 |
| `kRefByCover` | Forest 1.5, OpenLand .8, Wetland .5, Agri .4, City .2, IndusZone .1, BurntArea 0, Sea 0 | Cover class | 7.3 |
| `rRefByCover` | Forest 1, OpenLand .9, Agri .9, Wetland .8, City .7, IndusZone .5, BurntArea .2, Sea 0 | Cover class | 7.3 |
| modifier weights, K | acorns, grain, waste, feeding .25; fences −1 | Cover class | 7.3 |
| modifier weights, r | acorns, grain, waste, feeding .5; fences −1 | Cover class | 7.3 |
| `maxAcornUrbanReduction` | .7 | Cover class | 7.3 |
| `acornSeries` | 39 values | Cover class | 6.3 |
| initial density | Forest .02, OpenLand .01 of K | in the code | 5.2 |
| `wasteAccessPredictors` | density .6, living standard .4 | Plot class | 7.3 |
| `feedingIntensityPredictors` | density .3, coexistence .7 | Plot class | 7.3 |
| `thetaDensityDep` | 1.5 | PopBoar class | 7.4 |
| `maxDispRateDensity`, `speedDispRateDensity` | .1, 5 | PopBoar class | 7.5 |
| Road: permeability, crossing mortality, resident mortality | .5, .05, .005 | Road | 7.5, 7.6 |
| Highway, River: permeability | 0, 1 | Arc | 7.5 |
| River `attractivityRate` | 1 | River | 7.3 |
| Driven: lethality, pressure | .1, .3 | Driven | 7.6, 7.5 |
| Stand: lethality, pressure | .4, .1 | Stand | 7.6, 7.5 |
| Trapping: lethality, pressure | .7, .05 | Trapping | 7.6, 7.5 |
| `historicalHuntingStrategy` | minDrivens .025, maxDrivens .9, displacedDrivens .1 | LocalHuntingGroup class | 7.10 |
| huntable plot: City + IndusZone | < .5 | in the code | 7.3 |
| `preferedDensityByProfil` | coexistence .5, ambivalent .2, worried 0 | NeighborhoodAsso class | 7.7 |
| `dissatisfactionThreshold` | .6 | NeighborhoodAsso class | 7.8 |
| `interventionSatThreshold` | .9 | NeighborhoodAsso | 7.9 |
| association on a plot: City in 2018 | > .3 | in the code | 5.2 |
| profiles (coexistence, ambivalent, worried) | MMM .5, .2, .3; others .1, .5, .4 | in the code | 5.2 |
| `interventionCapacity` | 5 per year | DDTM | 7.9 |
| trapping instead of a stand: City + IndusZone | > .8 | in the code | 7.9 |
| `policyCosts` | .25 → 1, .5 → 2, .75 → 4, 1 → 8 | City class | 7.8 |
| `costWeight` | .05 | City class | 7.8 |
| `brushcuttingIntensity` | .1 | City class | 7.8 |
| priority plots: City + IndusZone; share | > .3; .2 | in the code | 7.8 |
| policy increment | .25 | in the code | 7.8 |
| farmers per plot: base, extra; smallest crop share | 1, floor(2 · Agri); .05 | in the code | 5.2 |
| first year of cities and DDTM | t = 29 | in the code | 3 |

---

## 10. Output variables (probes) and map views

### Probes of the model

| probe | meaning |
|---|---|
| `popBoarSize` | total boars |
| `totalK`, `meanR` | sum of K; mean r of the plots with r > 0 |
| `bagCount` | boars killed by driven hunts in the year, DDTM included |
| `nbDriven` | driven hunts present, new ones included |
| `roadCollision` | residents killed + crossings counted (§7.6) |
| `urbanPopBoarSize` | Σ N · value_City(K) / habitatPotential |
| `urbanPopBoarSizeCorrected` | the same divided by Σ City fractions |
| `meanNeighborhoodAssoSatisfaction` | mean satisfaction |
| `meanWastePolicyLevel`, `meanFeedingPolicyLevel`, `meanNbBrushcuttingCampaigns` | means over cities |
| `montferrierPopBoarSize`, `mossonPopBoarSize` | boars on the plots 131, 132, 156 and 203, 226, 227 (Montpellier ids) |
| `nbStandFarmers` | always 0 in V4 |
| `farmerDamage`, `nbFarmersPermanentFences`, `nbFarmersTemporaryFences`, `budgetHuntingFederation` | ⚠ raise an error: they call removed methods |

### Probes of the aggregates

* `HuntingUnit`: `popBoarSize`, `bagCount`, `nbDriven`, `meanTenYearsBagCount`.
* `AdministrativeTerritory`: `popBoarSize`, `meanNeighborhoodAssoSatisfaction`.

### Map views of the plots (points of view)

Main cover; vegetation, forest and farmland; boars (0 to 35); urban boars (0 to 5); change of N in the year; saturation; waste accessibility; feeding intensity; urban vegetation; brush-cutting campaigns; feeding and waste policies of the city; number of DDTM interventions (0 to 5). ⚠ `povNNbDDTMInterventionFarmer` and the texts `infoDDTMFarmerNb` and `infoDamageAgri` call removed methods.

---

## 11. Pseudo-code and reference results

### 11.1 Skeleton

```
# setup
read plots; build the hexagonal grid (odd columns down, closed); read covers; compute v1..v5
aggregates of contiguous plots; arcs on the edges (one per edge and type)
associations (City in 2018 > .3); N0; waste and feeding (with coexistence); satisfaction
cities, entities, farmers, DDTM, hunting groups

# main loop
for t in 1..38:
    delete traps, stands and DDTM hunts; reset collisions and requests
    land cover(t); a = acornSeries[t]
    N += r·N·(1 − (N/K)^1.5)                      where K > 0, with r and K of the new cover and acorns
    disperse(density)                             all flows from the same state, then apply
    satisfaction of associations
    if t > 28: policies; requests (N/K > .9); DDTM: 5 most saturated
    for each hunting group: remove, relocate ceil(10 %), adjust to the target; new hunts are "pending"
    driven kills (not pending) → bag → N;  stands → N;  traps → N;  roads (both sides)
    disperse(hunting)                             pending hunts count here
    pending hunts become active
```

### 11.2 Reference results

![Reference run](img/11_reference_run.png)

**Montpellier, default parameters** [replica: 64-bit numbers; highway, then road, then river on each edge; ties in the order of plot ids]. Values at the end of the year.

| t | year | boars | total K | driven hunts | bag | collisions | urban boars | `urbanPopBoarSize` | mean satisfaction | requests to the DDTM |
|---|---|---|---|---|---|---|---|---|---|---|
| 0 | 1990 | 30.9 | 4760 | 0 | 0 | 0 | .1 | .07 | .756 | 0 |
| 1 | 1991 | 45.4 | 4866 | 20 | 0 | .1 | .1 | .10 | .757 | 0 |
| 5 | 1995 | 183.0 | 4781 | 64 | 5.4 | .4 | .8 | .52 | .765 | 0 |
| 10 | 2000 | 919.1 | 4915 | 117 | 41.2 | 2.2 | 4.0 | 2.74 | .789 | 0 |
| 16 | 2006 | 3049.0 | 5329 | 184 | 206.8 | 9.2 | 10.7 | 11.18 | .702 | 0 |
| 22 | 2012 | 3633.8 | 4743 | 246 | 306.6 | 13.5 | 45.5 | 22.92 | .476 | 0 |
| 28 | 2018 | 3826.0 | 4978 | 308 | 377.1 | 14.6 | 55.2 | 27.50 | .441 | 0 |
| 29 | 2019 | 4064.5 | 5428 | 310 | 412.1 | 15.8 | 29.4 | 25.96 | .413 | 28 |
| 33 | 2023 | 4133.0 | 5570 | 302 | 414.2 | 16.0 | 23.4 | 28.53 | .371 | 36 |
| 38 | 2028 | 4069.5 | 5581 | 299 | 408.3 | 15.6 | 23.9 | 29.82 | .386 | 31 |

"Urban boars" is the sum of `PopBoar>>urbanBoars`. The bag of 1991 is 0 because the first hunts are all new.

**Example landscape** (`stepExample`) [replica].

![Example landscape](img/13_example_run.png)

| tables | total at t = 0, 1, 2, 5, 10, 20 | K |
|---|---|---|
| `exPlot`, `exCover` (default) | 20, 25.44, 30.40, 48.47, 131.11, 155.25 | 155.25 |
| `exPlotRoads`, `exCover` | 20, 25.19, 29.92, 46.99, 123.34, 154.16 | 155.25 |
| `exPlot`, `exCoverForest` | 20, 25.44, 30.42, 49.31, 165.91, 236.25 | 236.25 |
| `exPlotRoads`, `exCoverForest` | 20, 25.19, 29.90, 46.98, 144.26, 234.41 | 236.25 |

In the forest example without roads, the centre has 24.708 boars after one step and each neighbour .122. This is a good first test of a new implementation: it covers growth and density dispersal and nothing else.

---

## 12. What has to be implemented differently in Cormas Pharo

This section is about a **faithful** Cormas Pharo version of V4. Changes that would improve the model are in §13. It was checked against the Cormas Pharo sources and the port of V3 in `src/` of this repository (commit `a4b7276`, 3 December 2026).

### 12.1 Differences that come from the platform

| topic | VisualWorks | Cormas Pharo |
|---|---|---|
| **Hexagonal grid** | odd columns are always down | the usual layout is the opposite. Create the grid with `neighbourhood: #flat6OddColumnsDown` and `closed: true` |
| **Direction of a neighbour** | index in `neighbourhood`, different from one kernel to the next (§8.2) | use `neighbourTowards: #NE` and `hasNeighbourTowards:`, never an index |
| **New entities** | an entity created by an agent is registered only at the end of the step (§8.3) | `newEntity:` and `newEntity:locatedAt:` register it **at once**. To keep the V4 result, a hunt of a hunting group needs a mark, such as `isNew`, that stops it from killing in its first year and is cleared at the end of the step. The DDTM interventions must not have it |
| **DDTM interventions** | created with `new` and added to the collections by hand | never use `new` for an entity: `newEntity:locatedAt:` is enough |
| **Deleting** | `delete`, then cleaning `theStands`… by hand | `die`. The queries of the model skip dead entities |
| **Order of the agents** | always the order of the collection | `askInOrder:toDo:`. `askAll:toDo:` uses a **random order** and would make a deterministic model depend on the seed. This matters for the requests to the DDTM when there are ties, for hunting groups and for cities |
| **Arcs** | `Arc` between two `Node`s, stored in a dictionary of each plot | `CMLink` between two agents on the corners (`BBNode`), with a fixed order of crossing on each edge. The VisualWorks order is not defined, so any fixed order is acceptable. The reference results of §11.2 use highway, road, river |
| **Aggregates** | always contiguous | `createAggregates:from:attribute:` also makes contiguous sets. `createAggregate:from:`, used by the port, takes the plots it is given, contiguous or not. No difference in Montpellier; in Nîmes V4 would have 72 cities and 10 administrative territories, and the port has 70 and 8 |
| **Cells cannot die** | `initExample` removes two cells | cells make the grid and cannot be removed. The two corners must stay, with K = 0 and no boars, **and be left out of `meanVacancyOfNeighbours`**: a plot with K = 0 counts as full and would lower the dispersal of its neighbours. Replacing them by sea alone is not enough |
| **Class-side state** | `acornAvailability` and parameters are shared by all models in the image | keep the acorns of the year in the model instance, so that several simulations can run in the same image |
| **Parameters** | class variables and default methods | methods with `<parameterFloatMin:max:default:>`, `<parameterBooleanDefault:>`…, so that the interface and sensitivity analyses find them. The three model parameters belong to the model class |
| **Cover, PopBoar** | entities | `BBLandCover` can be a plain object, and the number of boars an attribute of the plot. They are never located, counted or drawn apart from it. `PopBoar` must not have its own turn: dispersal needs three loops over the plots (reset, send, settle) |
| **Attribute called `size`** | `PopBoar>>size` | do not override `size`. Call it `boars` |
| **Numbers** | 32-bit floats | 64-bit floats. Compare the two versions with a relative tolerance, for example 10⁻³, not exactly |
| **Sorting** | equal elements in any order | `sorted:` with a block that uses `<=` or `>=` keeps the order of equal elements, so results are reproducible. They can still differ from VisualWorks when hunts have the same bag |
| **Negative numbers** | — | clamp N to 0 at the end of growth. The VisualWorks method tries to do it, the next dispersal does it anyway, and a negative N raised to 1.5 has no real value in any language |
| **Invariants** | `halt` in the code (`perceivedSaturation`, `createArc:`) | raise an error with a message, or make the case impossible. A `halt` blocks a batch of simulations |
| **Reading tables** | Cormas CSV reader, nil for an empty field | split on `;`, replace the decimal comma, read an empty field as 0. Convert `plotNimes.csv` to UTF-8 |
| **Opening windows** | `initSpace…` opens the space window | never in an init method, which also runs in tests and in batches |
| **Outputs** | `povXXX`, `infoXXX`, probe methods listed in the model | `<aspect>` methods and `<perspective>`; `<probe>` and `<chart>`. One probe per aggregate class replaces the local probes |
| **Placing a hunt by hand** | menu of `CustomGrid` | `<action>` methods on the plot. Decide first what they should do, since in V4 such a hunt never kills (§7.11) |
| **Change notifications** | `self changed` in each setter | not needed |

### 12.2 What not to copy

These errors of V4 stop the model or have no visible effect. A faithful version loses nothing by leaving them out:

* the error of brush-cutting by hand, and the `initNimes90` error (add the missing column, §13.3);
* the four broken probes, the broken views, and everything listed in §8.7;
* the sharing of the dictionary of 1990, and the second calculation of waste and feeding;
* `fixAcorn` and `farmerProtection`: **decide** whether to leave them out, or to make them work as intended and say so in the class comment. A parameter without effect must not be shown to the user.

The quirks that do change results have to be copied in a first version, each with a comment and a test, so that the two versions can be compared: the **double permeability**, the **collisions counted but not subtracted**, the **first year without kills**, and the **escape without arcs**. They can then be corrected one at a time (§13.1).

### 12.3 From the existing port of V3 to V4

| class of the port | what has to change |
|---|---|
| `BBModel` | Order of the step: remove `applyScenariosIn:` (2018 ban), `assessDamage` and `protectCrops`. Add the parameters `autonomousCityPolicy` (and, if they are kept, `fixAcorn` and `farmerProtection`). **Create the associations before computing waste and feeding.** Remove the farming probes and charts |
| `BBPlot` | Weights: K .25 for all resources; r .5 for all. The r of City and IndusZone is no longer multiplied by vegetation. `initialFeedingIntensity` adds .7 · coexistence. Urban vegetation is `vegetIndex`. Remove `agriculturalUseFactor`, `farmlandBoars`, `maximumFarmlandBoars`, `acornDamageReduction`, `shrubEncroachmentRate` |
| `BBPlot>>sendDispersers:` | `leavingBoars` grows by the boars that **arrive**, not by all candidates. The stopped boars without escape stay |
| `BBPlot>>killBoarsBesideRoads` | a road kills on **both** plots. The port kills only on the plot with the lower id |
| `BBLandCover` | Read `vegetIndex`; remove trees, grass, `urbanVegetationScore` and `encroachShrubsBy:`. `brushCutBy:` lowers `vegetIndex` by at most .1. Keep `initialVegetIndex` for the cost, and the number and year of cuts |
| `BBRoad` | `cross: x` applies the permeability twice: `killed := x · .5 · .5 · .05`, and it answers `x · .5 · .5 · .95`. `stopped: x` stays `x · .5` |
| `BBCity` | `decidePolicy` only if `autonomousCityPolicy`. `brushcuttingCut` .1 instead of .05; `brushcuttingThreshold` disappears (any plot with vegetation); **cost of brush-cutting** (§7.8), 0 until now |
| `BBDDTM` | requests of cities only. Remove `farmerRequests` and `interventionsForFarmers` |
| `BBHuntingGroup` | new hunts do not kill in their first year (§12.1). Remove `satisfaction` |
| `BBHuntingUnit`, `BBTerritory` | remove the probes of satisfaction of hunters and damage |
| `BBStand` | kills .4 of **all** the boars of the plot. Remove the farmers' version (`boarsExposedToStandOn:`) |
| `BBFarmer` and its subclasses | in V4 they have no behaviour. Keep the surface and the crop, and the map of farms, or leave them out until `farmerProtection` works |
| `BBHuntingFederation` | no behaviour left: remove it |
| `data/` | replace `coverMtpBis.csv` by the V4 file, which has `vegetIndex` (the other values are the same). `coverNimes.csv` has changed in V4 on all 300 rows (crop shares are now at most 1) and needs `vegetIndex`. Add the four `ex…` tables if `initExample` is ported, which it is not yet |
| tests | `BBFarmerTest` mostly disappears. The expected values of K and r change in `BBHabitatTest` (pure forest: K 33.75 instead of 33), and those of crossings and roads in `BBLinearFeatureTest` |

### 12.4 Suggested order of work

1. Data, `vegetIndex` and habitat. Check K = 33.75 for a pure forest, and the total K of 4760 in 1990.
2. Example landscape with growth and density dispersal, without roads, then with roads (§11.2).
3. Roads on both sides, hunting groups with the first-year rule. Compare the run until 2018 with §11.2, then with a VisualWorks run.
4. Associations, DDTM. Compare until 2028.
5. Cities with `autonomousCityPolicy`.
6. Only then, the corrections of §13.1.

---

## 13. Recommendations for improving the model

These are opinions based on reading the code and on the runs of the Python replica. Effects are given for Montpellier with one change at a time; they show the order of magnitude, not a calibrated result.

| run [replica] | boars 2000 | boars 2018 | boars 2028 | bag 2028 | urban boars 2027 (few acorns) | mean satisfaction 2028 |
|---|---|---|---|---|---|---|
| **V4 as it is** | 919 | 3826 | 4069 | 408 | 84 | .386 |
| permeability applied once (13.1.1) | 922 | 3821 | 4105 | 412 | 85 | .362 |
| road deaths subtracted (13.1.2) | 918 | 3837 | 4070 | 407 | 85 | .394 |
| new hunts kill at once (13.1.3) | 865 | 3799 | 4086 | 411 | 84 | .390 |
| these three and N clamped | 865 | 3803 | 4087 | 408 | 85 | .369 |
| `autonomousCityPolicy` | 919 | 3826 | 4045 | 409 | 45 | .402 |
| all waste and feeding removed from 2019 | 919 | 3826 | 4062 | 407 | 66 | .396 |
| hunting ban in MMM from 2019 | 919 | 3826 | 4369 | 316 | 86 | .355 |
| driven hunts kill nothing | 1192 | 4412 | 4776 | 0 | 92 | .366 |
| driven hunts kill .2 | 742 | 2891 | 3058 | 671 | 70 | .463 |
| driven hunts kill .3 | 641 | 1674 | 1538 | 549 | 45 | .639 |
| r = .6 instead of .4 | 2617 | 4031 | 4394 | 441 | 85 | .373 |

### 13.1 Correct the errors first

In order of importance:

1. **Apply the permeability once.** In `stoppedByArc:for:`, after `remaining := remaining − newlyStopped`, the factor `perm` should disappear from the three lines that follow. Today a quarter of the boars that meet a road are in no account, and half as many cross as the parameter says. The effect on the total is small, but it matters for every question about roads as barriers, which is the purpose of the model.
2. **Subtract the boars killed while crossing**: `nbLeaving := arrivals + killed`. Today collisions are partly fictitious.
3. **Say whether a hunt kills in its first year**, and write it in the code. The present behaviour comes from the kernel, not from a decision. If hunts should act at once, create them as the DDTM does.
4. **Make `farmerProtection` work**: call `setFenceIntensity` on each plot after the farmers are created, and again if `fence` changes. With a weight of −1 on both r and K, a value of 1 removes all boars' resources from farmland, so test values well below 1 first. The mean should be weighted by `representedSurface`.
5. **Make `fixAcorn` work**: set the acorns in one place only. Add the value to use when they are fixed.
6. **Brush-cutting by hand**: pass `managedTerritory components` (or the priority plots), and use a separate "campaign requested" variable rather than `nbBrushcuttingCampaigns = 1`.
7. **Hunts placed by hand**: give them an organizer (a "player") and delete them at the end of the step in which they acted. Without this, the participatory use announced by the interface does not work.
8. **Declare the neighbours by direction**, or at least check at initialisation that `neighbourN` of a known plot is the expected one. The present code gives wrong maps in silence with a newer kernel (§8.2).
9. Clamp N inside `growth`, remove the broken probes and views, and stop at t = 38 with a clear message, or let the series repeat.

### 13.2 Revisit the rules that decide the conclusions

1. **What residents perceive.** `perceivedSaturation` is N / K of the whole plot, whatever the number of boars in town. Two results follow. A policy that lowers K (less waste, less vegetation) makes residents *perceive more* boars until the population has followed. And acorns, which move boars in and out of town, do not change what residents see. With autonomous cities, urban boars fall by almost half, while the mean satisfaction hardly moves. A better measure would be the density of boars in the urban part, `urbanBoars / p_City`, compared with a reference density that does not change with policies.
2. **What residents prefer.** Satisfaction falls when there are fewer boars than preferred, so in 1990, with almost no boars, "coexistence" residents are less satisfied than in 2000. If this is not intended, use a threshold: no loss of satisfaction below the preferred level. The preferred levels (.5, .2, 0) need a source.
3. **The cost of policies is not relative to the size of the city.** The score is a number of boars, but the cost is the same for a village and for Montpellier. A small city gains a few hundredths of a boar from a waste policy, and the cost of .05 is usually higher. So cities brush-cut, whose first campaign is free, and almost never act on waste: in 2028 one city of 92 has a waste policy, and none a feeding policy. Divide the reduction by the number of boars or of inhabitants, or scale the cost by the urban area, and give brush-cutting a cost from the first campaign.
4. **Waste and feeding hardly matter.** With all waste and feeding removed from 2019, the map has .2 % fewer boars in 2028, and 12 to 23 % fewer urban boars, depending on the year. If the model should compare policies, the weight of these resources (.25 and .5) and the reference values of towns (.2 and .1) are the parameters to calibrate first.
5. **Hunting.** In the model, hunting 90 % of the huntable plots every year lowers the population by only 15 % compared with hunts that kill nothing, because a hunt kills 10 % of the plot while the population can grow by 40 to 50 %. The lethality of a driven hunt is the most influential parameter tested. It should come from bag statistics, such as the departmental numbers per hunting unit, which the probe `bagCount` of each unit allows to compare.
6. **Hunting groups have no limit but the number of plots.** The number of hunters, hunts per season and dogs, and the falling number of hunters in France, could set `huntingCapacity`. The memory of the last ten bags is already recorded and could guide the effort.
7. **The order of the year.** Growth, dispersal, hunting and dispersal again are one sequence per year. Hunting before births, and scared boars coming back after the season, would be closer to the biology. At least document the month that each phase stands for.
8. **Escape of stopped boars.** They are shared equally, without regard to attractivity or to the arcs of the other edges. Sharing in proportion to attractivity, and letting them try the other edges once with their permeability, would avoid that a highway pushes boars across a road for free.
9. **Highways are perfect barriers.** Wildlife crossings, bridges and interchanges make the real permeability small but not 0. Make it a parameter, and consider arcs with their own value.
10. **Farmers.** They are 560 agents without behaviour. Either bring back damage, with the effects that V3 lacked, or remove them and the federation until they are needed. Damage to crops is the main reason for conflicts in the area and is not measured at all in V4.
11. **DDTM.** Choosing by saturation sends interventions to plots that are full but hold few boars. Requests from several associations, the number of urban boars, or repeated requests could count.
12. **Chance.** All numbers are real and all rules deterministic, so there is no extinction, and arrivals of .001 boar colonise a plot. With 31 boars at the start, spread in 1990–2000 depends on this. An integer version with binomial survival and dispersal, or at least a minimum number for growth, would give a spread with an uncertainty.

### 13.3 Data

1. **`vegetIndex` for Nîmes**, computed as for Montpellier, and a note on how it was computed. The formula is nowhere in the model or in the tables. Remove `treeCity` and `grassCity` if they are no longer useful.
2. **Fractions that sum to more than 1** in `coverMtpBis.csv` (up to 1.08): normalise them in the table.
3. **The size of a plot, its area and the projection** should be written down. Without them, K = 20 boars cannot be compared with densities per km² from the literature, nor the bag with statistics.
4. **Sources** for the reference values of K and r, the weights, the lethalities and the costs. Keep them in one table with a range for each, and use it for the sensitivity analysis.
5. **Acorns**: say whether the series is observed, reconstructed or invented. After 2012 the years alternate regularly, so the number of urban boars of a given year depends mostly on the acorns (84 in 2027, 24 in 2028). Compare means over several years, and use several series for the future.
6. **The initial population**: 31 boars in 1990 is an assumption that sets the date of the invasion. It should be varied.

### 13.4 Using the model for research

1. **Calibrate and validate** with the patterns that the probes already follow: bags per hunting unit, the years of arrival in Montferrier and along the Mosson, road collisions, and interventions of the DDTM.
2. **Sensitivity analysis** of r, k, θ, the lethality, the dispersal rate and the resource weights, before any comparison of policies. The stored analyses were made before V4, so they do not apply to it any more.
3. **Scenarios as parameters**: bans per territory, coordination, capacity of the DDTM, first year of action (28 is written in the code), policy levels. Today they can only be set by inspecting agents, so a batch cannot use them. For example, a ban in the whole of MMM from 2019 gives 7 % more boars in 2028 [replica], and cannot be run from the interface.
4. **Continue after 2028**, with acorns drawn at random and several land-cover scenarios. Extrapolating 2012–2018 at the same speed should be one scenario among others.
5. **Report urban boars in one way** (§8.6). `urbanPopBoarSize` divides by a quantity from r, which has no meaning as a share of the population. Keep `PopBoar>>urbanBoars`.

### 13.5 Code

1. **Tests**: one for each submodel, on the example landscape and on single plots (§11.2 gives values). Most errors of §8.1 would have been found by running each parameter and each probe once.
2. **A conservation check** in each step: boars before + births − deaths = boars after. It finds the double permeability and the fictitious collisions at once.
3. **Move the numbers of the code into parameters**: .5, .3, .8, .2, 28, .02, .01 and the profiles of associations.
4. **Remove the dead code** (§8.7), the old tables and the previous versions from the working folder, and use version control.
5. **Names**: `preferedDensityByProfil`, `Citys`, `fixAcorn`, "migration" and "dispersion" for the same thing. One language and one word for each concept make the model easier to share.
6. **Speed**: K and r are recomputed each time, several times per plot and per step, and again for each comparison in a sort. Computing them once after the land cover changes, and again after policies, gives the same results.
