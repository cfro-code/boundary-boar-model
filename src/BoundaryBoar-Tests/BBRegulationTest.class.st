"
I test the people who act on boars: the regulations that kill and scare them, the State services that intervene on request, the hunting groups that plan driven hunts, and the cities that apply their policies.

## Responsibility:

- Check how many boars each kind of regulation kills.
- Check that the interventions of the State services are placed, marked and removed the next year, while the driven hunts of hunting groups stay.
- Check the policies of cities on waste and feeding, and the yearly number of driven hunts.

## Collaborators:

- `BBModel` with `initExampleForest`, `BBRegulation` and its subclasses, `BBDDTM`, `BBLocalHuntingGroup`, `BBCity`.

## Public API and Key Messages

- `centre` answers the plot of the example where the boars start.
"
Class {
	#name : 'BBRegulationTest',
	#superclass : 'TestCase',
	#instVars : [
		'model'
	],
	#category : 'BoundaryBoar-Tests',
	#package : 'BoundaryBoar-Tests'
}

{ #category : 'helpers' }
BBRegulationTest >> centre [

	^ model cellAt: 2 at: 2
]

{ #category : 'helpers' }
BBRegulationTest >> place: aRegulationClass [

	^ (model newEntity: aRegulationClass locatedAt: self centre)
		  initializeLethality;
		  initializeDispersionPressure;
		  yourself
]

{ #category : 'running' }
BBRegulationTest >> setUp [

	super setUp.
	model := BBModel new.
	model initExampleForest
]

{ #category : 'tests' }
BBRegulationTest >> testCityPoliciesLowerWasteAndFeeding [

	| city plot |
	city := (model @@ BBCity) first.
	plot := city managedTerritory components first.
	plot initWasteAccessibility: 0.8.
	plot initFeedingIntensity: 0.4.
	city wastePolicy: 0.5.
	city feedingPolicy: 0.25.
	city applyWastePolicy.
	city applyFeedingPolicy.
	self assert: plot wasteAccessibility closeTo: 0.4.
	self assert: plot feedingIntensity closeTo: 0.3
]

{ #category : 'tests' }
BBRegulationTest >> testEachRegulationKillsItsLethality [

	| driven stand trap |
	driven := self place: BBDriven.
	stand := self place: BBStand.
	trap := self place: BBTrapping.
	{
		driven.
		stand.
		trap } do: [ :each | each killBoars ].
	self assert: driven nbBoarsKilled closeTo: 2.
	self assert: stand nbBoarsKilled closeTo: 8.
	self assert: trap nbBoarsKilled closeTo: 14
]

{ #category : 'tests' }
BBRegulationTest >> testHuntingGroupHuntsWhereBoarsAre [

	| group |
	group := model @@ BBLocalHuntingGroup detect: [ :g |
		         g managedTerritory components includes: self centre ].
	group huntingCapacity: 1.
	group addDrivens: 1.
	self
		assert: (self centre drivens collect: #organizer) asArray
		equals: { group }
]

{ #category : 'tests' }
BBRegulationTest >> testHuntingGroupsHuntMoreEachYearUntil2018 [

	| group potential |
	group := (model @@ BBLocalHuntingGroup) first.
	potential := group managedTerritory potentialPlotsHunt size.
	group huntingCapacity: potential.
	self
		assert: (group targetNumberOfDrivensAt: 0)
		equals: (0.025 * potential) rounded.
	self
		assert: (group targetNumberOfDrivensAt: 28)
		equals: (0.9 * potential) rounded.
	group huntingCapacity: 2.
	self assert: (group targetNumberOfDrivensAt: 28) equals: 2
]

{ #category : 'tests' }
BBRegulationTest >> testMortalityRemovesTheKilledBoars [

	(self place: BBDriven) killBoars.
	self centre popBoar drivenMortality.
	self assert: self centre popBoarSize closeTo: 18
]

{ #category : 'tests' }
BBRegulationTest >> testNewDrivenHuntsKillNothingTheFirstYear [
	"As in V4, the hunts that hunting groups place in a year only kill from the next year: the bag of 1991 is 0"

	| montpellier |
	montpellier := BBModel new.
	montpellier initMtp90.
	montpellier simulationContext currentTimeStep: 1.
	montpellier stepEvolutionFrom90.
	self assert: montpellier nbDriven equals: 20.
	self assert: montpellier bagCount equals: 0.
	montpellier simulationContext currentTimeStep: 2.
	montpellier stepEvolutionFrom90.
	self assert: montpellier bagCount > 0
]

{ #category : 'tests' }
BBRegulationTest >> testRegulationsScareBoarsAway [

	self place: BBDriven.
	self place: BBStand.
	self assert: self centre popBoar dispersionHunting closeTo: 0.4.
	self
		assert: (self centre popBoar dispersingCandidates: #hunting)
		closeTo: 8
]

{ #category : 'tests' }
BBRegulationTest >> testStateInterventionLastsOneYear [

	| ddtm driven groupDriven |
	ddtm := (model @@ BBDDTM) first.
	ddtm sendAdministrativeInterventionTo: self centre for: ddtm.
	driven := self centre drivens first.
	self assert: driven organizer equals: ddtm.
	self
		assert: (self centre occupantsOfClass: BBDDTMRegulation) size
		equals: 1.
	groupDriven := self place: BBDriven.
	groupDriven organizer: (model @@ BBLocalHuntingGroup) first.
	model removeLastYearRegulations.
	self assert: self centre drivens asArray equals: { groupDriven }.
	self assert: (self centre occupantsOfClass: BBDDTMRegulation) isEmpty
]

{ #category : 'tests' }
BBRegulationTest >> testStateInterventionOnAHuntablePlotIsADrivenHunt [

	self
		assert: self centre recommendedAdministrativeInterventionClass
		equals: BBDriven
]
