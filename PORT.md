# BOUNDARYBOAR V4 in Cormas Pharo

This is a port of BOUNDARYBOAR V4 (VisualWorks, `BOUNDARYBOAR_V4.pst` of 2 December 2026) to Cormas Pharo. The modelling choices are Céline's: her classes, her names, her split of responsibilities and her rules. The technical side is Cormas Pharo: pragmas, `askInOrder:`, `die`, aggregates, links and parameters.

The ODD of V4 is in `odd-ai/odd.md`. Section numbers below (§) refer to it.

## How V4 maps to the Pharo classes

| V4 | Pharo | Cormas kind |
|---|---|---|
| `BOUNDARYBOAR` | `BBModel` | `CMModel` |
| `Plot` | `BBPlot` | `CMCell` |
| `PopBoar` | `BBPopBoar` | `CMAgent`, on its plot |
| `Cover` | `BBCover` | plain object, held by its plot |
| `Arc`, `Road`, `Highway`, `River` | `BBArc`, `BBRoad`, `BBHighway`, `BBRiver` | `CMLink` |
| `Node`, `RoadNode`, `HighwayNode`, `RiverNode` | `BBNode`, `BBRoadNode`, `BBHighwayNode`, `BBRiverNode` | `CMAgent`, at a corner of a plot |
| `CityTerritory`, `AdministrativeTerritory`, `HuntingUnit` | `BBCityTerritory`, `BBAdministrativeTerritory`, `BBHuntingUnit` | `CMSpatialEntityAggregate` |
| `City`, `AdministrativeEntity`, `LocalHuntingGroup`, `DDTM`, `HuntingFederation` | `BBCity`, `BBAdministrativeEntity`, `BBLocalHuntingGroup`, `BBDDTM`, `BBHuntingFederation` | `CMAgent` |
| `NeighborhoodAsso`, `Farmer`, `Wine`, `Grain`, `Vegetable` | `BBNeighborhoodAsso`, `BBFarmer`, `BBWine`, `BBGrain`, `BBVegetable` | `CMAgent`, on a plot |
| `Regulation`, `Driven`, `Stand`, `Trapping`, `DDTMRegulation` | `BBRegulation`, `BBDriven`, `BBStand`, `BBTrapping`, `BBDDTMRegulation` | `CMAgent`, on a plot |
| `CustomGrid` | not ported | |

Methods keep her names, with a few exceptions listed below. Her views `povXXX` became the aspects `aspectXXX:` of `BBPlot`, grouped in perspectives of `BBModel`. They show the same quantities on the same scales, in the colours of the earlier Pharo port (V3) rather than those of VisualWorks. Her probes kept their names and got the `<probe>` pragma.

### How to run it

- Inits: `initMtp90`, `initNimes90`, `initExample`, `initExampleRoads`, `initExampleForest`, `initExampleRoadsForest`.
- Steps: `stepEvolutionFrom90` (Montpellier, Nîmes) and `stepExample` (examples).
- Charts: boars, boars killed, satisfaction, city policies.

A Montpellier run in a Playground, printing the boars each year (about 10 s):

```smalltalk
| model context |
model := BBModel new.
model initMtp90.
context := model simulationContext.
1 to: 38 do: [ :t |
	context currentTimeStep: t.
	model stepEvolutionFrom90.
	Transcript show: t printString , ' ' , (model popBoarSize roundTo: 0.1) printString; cr ]
```

## Deliberate differences

### Technical (results do not change)

