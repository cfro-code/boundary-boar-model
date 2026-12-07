"
I am the State services (Direction départementale des territoires et de la mer). From 2019, cities ask me to intervene on the plots where residents perceive too many boars, and I intervene on the most saturated ones, as far as my capacity allows.

## Responsibility:

- Collect the plots requested by cities during the year.
- Intervene on the requested plots, the most saturated first, up to my capacity: a driven hunt where the plot can be hunted, otherwise a trap in dense towns and a stand elsewhere.
- Mark the plots where I intervened and count my interventions on them.

## Collaborators:

- `BBCity`: adds plots to my `cityRequest`.
- `BBNeighborhoodAsso`: its perceived saturation orders the requests.
- `BBDriven`, `BBStand`, `BBTrapping`, `BBDDTMRegulation`: my interventions and their marks, which last one year.

## Public API and Key Messages

- `cityRequest`, `organizeAdministrativeHunt`, `sendAdministrativeInterventionTo:for:`.
- Class-side parameter `interventionCapacity` (5).

## Internal Representation

- `cityRequest`: an OrderedCollection of plots, emptied at the start of each year.

### Implementation Points

I create my interventions through `cormasModel`, until entities can create entities without it.
"
Class {
	#name : 'BBDDTM',
	#superclass : 'CMAgent',
	#instVars : [
		'interventionCapacity',
		'cityRequest'
	],
	#classInstVars : [
		'interventionCapacity'
	],
	#category : 'BoundaryBoar-Model',
	#package : 'BoundaryBoar-Model'
}

{ #category : 'parameters' }
BBDDTM class >> interventionCapacity [
	"The number of interventions of the State services each year"

	<parameterIntegerMin: 0 max: 50 default: 5>
	^ interventionCapacity
]

{ #category : 'parameters' }
BBDDTM class >> interventionCapacity: anInteger [

	interventionCapacity := anInteger
]

{ #category : 'accessing' }
BBDDTM >> cityRequest [

	^ cityRequest
]

{ #category : 'accessing' }
BBDDTM >> cityRequest: aCollection [

	cityRequest := aCollection
]

{ #category : 'initialization' }
BBDDTM >> initialize [

	super initialize.
	cityRequest := OrderedCollection new.
	interventionCapacity := self class interventionCapacity
]

{ #category : 'accessing' }
BBDDTM >> interventionCapacity [

	^ interventionCapacity
]

{ #category : 'accessing' }
BBDDTM >> interventionCapacity: anInteger [

	interventionCapacity := anInteger
]

{ #category : 'control' }
BBDDTM >> organizeAdministrativeHunt [
	"Intervene on the requested plots, the most saturated first, until my capacity is used"

	| remainingCapacity |
	remainingCapacity := interventionCapacity.
	(cityRequest sorted: [ :p1 :p2 |
			 p1 neighborhoodAsso first perceivedSaturation
			 >= p2 neighborhoodAsso first perceivedSaturation ]) do: [ :plot |
			remainingCapacity = 0 ifTrue: [ ^ self ].
			self
				sendAdministrativeInterventionTo: plot
				for: plot cityTerritory manager.
			remainingCapacity := remainingCapacity - 1 ]
]

{ #category : 'control' }
BBDDTM >> sendAdministrativeInterventionTo: aPlot for: anOrganizer [
	"Place on aPlot the intervention it calls for, which I organise and which kills this year, and mark the plot"

	(cormasModel
		 newEntity: aPlot recommendedAdministrativeInterventionClass
		 locatedAt: aPlot)
		initializeLethality;
		initializeDispersionPressure;
		organizer: self.
	cormasModel newEntity: BBDDTMRegulation locatedAt: aPlot.
	(anOrganizer isKindOf: BBCity) ifTrue: [
		aPlot nbDDTMInterventionCity: aPlot nbDDTMInterventionCity + 1 ]
]
