"
I am the population of wild boars of one plot: a real number of boars that grows, disperses to the neighbouring plots and is killed by hunting and cars.

## Responsibility:

- Grow each year with theta-logistic growth, from the growth rate and carrying capacity of my plot.
- Send boars to the neighbouring plots that are less saturated than mine, when my plot is crowded or hunted, and receive those of my neighbours; roads, highways and rivers on the edges stop some of them.
- Lose the boars killed by driven hunts, stands, traps and by cars on the roads of my edges.

## Collaborators:

- `BBPlot`: my plot, where I am located; its `BBCover` gives r and K, its neighbours and arcs decide where boars go.
- `BBArc`: stops dispersing boars, and a `BBRoad` counts the boars killed while crossing and kills those living beside it.
- `BBDriven`, `BBStand`, `BBTrapping`: kill boars and scare them away.
- `BBModel`: asks all populations to compute their flows from the same state (`repartition:`), then to apply them (`dispersion`).

## Public API and Key Messages

- `boars`: the number of boars.
- `growth`, `repartition: #density` or `repartition: #hunting`, `dispersion`.
- `drivenMortality`, `standMortality`, `trappingMortality`, `roadMortality`.
- `saturation`, `urbanBoars`, `maxUrbanBoars`.

```
model := BBModel new.
model initExampleForest.
model stepExample.
(model cellAt: 2 at: 2) popBoar boars. """"24.708""""
```

## Internal Representation

- `boars`: a Float; `previousSize`: the number before the growth of the year.
- `nbArriving`, `nbLeaving`: the flows of the dispersal in progress.
- Class side: `thetaDensityDep`, the theta of growth; `maxDispRateDensity` and `speedDispRateDensity`, the maximum rate and steepness of density dispersal.

### Implementation Points

As in V4:

- The permeability of an arc is applied twice to the boars that cross it (`stoppedByArc:for:`).
- The boars killed while crossing a road are counted in its `collision` but stay alive, and so do those that are stopped and cannot escape: only the boars that arrive leave.
- The stopped boars escape in equal shares to the directions where nobody was stopped, without meeting the arcs of these edges.
"
Class {
	#name : 'BBPopBoar',
	#superclass : 'CMAgent',
	#instVars : [
		'boars',
		'previousSize',
		'nbArriving',
		'nbLeaving'
	],
	#classInstVars : [
		'thetaDensityDep',
		'maxDispRateDensity',
		'speedDispRateDensity'
	],
	#category : 'BoundaryBoar-Model',
	#package : 'BoundaryBoar-Model'
}