- **`BBCover` is a plain object, not an entity.** Its constants `r`, `k` and `maxAcornUrbanReduction` and its tables are class-side values set by `BBCover class>>initialize`. Since `BBCover` is not an entity, Cormas does not list them as parameters.
- **`PopBoar>>size` is `BBPopBoar>>boars`.** `size` means the size of a collection in Pharo.
- **Plots absent from the table.** Cormas cannot remove a cell from the grid. A cell missing from the plot table (corners (3,1) and (3,3) of the examples) is marked `isRemoved`. It has no cover and no boars, and it belongs to no neighbourhood and no territory.
- **Territories** are built with Cormas aggregates of contiguous plots. Their components are sorted by id, so runs are repeatable. The plot keeps the name of its hunting unit, read from the table, in `huntingUnitName`, and the unit itself in `huntingUnit`.
- **Arcs** are `CMLink`s between two plots. A plot keeps them in `arcs`: direction → (arc type → arc), as in V4.
- **The order of creation.** The DDTM is created before the cities, which know it in their slot `ddtm` (V4 looked it up). The hunting groups are created before the federation, so that the federation knows them (in V4 it got an empty collection).
- **Entities are created through `cormasModel`** in `BBPlot` (arcs, nodes), `BBLocalHuntingGroup` (driven hunts) and `BBDDTM` (interventions). These lines will change when Cormas gives entities their own way of creating entities. No entity uses `cormasModel` for anything else.
- **The first year without kills** works as in V4, but in a different way. Just before the hunting groups act, the model keeps the list of the living driven hunts in `activeDrivens`. Only those kill in `boarMortality`.
- **Parameters.** Every scalar is a class-side `<parameter…>` of her class, under her name. The weight dictionaries of `Plot` became four parameters: `wasteDensityPredictor`, `wasteLivingStandardPredictor`, `feedingDensityPredictor`, `feedingCoexistencePredictor`. Lookup tables (`kRefByCover`, `rRefByCover`, modifier tables, `preferedDensityByProfil`, `policyCosts`) stay class-side dictionaries. Numbers written in methods stay there. `autonomousCityPolicy` is a Boolean parameter of `BBModel`.
- **Order.** Agents always act in creation order (`askInOrder:`). Sorts keep the order of creation for ties.
- **The edges of a plot** are crossed in the fixed order highway, road, river. V4 took them in the order of a hashed dictionary.
- **The change of N** (`aspectEPopBoarSizeChange:`) uses a fixed scale from −5 (blue) through 0 (white) to +5 boars (red), instead of the largest change of the year.
- **Colours.** Views use the colours of V3: land-cover colours, shades drawn with `colorShadeOf:forValue:from:to:` and `colorBetween:and:forValue:from:to:`, light grey where a view does not apply (a plot that is not a town, or where boars cannot live), and plots absent from the table are not drawn. Roads, highways and rivers have their own colour and thickness; driven hunts (orange triangles), stands (blue diamonds), traps (black squares), associations (circles from red to green with satisfaction) and farmers (squares in the colour of their crop) have the looks of V3.

### Left out

- `fixAcorn` and `farmerProtection`: `fence` is always 0, as in V4 where nothing sets it. `setFenceIntensity` is ported but, as in V4, nothing sends it.
- `CustomGrid`, the manual regulations (`drivenOrga`, `standOrga`, `standNo`, `trappingOrga`, `trappingNo`) and the `infoXXX` texts.
- The broken probes and views (`povNNbDDTMInterventionFarmer`, and those listed in §8.7), and the views of other entities (`povHex`, `povBattue`, `povDriven`, `povOtherMethod`): these entities have the looks of V3 instead (see Colours above), and nodes are invisible.
- The brush-cutting by hand of `applyCityPolicies`, which fails in V4.

### Changes that can change results

- **N never goes below 0 after growth** (`BBPopBoar>>growth`). In V4 a population far above K became negative until the next dispersal. Test: `BBPopBoarTest>>testGrowthNeverMakesBoarsNegative`.
- **`stepEvolutionFrom90` raises an error after t = 38**, where the acorn series ends.
- **`perceivedSaturation` raises an error** when a plot has urban boars but its towns can hold none, where V4 halted.
- **`initNimes90` raises an error**, because `coverNimes.csv` has no `vegetIndex` column.

## V4 behaviours kept on purpose

They change results, so they are kept to give the results of V4. Each one has a test.

| behaviour | test |
|---|---|
| The permeability of an arc is applied twice: a road stops .5, counts .0125 as killed and lets .2375 cross | `BBPopBoarTest>>testRoadAppliesItsPermeabilityTwice` |
| Boars killed while crossing are counted in `collision`, but stay at home | `BBPopBoarTest>>testDispersalKeepsAllBoars` |
| A road kills boars on both of its plots | `BBPopBoarTest>>testRoadKillsBoarsOnBothSides` |
| Boars stopped on all edges escape through the edges where nothing stopped any boar, without meeting an arc | `BBPopBoarTest>>testStoppedBoarsEscapeWhereNothingStopsThem` |
| The driven hunts placed in a year only kill from the next year: the bag of 1991 is 0 | `BBRegulationTest>>testNewDrivenHuntsKillNothingTheFirstYear` |

