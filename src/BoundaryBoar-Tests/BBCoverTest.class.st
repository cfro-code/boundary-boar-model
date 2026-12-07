"
I test `BBCover`: the habitat quality and potential of a plot, and the yearly change of its land cover, on single covers built by hand.

## Responsibility:

- Check K and r against the values of the ODD description of V4.
- Check the modifiers of people and acorns.
- Check the evolution of fractions and its correction when they exceed 1.

## Collaborators:

- `BBCover`, with a `BBPlot` that gives waste accessibility and feeding intensity.

## Public API and Key Messages

- `coverOf:` builds a cover from an array of type -> fraction associations.
"
Class {
	#name : 'BBCoverTest',
	#superclass : 'TestCase',
	#instVars : [
		'cover',
		'plot'
	],
	#category : 'BoundaryBoar-Tests',
	#package : 'BoundaryBoar-Tests'
}

{ #category : 'as yet unclassified' }
BBCoverTest >> coverOf: someFractions [
	"A cover of my plot with these fractions, the others at 0, no urban vegetation and an average acorn year"

	| fractions |
	fractions := (BBCover coverTypes collect: [ :each | each -> 0 ])
		             asDictionary.
	someFractions do: [ :each | fractions at: each key put: each value ].
	^ BBCover new
		  plot: plot;
		  currentCover: fractions;
		  vegetIndex: 0;
		  acornAvailability: 0.5;
		  yourself
]

{ #category : 'as yet unclassified' }
BBCoverTest >> setUp [

	super setUp.
	plot := BBPlot new.
	plot
		wasteAccessibility: 0;
		feedingIntensity: 0;
		grainFeedingIntensity: 0;
		fenceIntensity: 0
]

{ #category : 'as yet unclassified' }
BBCoverTest >> testAcornsRaiseCarryingCapacity [

	cover := self coverOf: { (#Forest -> 1) }.
	cover acornAvailability: 1.
	self assert: cover carryingCapacity closeTo: 20 * 1.5 * 1.25
]

{ #category : 'as yet unclassified' }
BBCoverTest >> testCarryingCapacityOfForest [

	cover := self coverOf: { (#Forest -> 1) }.
	self assert: cover carryingCapacity closeTo: 33.75
]

{ #category : 'as yet unclassified' }
BBCoverTest >> testCarryingCapacityOfTownComesFromVegetationAndPeople [
	"K of City is 0.2 times vegetIndex, raised by a quarter of waste and of feeding"

	cover := self coverOf: { (#City -> 1) }.
	cover vegetIndex: 0.5.
	plot
		wasteAccessibility: 0.4;
		feedingIntensity: 0.2.
	self
		assert: cover carryingCapacity
		closeTo: 20 * 0.2 * 0.5 * 1.1 * 1.05
]

{ #category : 'as yet unclassified' }
BBCoverTest >> testCurrentMainCover [

	cover := self coverOf: {
			         (#Forest -> 0.3).
			         (#Agri -> 0.6) }.
	self assert: cover currentMainCover equals: #Agri
]

{ #category : 'as yet unclassified' }
BBCoverTest >> testEvolutionAddsSpeed [

	cover := self coverOf: {
			         (#Forest -> 0.5).
			         (#Agri -> 0.5) }.
	cover evolutionSpeed: { (#v1
		 ->
			 ((BBCover coverTypes collect: [ :each | each -> 0 ]) asDictionary
				  at: #Forest put: 0.1;
				  at: #Agri put: -0.1;
				  yourself)) } asDictionary.
	cover applyEvolutionForKey: #v1.
	self assert: (cover currentCover at: #Forest) closeTo: 0.6.
	self assert: (cover currentCover at: #Agri) closeTo: 0.4
]

{ #category : 'as yet unclassified' }
BBCoverTest >> testEvolutionGivesExcessBackFromGrowingTypes [
	"Forest and City grow by 0.2 and 0.1 from a total of 1: the excess of 0.3 is taken back from them, in proportion to their growth"

	cover := self coverOf: {
			         (#Forest -> 0.5).
			         (#Agri -> 0.4).
			         (#City -> 0.1) }.
	cover evolutionSpeed: { (#v1
		 ->
			 ((BBCover coverTypes collect: [ :each | each -> 0 ]) asDictionary
				  at: #Forest put: 0.2;
				  at: #City put: 0.1;
				  yourself)) } asDictionary.
	cover applyEvolutionForKey: #v1.
	self assert: (cover currentCover at: #Forest) closeTo: 0.5.
	self assert: (cover currentCover at: #City) closeTo: 0.1.
	self assert: (cover currentCover at: #Agri) closeTo: 0.4
]

{ #category : 'as yet unclassified' }
BBCoverTest >> testGrowthPotentialOfForest [

	cover := self coverOf: { (#Forest -> 1) }.
	self assert: cover growthPotential closeTo: 0.5
]

{ #category : 'as yet unclassified' }
BBCoverTest >> testGrowthPotentialOfTownIgnoresVegetation [
	"r of City is 0.7, raised by half of waste and of feeding, whatever the vegetation"

	cover := self coverOf: { (#City -> 1) }.
	cover vegetIndex: 0.5.
	plot
		wasteAccessibility: 0.4;
		feedingIntensity: 0.2.
	self assert: cover growthPotential closeTo: 0.4 * 0.7 * 1.2 * 1.1
]

{ #category : 'as yet unclassified' }
BBCoverTest >> testHabitatSumsCoverTypes [

	cover := self coverOf: {
			         (#Forest -> 0.5).
			         (#Agri -> 0.25).
			         (#Sea -> 0.25) }.
	self
		assert: cover carryingCapacity
		closeTo: 20 * (0.5 * 1.5 + (0.25 * 0.4)) * 1.125
]

{ #category : 'as yet unclassified' }
BBCoverTest >> testNegativeFractionHasNoValue [

	cover := self coverOf: {
			         (#Forest -> 1).
			         (#OpenLand -> -0.01) }.
	self assert: cover carryingCapacity closeTo: 33.75
]

{ #category : 'as yet unclassified' }
BBCoverTest >> testOverridesReplaceVegetation [

	cover := self coverOf: { (#City -> 1) }.
	cover vegetIndex: 0.5.
	self
		assert: (cover carryingCapacityWithOverrides:
				 { (#vegetIndex -> 0.4) } asDictionary)
		closeTo: 20 * 0.2 * 0.4
]
