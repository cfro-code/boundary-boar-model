---
tool: Claude Code (Claude Opus 5.5)
date: 2026-12-07
project: boundary-boar-model
status: draft
---

# Sensitivity analysis of BOUNDARYBOAR V4: in Cormas and in OpenMOLE

These recommendations are for the Pharo port of V4 (`BoundaryBoar-Model`, described in `PORT.md` of the repo; plan `2026-12-07-v4-reimplementation-plan.md`).

- **Cormas** is for quick, visual analyses on one machine, run by Céline herself.
- **OpenMOLE** is for global analyses (Morris, Sobol) and calibration, which need thousands of runs.

The parameter ranges below are proposals. Céline must check them against the literature and her field knowledge before any run.

## 1. Facts that shape the design

Each was checked in the image on 2026-12-07.

- **The model is deterministic.** No method of the model uses randomness. One run per parameter point is enough, and replicates only repeat the same numbers.
  - Check this once before any analysis: run the default point twice and compare `popBoarSize` at t = 38.
  - Seeds and replicates matter again only if randomness is added later.
- **One Montpellier run (1990–2028, 38 steps) takes about 10 s** in the image. A Pharo started from the command line adds a few seconds per run to load the image and the data.
- **`BBModel new` resets every class parameter to its default** (`CMModel>>initializeParameters`). Outside the Cormas tools, create the model first, then set the parameters, then call the init.
  - Checked: with `BBDriven lethality: 0.3` set after `BBModel new`, the run gives 641.2 boars in 2000. The ODD's replica gives 641; the default gives 919.
- **27 numerical parameters and one Boolean are reachable** (table in §2). They are class-side `<parameter…>` methods of the model and entity classes.
- **Important quantities are not parameters.** No analysis tool can reach them without a change to the code:
  - `BBCover r` (.4) and `BBCover k` (20), the reference growth rate and carrying capacity. They are probably the most influential numbers of the model: with r = .6, the replica gives 2617 boars in 2000 instead of 919. They are class-side values of `BBCover`, which is not a Cormas entity.
  - `BBCover maxAcornUrbanReduction` (.7), the tables `kRefByCover`, `rRefByCover`, the modifier weights, `preferedDensityByProfil` and `policyCosts`.
  - Numbers written in methods: the initial boars (.02 and .01 of K), the association profiles (.5 / .2 / .3 and .1 / .5 / .4), the urban thresholds (.3, .5, .8), the year 28 of the hunting target, the policy step .25.

  Recommendation 2 of `PORT.md` asks Céline to make the important ones parameters. At least r and k must be reachable before a global analysis. Otherwise the analysis misses the main driver.
- **Two pairs of parameters are weights that sum to 1:** `wasteDensityPredictor` + `wasteLivingStandardPredictor` (.6 + .4), and `feedingDensityPredictor` + `feedingCoexistencePredictor` (.3 + .7).
  - Vary one weight `w` of each pair and set the other to `1 − w`. Never vary both independently: that also changes the overall level of waste and feeding, and mixes two effects.
  - Cormas analyses cannot couple two parameters, so in Cormas vary only one weight of each pair. A cleaner fix is a single parameter per pair in the model.
- **Many parameters act only after 2018.** City policies, DDTM requests and interventions start at t = 29. Up to 2018, the outputs cannot depend on these parameters:
  - `costWeight`, `brushcuttingIntensity`, `interventionCapacity`, `dissatisfactionThreshold`, `interventionSatThreshold`;
  - the lethality and pressure of stands and traps;
  - `autonomousCityPolicy`.

  Analyse them on 2019–2028 outputs only, or they look uninfluential when they are only late.

## 2. Parameters and proposed ranges