## Comparison with the reference results

The references of §11.2 come from a Python replica of V4, not from VisualWorks.

**Examples.** The totals of the four example landscapes at t = 0, 1, 2, 5, 10, 20 match §11.2 to the two decimals given (`BBPopBoarTest>>testExample…Totals`). So does one step of the forest example: 24.708 in the centre and .122 in each neighbour.

**Montpellier, initial state.** 408 plots, 92 / 7 / 5 territories, 187 / 62 / 101 arcs, 53 associations, 560 farmers, 30.9 boars, total K 4760 and satisfaction .756, as in §5 and §11.2 (`BBLandscapeTest`).

**Montpellier run, default parameters.**

| t | boars §11.2 | boars Pharo | driven hunts §11.2 / Pharo | bag §11.2 / Pharo | `urbanPopBoarSize` §11.2 / Pharo | satisfaction §11.2 / Pharo | requests §11.2 / Pharo |
|---|---|---|---|---|---|---|---|
| 1 | 45.4 | 45.4 | 20 / 20 | 0 / 0 | .10 / .10 | .757 / .757 | 0 / 0 |
| 5 | 183.0 | 183.0 | 64 / 64 | 5.4 / 5.4 | .52 / .52 | .765 / .765 | 0 / 0 |
| 10 | 919.1 | 919.1 | 117 / 117 | 41.2 / 41.2 | 2.74 / 2.74 | .789 / .789 | 0 / 0 |
| 16 | 3049.0 | 3049.0 | 184 / 184 | 206.8 / 206.8 | 11.18 / 11.18 | .702 / .702 | 0 / 0 |
| 22 | 3633.8 | 3633.8 | 246 / 246 | 306.6 / 306.6 | 22.92 / 22.92 | .476 / .476 | 0 / 0 |
| 28 | 3826.0 | 3826.9 | 308 / 308 | 377.1 / 377.5 | 27.50 / 27.58 | .441 / .437 | 0 / 0 |
| 29 | 4064.5 | 4064.1 | 310 / 310 | 412.1 / 412.1 | 25.96 / 25.89 | .413 / .415 | 28 / 28 |
| 33 | 4133.0 | 4124.0 | 302 / 302 | 414.2 / 413.7 | 28.53 / 28.29 | .371 / .375 | 36 / 36 |
| 38 | 4069.5 | 4065.4 | 299 / 300 | 408.3 / 407.8 | 29.82 / 31.37 | .386 / .358 | 31 / 33 |

With `autonomousCityPolicy`, 2028 gives 4037.7 boars, a bag of 408.1 and a satisfaction of .406 (replica: 4045, 409, .402).

The two runs agree exactly up to 2012. The small gap from 2013 has not been explained. Rounding halves to even, as Python does, makes the agreement worse. A VisualWorks run of V4 will tell which of the two is right.

## Recommendations

These are suggestions for the next versions of the model. None of them is applied in this port.

1. **Nodes.** Nodes only serve to draw arcs. Four node classes and one node per type and corner add many entities (348 in Montpellier) that do nothing. A `CMLink` is drawn between its two plots without nodes, so the nodes could go, or become one class.
2. **Parameters.** Several numbers written in methods drive the results, and a sensitivity analysis cannot reach them: the initial boars (.02 and .01 of K), the year of the hunting target (28), the urban thresholds (.3, .5, .8), the association profiles, the farmers (3 per plot, 5 %). They could become parameters. The modifier tables and the costs of policies could become one scalar parameter each.
3. **Corrections of §13.1 of the ODD:**
   - apply the permeability once;
   - subtract the boars killed while crossing;
   - decide whether new hunts kill in their first year;
   - make `farmerProtection` and `fixAcorn` work, or remove them;
   - give manual regulations an organizer;
   - repair or remove the brush-cutting by hand;
   - decide what happens after 2028.

   The first three are pinned by tests in the table above, which should then change.
4. **`PopBoar` and `Cover`.** Each plot has exactly one population and one cover, created with it. Their state could live in the plot, which would remove two classes and the `cell popBoar`/`cell cover` round trips. If they stay separate, the cover could be an entity, so that its constants (`r`, `k`) become parameters.
5. **Data.** `coverNimes.csv` needs a `vegetIndex` column before the Nîmes landscape can run. See also §13.3 of the ODD.