{ #category : 'parameters' }
BBPopBoar class >> maxDispRateDensity [
	"The share of the boars of a full plot that leave it when its neighbours are empty"

	<parameterFloatMin: 0 max: 1 default: 0.1>
	^ maxDispRateDensity
]

{ #category : 'parameters' }
BBPopBoar class >> maxDispRateDensity: aNumber [

	maxDispRateDensity := aNumber
]

{ #category : 'parameters' }
BBPopBoar class >> speedDispRateDensity [
	"How sharply density dispersal rises with saturation"

	<parameterFloatMin: 0.1 max: 20 default: 5>
	^ speedDispRateDensity
]

{ #category : 'parameters' }
BBPopBoar class >> speedDispRateDensity: aNumber [

	speedDispRateDensity := aNumber
]

{ #category : 'parameters' }
BBPopBoar class >> thetaDensityDep [
	"The theta of theta-logistic growth: the higher, the later crowding slows growth down"

	<parameterFloatMin: 0.1 max: 5 default: 1.5>
	^ thetaDensityDep
]

{ #category : 'parameters' }
BBPopBoar class >> thetaDensityDep: aNumber [

	thetaDensityDep := aNumber
]

{ #category : 'control' }
BBPopBoar >> availableHabitatAround [
	"The mean free share of my neighbouring plots"

	| neighbours |
	neighbours := self cell neighbours.
	neighbours isEmpty ifTrue: [ ^ 0 ].
	^ (neighbours
		   inject: 0
		   into: [ :sum :p | sum + (1 - p popBoar saturation) ])
	  / neighbours size
]

{ #category : 'accessing' }
BBPopBoar >> boars [

	^ boars
]

{ #category : 'accessing' }
BBPopBoar >> boars: aNumber [

	boars := aNumber
]

{ #category : 'control' }
BBPopBoar >> dispersingCandidates: pressure [
	"The boars that try to leave, because my plot is crowded (#density) or hunted (#hunting)"

	pressure = #density ifTrue: [
		^ boars * self effectiveDispersionDensity min: boars ].
	pressure = #hunting ifTrue: [
		^ boars * self dispersionHunting min: boars ].
	self error: 'Unknown pressure ' , pressure printString
]

{ #category : 'control' }
BBPopBoar >> dispersion [

	boars := boars - nbLeaving + nbArriving max: 0
]

{ #category : 'control' }
BBPopBoar >> dispersionDensity [
	"The share of my boars that would leave a full plot: from 0 when my plot is empty to maxDispRateDensity when it is full, rising exponentially"

	| a max |
	a := self class speedDispRateDensity.
	max := self class maxDispRateDensity.
	^ max * ((a * self saturation) exp - 1) / (a exp - 1)
]

{ #category : 'control' }
BBPopBoar >> dispersionHunting [
	"The share of my boars scared away by the regulations on my plot"

	^ (self cell occupantsOfClass: BBRegulation)
		  inject: 0
		  into: [ :pressure :each | pressure + each dispersionPressure ]
]

{ #category : 'control' }
BBPopBoar >> drivenMortality [

	(self cell occupantsOfClass: BBDriven) do: [ :d |
		boars := boars - d nbBoarsKilled ].
	boars := boars max: 0
]

{ #category : 'control' }
BBPopBoar >> effectiveDispersionDensity [

	^ self dispersionDensity * self availableHabitatAround
]

{ #category : 'control' }
BBPopBoar >> escapeDirectionsFrom: stopped [

	^ (stopped keys select: [ :dir | (stopped at: dir) = 0 ]) asSet
]

{ #category : 'control' }
BBPopBoar >> growth [
	"Theta-logistic growth with the r and K of my plot, where it can hold boars. Unlike V4, boars far above K drop to 0 rather than below"

	| r K N |
	r := self cell cover growthPotential.
	K := self cell cover carryingCapacity.
	N := boars.
	K > 0 ifTrue: [
			boars := N
			         +
			         (r * N
			          * (1 - (N / K raisedTo: self class thetaDensityDep)))
				         max: 0 ]
]

{ #category : 'initialization' }
BBPopBoar >> initialize [

	super initialize.
	boars := 0.
	previousSize := 0.
	nbArriving := 0.
	nbLeaving := 0
]

{ #category : 'accessing' }
BBPopBoar >> maxUrbanBoars [
	"The urban boars there would be if my plot were full"

	| cover |
	cover := self cell cover.
	cover habitatQuality <= 0 ifTrue: [ ^ 0 ].
	^ cover carryingCapacity
	  *
	  (cover valueFor: #K base: (cover relativeKFor: #City) cover: #City)
	  / cover habitatQuality * self urbanUseFactor
]

{ #category : 'accessing' }
BBPopBoar >> nbArriving [

	^ nbArriving
]

{ #category : 'accessing' }
BBPopBoar >> nbArriving: aNumber [

	nbArriving := aNumber
]

{ #category : 'accessing' }
BBPopBoar >> nbLeaving [

	^ nbLeaving
]

{ #category : 'accessing' }
BBPopBoar >> nbLeaving: aNumber [

	nbLeaving := aNumber
]

{ #category : 'control' }
BBPopBoar >> neighbourAttractivityFor: dir [

	^ (self cell neighbourPlotTowards: dir) attractivity
]

{ #category : 'control' }
BBPopBoar >> potentialDispersionFor: candidates [
	"How many of the candidates go towards each welcoming direction, in proportion to the attractivity of the plot there"

	| welcoming totalAttr potential |
	welcoming := self welcomingPopBoars.
	welcoming isEmpty ifTrue: [ ^ Dictionary new ].
	totalAttr := welcoming keys
		             inject: 0
		             into: [ :sum :dir |
		             sum + (self neighbourAttractivityFor: dir) ].
	totalAttr <= 0 ifTrue: [ ^ Dictionary new ].
	potential := Dictionary new.
	welcoming keysDo: [ :dir |
			potential
				at: dir
				put: (self neighbourAttractivityFor: dir) / totalAttr * candidates ].
	^ potential
]

{ #category : 'accessing' }
BBPopBoar >> previousSize [

	^ previousSize
]

{ #category : 'accessing' }
BBPopBoar >> previousSize: aNumber [

	previousSize := aNumber
]

{ #category : 'control' }
BBPopBoar >> redistributeStopped: stopped into: potential escape: escape [
	"Share the boars stopped in all directions equally between the escape directions, where they arrive without meeting any arc"

	| totalStopped redistribution |
	escape isEmpty ifTrue: [ ^ self ].
	totalStopped := stopped values
		                inject: 0
		                into: [ :total :each | total + each ].
	totalStopped <= 0 ifTrue: [ ^ self ].
	redistribution := totalStopped / escape size.
	escape do: [ :dir |
		potential at: dir put: (potential at: dir) + redistribution ]
]

{ #category : 'control' }
BBPopBoar >> repartition: pressure [
	"Compute where my dispersing boars go, from the state of all plots before anybody moves, and add them to the arrivals of my neighbours. As in V4, only the boars that arrive leave me: those killed while crossing a road and those stopped without escape stay"

	| candidates potential stopped escape leaving |
	boars <= 0 ifTrue: [ ^ self ].
	candidates := self dispersingCandidates: pressure.
	candidates <= 0 ifTrue: [ ^ self ].
	potential := self potentialDispersionFor: candidates.
	potential isEmpty ifTrue: [ ^ self ].
	stopped := (self stoppedDispersionFrom: potential) first.
	escape := self escapeDirectionsFrom: stopped.
	self redistributeStopped: stopped into: potential escape: escape.
	leaving := potential values
		           inject: 0
		           into: [ :sum :each | sum + each ].
	nbLeaving := nbLeaving + leaving.
	self setNbMigrant: potential
]

{ #category : 'control' }
BBPopBoar >> roadMortality [
	"Cars on the roads of my edges kill boars of my plot, one road after the other. A road kills on both of its plots"

	self cell arcs do: [ :arcsByDir |
			arcsByDir at: #Road ifPresent: [ :road |
					| killed |
					killed := boars * road mortalityNeighbors.
					road collision: road collision + killed.
					boars := boars - killed ] ]
]

{ #category : 'accessing' }
BBPopBoar >> saturation [
	"How full my plot is, from 0 to 1; a plot that can hold no boar is full"

	| capacity |
	capacity := self cell cover carryingCapacity.
	capacity <= 0 ifTrue: [ ^ 1 ].
	^ (boars / capacity max: 0) min: 1
]

{ #category : 'control' }
BBPopBoar >> setNbMigrant: potentialMigrants [
	"Add the boars going in each direction to the arrivals of the population there"

	potentialMigrants keysAndValuesDo: [ :dir :migrants |
			| neighbour |
			neighbour := (self cell neighbourPlotTowards: dir) popBoar.
			neighbour nbArriving: neighbour nbArriving + migrants ]
]

{ #category : 'control' }
BBPopBoar >> standMortality [

	(self cell occupantsOfClass: BBStand) do: [ :s |
		boars := boars - s nbBoarsKilled ].
	boars := boars max: 0
]

{ #category : 'control' }
BBPopBoar >> stoppedByArc: aDir for: potentialMigrants [
	"The boars that the arcs of my edge in aDir stop, those that cars kill while they cross, and those that cross. As in V4, the permeability of an arc is applied twice: once to stop boars, and again to those that were not stopped. The arcs are met in the order highway, road, river"

	| stopped killed remaining arcsByDir |
	stopped := 0.
	killed := 0.
	remaining := potentialMigrants.
	arcsByDir := self cell arcs at: aDir.
	#( #Highway #Road #River ) do: [ :arcKey |
			arcsByDir at: arcKey ifPresent: [ :arcObj |
					| perm newlyStopped |
					perm := arcObj permeability.
					newlyStopped := remaining * (1 - perm).
					stopped := stopped + newlyStopped.
					remaining := remaining - newlyStopped.
					arcKey = #Road
						ifTrue: [
								| newlyKilled |
								newlyKilled := remaining * perm * arcObj mortalityDispersion.
								arcObj collision: arcObj collision + newlyKilled.
								killed := killed + newlyKilled.
								remaining := remaining * perm
								             * (1 - arcObj mortalityDispersion) ]
						ifFalse: [ remaining := remaining * perm ] ] ].
	^ Dictionary new
		  at: #stopped put: stopped;
		  at: #killed put: killed;
		  at: #survivors put: remaining;
		  yourself
]

{ #category : 'control' }
BBPopBoar >> stoppedDispersionFrom: potential [
	"Let the arcs of each direction act on the boars going there: potential then holds the boars that cross. Answer the boars stopped and killed in each direction"

	| stopped killed |
	stopped := Dictionary new.
	killed := Dictionary new.
	potential keys do: [ :dir |
			| result |
			result := self stoppedByArc: dir for: (potential at: dir).
			stopped at: dir put: (result at: #stopped).
			killed at: dir put: (result at: #killed).
			potential at: dir put: (result at: #survivors) ].
	^ Array with: stopped with: killed
]

{ #category : 'control' }
BBPopBoar >> trappingMortality [

	(self cell occupantsOfClass: BBTrapping) do: [ :t |
		boars := boars - t nbBoarsKilled ].
	boars := boars max: 0
]

{ #category : 'control' }
BBPopBoar >> updatePreviousSize [

	previousSize := boars
]

{ #category : 'accessing' }
BBPopBoar >> urbanBoars [
	"The boars that use the urban part of my plot: my boars in proportion to the part of towns in K, fewer in a good acorn year"

	| cover |
	cover := self cell cover.
	cover habitatQuality <= 0 ifTrue: [ ^ 0 ].
	^ boars
	  *
	  (cover valueFor: #K base: (cover relativeKFor: #City) cover: #City)
	  / cover habitatQuality * self urbanUseFactor
]

{ #category : 'accessing' }
BBPopBoar >> urbanUseFactor [
	"How much boars use towns, less in a year of good acorn mast"

	^ 1 - (self cell cover class maxAcornUrbanReduction
	   * self cell cover acornAvailability squared)
]

{ #category : 'control' }
BBPopBoar >> welcomingPopBoars [
	"The populations of the neighbouring plots that can welcome my boars, by direction: those that can hold boars and are not more saturated than mine"

	| welcoming |
	welcoming := Dictionary new.
	BBPlot directions do: [ :dir |
			(self cell neighbourPlotTowards: dir) ifNotNil: [ :neighbour |
					(neighbour isSuitableForBoar and: [
						 neighbour popBoar saturation <= self saturation ]) ifTrue: [
						welcoming at: dir put: neighbour popBoar ] ] ].
	^ welcoming
]
