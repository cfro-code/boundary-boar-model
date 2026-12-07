"
I test the landscape of Montpellier as `BBModel>>initMtp90` creates it: the grid, the plots read from the plot table, their covers, territories and arcs, and the people created on them.

## Responsibility:

- Check the hexagonal grid: its size, the ids and the directions of neighbours.
- Check what is read from the plot and cover tables.
- Check the numbers of territories, arcs and agents given by the ODD description of V4.

## Collaborators:

- `BBModel`, initialised once for all my tests by `BBMontpellierResource`.

## Public API and Key Messages

- `plotAt:at:` answers the plot of a row and column.
"
Class {
	#name : 'BBLandscapeTest',
	#superclass : 'TestCase',
	#instVars : [
		'model'
	],
	#category : 'BoundaryBoar-Tests',
	#package : 'BoundaryBoar-Tests'
}

{ #category : 'accessing' }
BBLandscapeTest class >> resources [

	^ { BBMontpellierResource }
]

{ #category : 'helpers' }
BBLandscapeTest >> plotAt: row at: column [

	^ model cellAt: row at: column
]

{ #category : 'running' }
BBLandscapeTest >> setUp [

	super setUp.
	model := BBMontpellierResource current model
]

{ #category : 'tests' }
BBLandscapeTest >> testAcornsOf1990 [

	self
		assert: (self plotAt: 10 at: 1) cover acornAvailability
		equals: 0.5
]

{ #category : 'tests' }
BBLandscapeTest >> testArcs [

	self assert: (model @@ BBRoad) size equals: 187.
	self assert: (model @@ BBHighway) size equals: 62.
	self assert: (model @@ BBRiver) size equals: 101
]

{ #category : 'tests' }
BBLandscapeTest >> testArcsAreSharedByTheTwoPlotsOfTheirEdge [

	model plots do: [ :plot |
			#( #N #NE #SE #S #SW #NW ) do: [ :direction |
					(plot arcs at: direction) keysAndValuesDo: [ :type :arc |
							self
								assert: (((plot neighbourPlotTowards: direction) arcs at:
										  (BBPlot oppositeOf: direction)) at: type)
								identicalTo: arc ] ] ]
]

{ #category : 'tests' }
BBLandscapeTest >> testArcsFollowTheEdgeCodes [

	model plots do: [ :plot |
			#( #N #NE #SE #S #SW #NW ) do: [ :direction |
					(plot neighbourPlotTowards: direction) ifNotNil: [
							self
								assert: ((plot arcs at: direction) values
										 collect: [ :each | each arcType ]
										 as: Set)
								equals:
									((plot perform: ('edge' , direction) asSymbol) asSet
										 collect: [ :letter | BBArc typeForLetter: letter ]) ] ] ]
]

{ #category : 'tests' }
BBLandscapeTest >> testAssociations [

	self assert: (model @@ BBNeighborhoodAsso) size equals: 53.
	self
		assert: (model @@ BBNeighborhoodAsso count: [ :each |
				 each cell administrativeName = 'MMM' ])
		equals: 36
]

{ #category : 'tests' }
BBLandscapeTest >> testCitiesKnowTheDDTM [

	model @@ BBCity do: [ :each |
		self assert: each ddtm identicalTo: (model @@ BBDDTM) first ]
]

{ #category : 'tests' }
BBLandscapeTest >> testCoverTable [
	"Row 217: 0,6 open land, 0,15 forest and 0,25 farmland in 1990, a vegetIndex of 0,780449762 and only vineyards"

	| cover |
	cover := (self plotAt: 10 at: 1) cover.
	self assert: ((cover history at: #ninety) at: #OpenLand) closeTo: 0.6.
	self assert: ((cover history at: #ninety) at: #Forest) closeTo: 0.15.
	self assert: ((cover history at: #eighteen) at: #City) closeTo: 0.04.
	self assert: cover vegetIndex closeTo: 0.780449762.
	self assert: cover initVegetIndex closeTo: 0.780449762.
	self assert: (cover agriComposition at: #wine) equals: 1.
	self assert: (cover agriComposition at: #vegetables) equals: 0
]

{ #category : 'tests' }
BBLandscapeTest >> testCurrentCoverIsThatOf1990 [

	| plot |
	plot := self plotAt: 10 at: 1.
	self assert: (plot cover currentCover at: #OpenLand) closeTo: 0.6.
	self assert: plot currentMainCover equals: #OpenLand
]

{ #category : 'tests' }
BBLandscapeTest >> testEvolutionSpeeds [
	"From 2012 to 2018, row 217 gains 0,04 of town and loses 0,04 of farmland, in six years; after 2018 the same speeds go on"

	| speeds |
	speeds := (self plotAt: 10 at: 1) cover evolutionSpeed.
	self assert: ((speeds at: #v4) at: #City) closeTo: 0.04 / 6.
	self assert: ((speeds at: #v4) at: #Agri) closeTo: -0.04 / 6.
	self assert: ((speeds at: #v1) at: #OpenLand) closeTo: 0.
	self assert: (speeds at: #v5) equals: (speeds at: #v4)
]

{ #category : 'tests' }
BBLandscapeTest >> testFarmers [

	self assert: (model @@ BBFarmer) size equals: 560.
	self assert: (model @@ BBWine) size equals: 320.
	self assert: (model @@ BBGrain) size equals: 182.
	self assert: (model @@ BBVegetable) size equals: 58
]

{ #category : 'tests' }
BBLandscapeTest >> testGridHas408Plots [

	self assert: model plots size equals: 408.
	self assert: (model cellAt: 17 at: 24) id equals: 408
]

{ #category : 'tests' }
BBLandscapeTest >> testIdsAreRowMajor [
	"fid 217 of the tables is in row 10, column 1"

	self assert: (self plotAt: 10 at: 1) id equals: 217
]

{ #category : 'tests' }
BBLandscapeTest >> testInitialBoars [
	"ODD 11.2: 30.9 boars in 1990"

	self assert: model popBoarSize closeTo: 30.9 precision: 0.05
]

{ #category : 'tests' }
BBLandscapeTest >> testInitialCarryingCapacity [
	"ODD 11.2: a total K of 4760 in 1990"

	self assert: model totalK closeTo: 4760 precision: 0.5
]

{ #category : 'tests' }
BBLandscapeTest >> testInitialSatisfaction [
	"ODD 11.2: a mean satisfaction of 0.756 in 1990"

	self
		assert: model meanNeighborhoodAssoSatisfaction
		closeTo: 0.756
		precision: 0.0005
]

{ #category : 'tests' }
BBLandscapeTest >> testNeighboursOfEvenColumn [
	"Odd columns are shifted half a cell down"

	| plot |
	plot := self plotAt: 5 at: 2.
	self
		assert: (plot neighbourPlotTowards: #N)
		equals: (self plotAt: 4 at: 2).
	self
		assert: (plot neighbourPlotTowards: #NE)
		equals: (self plotAt: 4 at: 3).
	self
		assert: (plot neighbourPlotTowards: #SE)
		equals: (self plotAt: 5 at: 3).
	self
		assert: (plot neighbourPlotTowards: #S)
		equals: (self plotAt: 6 at: 2).
	self
		assert: (plot neighbourPlotTowards: #SW)
		equals: (self plotAt: 5 at: 1).
	self
		assert: (plot neighbourPlotTowards: #NW)
		equals: (self plotAt: 4 at: 1)
]

{ #category : 'tests' }
BBLandscapeTest >> testNeighboursOfOddColumn [

	| plot |
	plot := self plotAt: 5 at: 3.
	self
		assert: (plot neighbourPlotTowards: #N)
		equals: (self plotAt: 4 at: 3).
	self
		assert: (plot neighbourPlotTowards: #NE)
		equals: (self plotAt: 5 at: 4).
	self
		assert: (plot neighbourPlotTowards: #SE)
		equals: (self plotAt: 6 at: 4).
	self
		assert: (plot neighbourPlotTowards: #S)
		equals: (self plotAt: 6 at: 3).
	self
		assert: (plot neighbourPlotTowards: #SW)
		equals: (self plotAt: 6 at: 2).
	self
		assert: (plot neighbourPlotTowards: #NW)
		equals: (self plotAt: 5 at: 2)
]

{ #category : 'tests' }
BBLandscapeTest >> testNoBoarsInOrNextToTowns [

	model plots do: [ :plot |
			(plot neighbourhoodAndSelf anySatisfy: [ :each |
				 #( #City #IndusZone ) includes: each currentMainCover ]) ifTrue: [
				self assert: plot popBoar boars equals: 0 ] ]
]

{ #category : 'tests' }
BBLandscapeTest >> testNoNeighbourOutsideTheGrid [
	"Column 1 is shifted down: its top plot touches the plot below it and two plots of column 2"

	| corner |
	corner := self plotAt: 1 at: 1.
	self assert: (corner neighbourPlotTowards: #N) isNil.
	self assert: (corner neighbourPlotTowards: #NW) isNil.
	self assert: (corner neighbourPlotTowards: #SW) isNil.
	self assert: corner neighbours size equals: 3
]

{ #category : 'tests' }
BBLandscapeTest >> testNodesAreSharedAtCorners [
	"Two roads on adjacent edges of a plot meet at the corner between the edges, so they share one node"

	| pairs |
	pairs := 0.
	model plots do: [ :plot |
			#( #( #N #NE ) #( #NE #SE ) #( #SE #S ) #( #S #SW ) #( #SW #NW )
			   #( #NW #N ) ) do: [ :edges |
					| roads |
					roads := edges collect: [ :each |
						         (plot arcs at: each) at: #Road ifAbsent: [ nil ] ].
					(roads includes: nil) ifFalse: [
							pairs := pairs + 1.
							self
								assert: ({
										 roads first from.
										 roads first to } asIdentitySet intersection: {
											 roads last from.
											 roads last to } asIdentitySet) size
								equals: 1 ] ] ].
	self assert: pairs > 0
]

{ #category : 'tests' }
BBLandscapeTest >> testOneManagerOfEachKind [

	self assert: (model @@ BBCity) size equals: 92.
	self assert: (model @@ BBAdministrativeEntity) size equals: 7.
	self assert: (model @@ BBLocalHuntingGroup) size equals: 5.
	self assert: (model @@ BBDDTM) size equals: 1.
	self assert: (model @@ BBHuntingFederation) size equals: 1.
	self
		assert: (model @@ BBHuntingFederation) first components size
		equals: 5
]

{ #category : 'tests' }
BBLandscapeTest >> testPlotTable [

	| plot |
	plot := self plotAt: 1 at: 1.
	self assert: plot cityName equals: 'CAUSSE-DE-LA-SELLE'.
	self assert: plot administrativeName equals: 'CCValleeHerault'.
	self assert: plot huntingUnitName equals: '18'.
	self assert: plot humanPopDensity equals: 'ruralLowToVeryLow'.
	self assert: plot livingStandard equals: 'medium'.
	self assert: plot natura
]

{ #category : 'tests' }
BBLandscapeTest >> testPlotsHaveNoBorderInAnyAspect [

	| aspects |
	aspects := (BBPlot methods select: [ :method |
		            method hasPragmaNamed: #aspect ]) collect: #selector.
	model plots do: [ :plot |
			aspects do: [ :aspect |
					| look |
					look := BBPlot lookClass new.
					plot perform: aspect with: look.
					self assert: look borderThickness equals: 0 ] ]
]

{ #category : 'tests' }
BBLandscapeTest >> testPlotsKnowTheirTerritories [

	| plot |
	plot := self plotAt: 1 at: 1.
	self assert: plot cityTerritory name equals: 'CAUSSE-DE-LA-SELLE'.
	self assert: (plot cityTerritory components includes: plot).
	self
		assert: plot administrativeTerritory name
		equals: 'CCValleeHerault'.
	self assert:
		(plot administrativeTerritory components includes:
			 plot cityTerritory).
	self
		assert: plot cityTerritory administrativeTerritory
		equals: plot administrativeTerritory.
	self assert: plot huntingUnit name equals: '18'.
	self assert: (plot huntingUnit components includes: plot)
]

{ #category : 'tests' }
BBLandscapeTest >> testTerritories [

	self assert: (model @@ BBCityTerritory) size equals: 92.
	self assert: (model @@ BBAdministrativeTerritory) size equals: 7.
	self assert: (model @@ BBHuntingUnit) size equals: 5
]

{ #category : 'tests' }
BBLandscapeTest >> testTerritoriesHaveManagers [

	| plot |
	plot := self plotAt: 1 at: 1.
	self
		assert: plot cityTerritory manager managedTerritory
		equals: plot cityTerritory.
	self
		assert: plot administrativeTerritory manager managedTerritory
		equals: plot administrativeTerritory.
	self
		assert: plot huntingUnit manager managedTerritory
		equals: plot huntingUnit
]
