"
I test the boar populations on the example landscape of seven plots: growth, density dispersal, the crossing of roads and the deaths beside them, against the values of the ODD description of V4 (sections 7.5 and 11.2).

## Responsibility:

- Check one step of growth and dispersal, plot by plot.
- Check the total boars of the four example landscapes over twenty years.
- Check the behaviours of V4 that are kept on purpose: the double permeability, the collisions counted but not subtracted, and the conservation of boars by dispersal.

## Collaborators:

- `BBModel` with `initExample…` and `stepExample`, `BBPopBoar`, `BBRoad`.

## Public API and Key Messages

- `totalsOf:` answers the total boars of an example at the time steps of the ODD.
"
Class {
	#name : 'BBPopBoarTest',
	#superclass : 'TestCase',
	#instVars : [
		'model'
	],
	#category : 'BoundaryBoar-Tests',
	#package : 'BoundaryBoar-Tests'
}

{ #category : 'helpers' }
BBPopBoarTest >> assertTotals: someTotals equal: expectedTotals [

	someTotals with: expectedTotals do: [ :actual :expected |
		self assert: actual closeTo: expected precision: 0.006 ]
]

{ #category : 'helpers' }
BBPopBoarTest >> centre [

	^ model cellAt: 2 at: 2
]

{ #category : 'tests' }
BBPopBoarTest >> testDispersalKeepsAllBoars [
	"As in V4, the boars killed while crossing and those stopped without escape stay at home: only the boars that arrive leave"

	| before |
	model := BBModel new.
	model initExampleRoads.
	self centre popBoar boars: 60.
	before := model popBoarSize.
	model popBoarDensityMovement.
	self assert: model popBoarSize closeTo: before.
	self assert: model roadCollision > 0
]

{ #category : 'tests' }
BBPopBoarTest >> testExampleForestTotals [

	self
		assertTotals: (self totalsOf: #initExampleForest)
		equal: #( 20 25.44 30.42 49.31 165.91 236.25 )
]

{ #category : 'tests' }
BBPopBoarTest >> testExampleRoadsForestTotals [

	self
		assertTotals: (self totalsOf: #initExampleRoadsForest)
		equal: #( 20 25.19 29.90 46.98 144.26 234.41 )
]

{ #category : 'tests' }
BBPopBoarTest >> testExampleRoadsTotals [

	self
		assertTotals: (self totalsOf: #initExampleRoads)
		equal: #( 20 25.19 29.92 46.99 123.34 154.16 )
]

{ #category : 'tests' }
BBPopBoarTest >> testExampleStartsWith20BoarsInTheCentre [

	model := BBModel new.
	model initExample.
	self assert: self centre popBoar boars equals: 20.
	self assert: model popBoarSize equals: 20.
	self assert: (model @@ BBPopBoar) size equals: 7
]

{ #category : 'tests' }
BBPopBoarTest >> testExampleTotals [

	self
		assertTotals: (self totalsOf: #initExample)
		equal: #( 20 25.44 30.40 48.47 131.11 155.25 )
]

{ #category : 'tests' }
BBPopBoarTest >> testGrowthIsThetaLogistic [

	| popBoar cover |
	model := BBModel new.
	model initExampleForest.
	popBoar := self centre popBoar.
	cover := self centre cover.
	popBoar growth.
	self assert: popBoar boars closeTo: 20 + (cover growthPotential * 20
		 * (1 - (20 / cover carryingCapacity raisedTo: 1.5)))
]

{ #category : 'tests' }
BBPopBoarTest >> testGrowthNeverMakesBoarsNegative [
	"Far above K, growth would answer a negative number; V4 then leaves it negative until the next dispersal"

	| popBoar |
	model := BBModel new.
	model initExampleForest.
	popBoar := self centre popBoar.
	popBoar boars: 1000.
	popBoar growth.
	self assert: popBoar boars equals: 0
]

{ #category : 'tests' }
BBPopBoarTest >> testHighwayStopsEveryBoar [

	| result |
	model := BBModel new.
	model initExampleRoads.
	(self centre arcs at: #N) at: #Highway put: (BBHighway new
			 initializePermeability;
			 yourself).
	result := self centre popBoar stoppedByArc: #N for: 100.
	self assert: (result at: #stopped) closeTo: 100.
	self assert: (result at: #survivors) closeTo: 0
]

{ #category : 'tests' }
BBPopBoarTest >> testOneStepInTheForest [
	"ODD 11.2: the centre has 24.708 boars after one step and each neighbour 0.122"

	model := BBModel new.
	model initExampleForest.
	model stepExample.
	self
		assert: self centre popBoar boars
		closeTo: 24.708
		precision: 0.0005.
	self centre neighbours do: [ :each |
		self assert: each popBoar boars closeTo: 0.122 precision: 0.0005 ]
]

{ #category : 'tests' }
BBPopBoarTest >> testRemovedCornersAreNobodysNeighbours [

	model := BBModel new.
	model initExample.
	self assert: (model cellAt: 3 at: 1) isRemoved.
	self assert: (model cellAt: 3 at: 3) isRemoved.
	self assert: self centre neighbours size equals: 6.
	self assert: (model cellAt: 2 at: 1) neighbours size equals: 3
]

{ #category : 'tests' }
BBPopBoarTest >> testRoadAppliesItsPermeabilityTwice [
	"As in V4: of 100 boars that meet a road, 50 are stopped, 1.25 are counted as killed and 23.75 cross"

	| result road |
	model := BBModel new.
	model initExampleRoads.
	road := (self centre arcs at: #NE) at: #Road.
	result := self centre popBoar stoppedByArc: #NE for: 100.
	self assert: (result at: #stopped) closeTo: 50.
	self assert: (result at: #killed) closeTo: 1.25.
	self assert: (result at: #survivors) closeTo: 23.75.
	self assert: road collision closeTo: 1.25
]

{ #category : 'tests' }
BBPopBoarTest >> testRoadKillsBoarsOnBothSides [
	"The centre has roads on its NE and SE edges, and the plot at its NE has roads on its SW and NW edges"

	| northEast |
	model := BBModel new.
	model initExampleRoads.
	northEast := model cellAt: 1 at: 3.
	northEast popBoar boars: 10.
	model @@ BBPopBoar do: [ :each | each roadMortality ].
	self
		assert: self centre popBoar boars
		closeTo: 20 * (0.995 raisedTo: 2).
	self
		assert: northEast popBoar boars
		closeTo: 10 * (0.995 raisedTo: 2).
	self
		assert: model roadCollision
		closeTo:
		20 - (20 * (0.995 raisedTo: 2)) + (10 - (10 * (0.995 raisedTo: 2)))
]

{ #category : 'tests' }
BBPopBoarTest >> testStoppedBoarsEscapeWhereNothingStopsThem [
	"As in V4, the boars stopped on all edges are shared equally between the directions where nothing stopped any boar, and arrive there without meeting an arc"

	| stopped potential |
	model := BBModel new.
	model initExampleRoads.
	stopped := Dictionary new
		           at: #NE put: 10;
		           at: #SE put: 6;
		           at: #N put: 0;
		           at: #S put: 0;
		           yourself.
	potential := Dictionary new
		             at: #NE put: 5;
		             at: #SE put: 3;
		             at: #N put: 2;
		             at: #S put: 1;
		             yourself.
	self centre popBoar
		redistributeStopped: stopped
		into: potential
		escape: (self centre popBoar escapeDirectionsFrom: stopped).
	self assert: (potential at: #N) equals: 10.
	self assert: (potential at: #S) equals: 9.
	self assert: (potential at: #NE) equals: 5
]

{ #category : 'tests' }
BBPopBoarTest >> testWelcomingNeighboursAreLessSaturated [

	model := BBModel new.
	model initExampleForest.
	(model cellAt: 1 at: 2) popBoar boars: 30.
	self deny: (self centre popBoar welcomingPopBoars includesKey: #N).
	self assert: (self centre popBoar welcomingPopBoars includesKey: #S)
]

{ #category : 'helpers' }
BBPopBoarTest >> totalsOf: anInitSelector [
	"The total boars of an example at the time steps 0, 1, 2, 5, 10 and 20"

	| totals |
	model := BBModel new.
	model perform: anInitSelector.
	totals := OrderedCollection with: model popBoarSize.
	1 to: 20 do: [ :t |
			model stepExample.
			(#( 1 2 5 10 20 ) includes: t) ifTrue: [
				totals add: model popBoarSize ] ].
	^ totals asArray
]