| class | parameter | default | proposed range | acts on | from |
|---|---|---|---|---|---|
| `BBPopBoar` | `thetaDensityDep` | 1.5 | 0.5 – 3 | growth (shape of density dependence) | 1990 |
| `BBPopBoar` | `maxDispRateDensity` | .1 | .05 – .3 | density dispersal | 1990 |
| `BBPopBoar` | `speedDispRateDensity` | 5 | 1 – 10 | density dispersal | 1990 |
| `BBRoad` | `permeability` | .5 | .2 – .8 | crossing | 1990 |
| `BBRoad` | `mortalityDispersion` | .05 | .01 – .1 | deaths while crossing (counted, not subtracted) | 1990 |
| `BBRoad` | `mortalityNeighbors` | .005 | .001 – .02 | deaths beside roads | 1990 |
| `BBHighway` | `permeability` | 0 | 0 – .1 | crossing | 1990 |
| `BBRiver` | `permeability` | 1 | .5 – 1 | crossing | 1990 |
| `BBRiver` | `attractivityRate` | 1 | 0 – 2 | attraction of plots beside rivers | 1990 |
| `BBDriven` | `lethality` | .1 | .05 – .3 | hunting kills | 1992 |
| `BBDriven` | `dispersionPressure` | .3 | .1 – .5 | hunting dispersal | 1991 |
| `BBLocalHuntingGroup` | `minDrivens` | .025 | .01 – .05 | number of hunts in 1990 | 1991 |
| `BBLocalHuntingGroup` | `maxDrivens` | .9 | .5 – 1 | number of hunts from 2018 | 1991 |
| `BBLocalHuntingGroup` | `displacedDrivens` | .1 | 0 – .3 | relocation of hunts | 1992 |
| `BBPlot` | `wasteDensityPredictor` (and `wasteLivingStandardPredictor` = 1 − it) | .6 | .3 – .9 | waste accessibility → urban K and r | 1990 |
| `BBPlot` | `feedingDensityPredictor` (and `feedingCoexistencePredictor` = 1 − it) | .3 | .1 – .6 | feeding → urban K and r | 1990 |
| `BBStand` | `lethality` | .4 | .2 – .6 | kills of DDTM stands | 2019 |
| `BBStand` | `dispersionPressure` | .1 | 0 – .3 | dispersal | 2019 |
| `BBTrapping` | `lethality` | .7 | .5 – .9 | kills of DDTM traps | 2019 |
| `BBTrapping` | `dispersionPressure` | .05 | 0 – .2 | dispersal | 2019 |
| `BBDDTM` | `interventionCapacity` | 5 | 0 – 20 (integer) | interventions per year | 2019 |
| `BBNeighborhoodAsso` | `interventionSatThreshold` | .9 | .5 – 1.5 | requests to the DDTM | 2019 |
| `BBNeighborhoodAsso` | `dissatisfactionThreshold` | .6 | .4 – .8 | city decisions (autonomous only) | 2019 |
| `BBCity` | `costWeight` | .05 | 0 – .2 | city decisions (autonomous only) | 2019 |
| `BBCity` | `brushcuttingIntensity` | .1 | .05 – .3 | brush-cutting (autonomous only) | 2019 |
| `BBModel` | `autonomousCityPolicy` | false | false / true | scenario, not a factor | 2019 |
| `BBCover` (not reachable yet) | `r` | .4 | .3 – .6 | growth everywhere | 1990 |
| `BBCover` (not reachable yet) | `k` | 20 | 15 – 30 | carrying capacity everywhere | 1990 |

`BBDriven lethality` acts from 1992 because the hunts of a year kill only from the next year.

`dissatisfactionThreshold`, `costWeight` and `brushcuttingIntensity` only matter when `autonomousCityPolicy` is true. Analyse them in that scenario only.

## 3. Outputs

Use a few scalar outputs per run, all from existing probes, at fixed years. Use the same outputs in both tools.

| output | probe | when | why |
|---|---|---|---|
| boars in 2000, 2018, 2028 | `popBoarSize` | t = 10, 28, 38 | colonisation, plateau, end |
| total bag 2019–2028 | `bagCount` | sum over t = 29…38 | hunting efficiency |
| road collisions 2019–2028 | `roadCollision` | sum over t = 29…38 | traffic risk |
| urban boars 2019–2028 | `urbanPopBoarSize` | mean over t = 29…38 | the conflict in towns |
| satisfaction 2028 | `meanNeighborhoodAssoSatisfaction` | t = 38 | the social outcome |
| boars of Montferrier and Mosson | `montferrierPopBoarSize`, `mossonPopBoarSize` | t = 38 | the two local case studies of V4 |

The number of DDTM requests is not a probe yet. It is `(model @@ BBDDTM) first cityRequest size`, read after each step. It could become a `<probe>` of `BBModel` if it is needed.

**Avoid t = 37 (2027) alone.** The acorn series makes it a year with few acorns, so outputs at that step swing.

## 4. In Cormas

### What Cormas offers

`CMSensitivityAnalysis` (package `Cormas-Core`), with a set-up window, a runner and charts in `Cormas-UI`:

- **designs:** full factorial (default) or one factor at a time (`beOneFactorAtATime`);
- **values** given as a list per parameter. In the window, they can also be generated over a range (`CMRangeSamplingMethod`) or drawn at random between two bounds (`CMMonteCarloSamplingMethod`). Random values are still combined factorially: this is not a Latin hypercube;
- **parameters** of the model or of any entity class (`parameter:of:values:`). The parameters are set back after each run;
- **records** at the last step only, or at init, every n steps and at the last step (`recordEvery:`);
- **export** to a folder: `analysis.json`, `results.csv` (the model probes) and `results-<Class>.csv` per recorded entity class (here `BBHuntingUnit` and `BBAdministrativeTerritory` too);
- **runs** in the image, in this process or in the background, with pause and stop. There is no parallel run.

Checked on 2026-12-07: an analysis on `initExampleForest` / `stepExample` ran. It gave 49.31 boars at t = 5 with θ = 1.5, the value of the ODD.

Cormas has no Morris, Sobol or Latin hypercube design, and no calibration. Use OpenMOLE for those (§5).

### Recommended steps

**Step C0: check determinism and the cost** (2 runs, under 1 min). Run the default point twice. The results must be equal to the last digit.

**Step C1: one factor at a time on all reachable factors** (about 23 factors × 5 values ≈ 115 runs, about 20 min).

- Use 5 values per factor over the range of §2, the default included, and `recordEvery: 1` to see trajectories.
- For each pair of weights, vary only the first one.
- This shows which parameters move which output, and whether the response is linear, has thresholds or saturates.
- Its limit is that it says nothing about interactions.

```smalltalk
| simulation analysis |
simulation := (CMSimulation for: BBModel new)
	activeInitSelector: #initMtp90;
	activeControlSelector: #stepEvolutionFrom90;
	stopAfterStep: 38;
	yourself.
analysis := (CMSensitivityAnalysis on: simulation)
	parameter: #thetaDensityDep of: BBPopBoar values: #( 0.5 1 1.5 2 3 );
	parameter: #maxDispRateDensity of: BBPopBoar values: #( 0.05 0.1 0.15 0.2 0.3 );
	parameter: #lethality of: BBDriven values: #( 0.05 0.1 0.15 0.2 0.3 );
	parameter: #permeability of: BBRoad values: #( 0.2 0.35 0.5 0.65 0.8 );
	"… the other factors of §2"
	beOneFactorAtATime;
	replicates: 1;
	recordEvery: 1;
	yourself.
analysis run.
analysis export
```

**Step C2: full factorial on the four to six factors that matter most in C1** (3 levels each: 81 to 729 runs, 15 min to 2 h).

- Likely candidates are `thetaDensityDep`, `maxDispRateDensity`, `BBDriven lethality`, `BBDriven dispersionPressure`, `maxDrivens`, and `BBRoad permeability`.
- Use it to look for interactions. A classic one: hunting pressure interacting with dispersal, where hunts push boars into towns.
- The Cormas charts (`canvasOf:against:groupedBy:`) show one output against one factor, grouped by another.

**Step C3: management scenarios after 2018** (a factorial on management levers, read on 2019–2028 outputs).

- Factors:
  - `autonomousCityPolicy` (false / true);
  - `interventionCapacity` (0 / 5 / 10 / 20);
  - `interventionSatThreshold` (.5 / .9 / 1.3);
  - `BBDriven lethality` (.1 / .2).
- This gives 48 runs, about 8 min.
- These are the questions of the model, more than a sensitivity analysis, and Céline can discuss them with stakeholders.

**Step C4 (once r and k are parameters):** add them to C1 and C2. Expect them to dominate.

### Practical points

- Results stay in memory until `export`. Export after each analysis, to a folder named after it.
- To compare with the reference run, always put the default value in the list of each factor. The one-factor-at-a-time design of Cormas runs exactly the listed values (3 values of one factor and 2 of another give 5 runs), so the default point is there only if it is listed.
- Keep one analysis per question. One huge factorial is hard to read in the Cormas charts.

## 5. In OpenMOLE

### What OpenMOLE adds

- **Many runs in parallel:** on many cores, a cluster (SLURM) or EGI. 10 000 runs of 15 s take about 40 h on one core, or under an hour on 64 cores.
- **Global methods:**
  - Morris screening (`SensitivityMorris`);
  - Sobol indices with Saltelli's estimator (`SensitivitySaltelli`);
  - Latin hypercube and Sobol sequence sampling (`DirectSampling`);
  - the space of reachable patterns (`PSEEvolution`);
  - calibration (`NSGA2Evolution`, ABC).
- **Derived inputs** (`1 − w` for the pairs of weights) are easy to express in a `ScalaTask`.

Documentation: <https://openmole.org/Sensitivity.html>, <https://openmole.org/Any+Other+Executable.html>. Parameter names changed between versions: `sample` / `level` in older pages, `repetitions` / `levels` / `samples` in 9.x and 10.x. Check the documentation of the version that will be used.

### What must be built first

OpenMOLE runs the model as an external program, through a `ContainerTask` (a Docker image) or a `SystemExecTask` (a command on the machine). Neither exists for this model yet.

1. **A headless run.** Pharo can run code from the command line (`pharo BoundaryBoar.image eval "…"`), so the model needs no new code. A script, passed with `eval` or loaded with `st`:
   1. creates the model with `BBModel new`;
   2. sets the parameters received as arguments, after `new` (see §1);
   3. calls `initMtp90`, then runs t = 1…38 with `simulationContext currentTimeStep: t` and `stepEvolutionFrom90`, as in the Playground script of `PORT.md`;
   4. writes the outputs of §3 to `out.csv`, one line with a header, or prints them on standard output.

   **Ask first:** if this script becomes a class-side method of the model (for example `BBModel class>>runHeadlessWith:`), it is new model code, to agree with Oleksandr and Céline.
2. **A Docker image** with the Pharo 13 VM, the image with Cormas and `BoundaryBoar` loaded, and the `data/` folder. Build it from a released Cormas image, so that runs can be repeated. Pin the commit of the model in the image name.
3. **A check** that the headless run gives the same numbers as the image: 919.1 boars at t = 10, and 4065.4 at t = 38 with the defaults.

### Sketch of the workflow

This sketch is not tested. Adapt the syntax to the OpenMOLE version.

```scala
// inputs
val theta = Val[Double]
val maxDisp = Val[Double]
val drivenLethality = Val[Double]
val wasteDensity = Val[Double]
val wasteLiving = Val[Double]
// outputs
val boars2018 = Val[Double]
val boars2028 = Val[Double]
val bag = Val[Double]
val urbanBoars = Val[Double]
val satisfaction = Val[Double]

// derived input: the two weights sum to 1
val weights = ScalaTask("val wasteLiving = 1.0 - wasteDensity") set (
  inputs += wasteDensity, outputs += (wasteDensity, wasteLiving))

val model = ContainerTask(
  "registry.example/boundaryboar:<commit>",
  """pharo BoundaryBoar.image st run.st --theta=${theta} --maxDisp=${maxDisp} --lethality=${drivenLethality} --wasteDensity=${wasteDensity} --wasteLiving=${wasteLiving}"""
) set (
  inputs += (theta, maxDisp, drivenLethality, wasteDensity, wasteLiving),
  // read out.csv and map its columns to the outputs, or parse standard output
  outputs += (boars2018, boars2028, bag, urbanBoars, satisfaction)
)

SensitivityMorris(
  evaluation = weights -- model,
  inputs = Seq(
    theta in (0.5, 3.0),
    maxDisp in (0.05, 0.3),
    drivenLethality in (0.05, 0.3),
    wasteDensity in (0.3, 0.9)),
  outputs = Seq(boars2018, boars2028, bag, urbanBoars, satisfaction),
  repetitions = 10,
  levels = 10
) hook display
```

### Recommended steps

**Step O1: Morris screening on all factors.**

- Use the factors of §2, including r and k once reachable: about 22 factors with one weight per pair. With 10 trajectories that is r(k+1) ≈ 230 runs, under an hour on a few cores.
- Run it twice:
  - the "1990–2018" factors on `boars2018`;
  - all factors on the 2019–2028 outputs, with `autonomousCityPolicy` fixed (once false, once true).
- Keep the factors with a high μ* (mean absolute effect). A high σ means non-linearity or interactions.

**Step O2: Sobol indices on the 6 to 10 factors kept.**

- Saltelli's estimator costs N(k + 2) runs: with N = 1000 and k = 8, about 10 000 runs (a cluster, or a night on 64 cores).
- First-order indices give each factor's share of the variance. Total indices add its interactions.
- Check convergence: compare N = 500 with N = 1000.

**Step O3: Latin hypercube (`DirectSampling` with `LHS`, 500 to 1000 points)** on the same factors, for response surfaces and scatterplots. These are often more readable for Céline and stakeholders than indices.

**Step O4 (optional): calibration and patterns.**

- With observed data, for example hunting bags of the Hérault by year, `NSGA2Evolution` can fit the poorly known parameters: r, k, the dispersal and hunting parameters.
- `PSEEvolution` on (boars 2028, satisfaction 2028) shows which outcomes the model can produce at all. It is useful to discuss management scenarios.

Real data are needed before a calibration is meaningful. V4 itself is not calibrated (§13 of the ODD).

### Practical points

- **Startup cost:** a run in a fresh Pharo loads the image and the CSV data, a few seconds on top of the 10 s run. For Sobol, a script that runs several points in one Pharo process saves time. Start with one point per process and measure.
- **Determinism:** OpenMOLE does not need `Replication` while the model has no randomness. Add a seed input only if randomness is added.
- **Version:** record the commit of the model and the Cormas version in each result folder, as Cormas does in `analysis.json`.

## 6. Order and decisions to take

1. Decide with Céline on the ranges of §2.
2. Make r and k (and if possible the initial boars and the association profiles) parameters. This is a model change, to be agreed with Céline.
3. Run Cormas C0 and C1 in the image. This needs no new code.
4. Decide on the headless script and the Docker image (Oleksandr), then OpenMOLE O1 and O2.
5. Run C3 or O3 on management scenarios with the factors that matter.

Wait for the VisualWorks run of V4 from Céline before publishing any result: the Pharo port still differs slightly from the replica after 2012 (`PORT.md`).
