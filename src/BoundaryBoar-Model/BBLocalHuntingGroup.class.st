"
I am the hunting group of a hunting unit. Every year I organise driven hunts on the plots of my unit where boars are the most numerous.

## Responsibility:

- Remove my driven hunts from the plots that can no longer be hunted.
- Move my least efficient hunts to the huntable plots with the most boars.
- Bring my number of hunts to a target that grows from 1990 to 2018 and stays at a share of my hunting capacity afterwards.

## Collaborators:

- `BBHuntingUnit`: the territory I manage, and its huntable plots.
- `BBDriven`: my hunts; I create them on plots, move them and remove them.
- `BBPlot`: the boars of each plot decide where I hunt.

## Public API and Key Messages

- `updateDrivenHuntsAt:` with the time step.
- `targetNumberOfDrivensAt:`.
- Class-side parameters `minDrivens` (0.025) and `maxDrivens` (0.9), the share of huntable plots hunted in 1990 and from 2018, and `displacedDrivens` (0.1), the share of hunts moved each year.

## Internal Representation

- `huntingCapacity`: the number of huntable plots of my unit, set by the model each year.

### Implementation Points

I create my hunts through `cormasModel`, until entities can create entities without it.
"
Class {
	#name : 'BBLocalHuntingGroup',
	#superclass : 'CMAgent',
	#instVars : [
		'huntingCapacity',
		'managedTerritory'
	],
	#classInstVars : [
		'minDrivens',
		'maxDrivens',
		'displacedDrivens'
	],
	#category : 'BoundaryBoar-Model',
	#package : 'BoundaryBoar-Model'
}

{ #category : 'parameters' }
BBLocalHuntingGroup class >> displacedDrivens [
	"The share of its hunts that a group moves each year"

	<parameterFloatMin: 0 max: 1 default: 0.1>
	^ displacedDrivens
]

{ #category : 'parameters' }
BBLocalHuntingGroup class >> displacedDrivens: aNumber [

	displacedDrivens := aNumber
]

{ #category : 'parameters' }
BBLocalHuntingGroup class >> maxDrivens [
	"The share of the huntable plots of a unit hunted from 2018"

	<parameterFloatMin: 0 max: 1 default: 0.9>
	^ maxDrivens
]

{ #category : 'parameters' }
BBLocalHuntingGroup class >> maxDrivens: aNumber [

	maxDrivens := aNumber
]

{ #category : 'parameters' }
BBLocalHuntingGroup class >> minDrivens [
	"The share of the huntable plots of a unit hunted in 1990"

	<parameterFloatMin: 0 max: 1 default: 0.025>
	^ minDrivens
]

{ #category : 'parameters' }
BBLocalHuntingGroup class >> minDrivens: aNumber [

	minDrivens := aNumber
]

{ #category : 'control' }
BBLocalHuntingGroup >> addDrivens: numberToAdd [
	"New hunts on the best huntable plots without my hunts. They kill nothing this year"

	numberToAdd <= 0 ifTrue: [ ^ self ].
	(self bestAvailableHuntingPlots: numberToAdd) do: [ :plot |
			(cormasModel newEntity: BBDriven locatedAt: plot)
				initializeDispersionPressure;
				initializeLethality;
				organizer: self ]
]

{ #category : 'control' }
BBLocalHuntingGroup >> adjustDrivenHuntsTo: target [
	"Remove my least efficient hunts, or add hunts on the best plots, to have target hunts"

	| drivens |
	drivens := self drivensOrganizedBySelf.
	drivens size > target ifTrue: [
		self removeLeastEfficientDrivens: drivens size - target ].
	drivens size < target ifTrue: [
		self addDrivens: target - drivens size ]
]

{ #category : 'control' }
BBLocalHuntingGroup >> bestAvailableHuntingPlots: numberRequired [
	"The huntable plots of my unit without my hunts, with the most boars first; among equals, in the order of my unit"

	| candidates |
	numberRequired <= 0 ifTrue: [ ^ #(  ) ].
	candidates := managedTerritory potentialPlotsHunt select: [ :p |
		              (self drivensOrganizedBySelfOn: p) isEmpty ].
	candidates := candidates sorted: [ :p1 :p2 |
		              p1 popBoarSize >= p2 popBoarSize ].
	^ candidates first: (numberRequired min: candidates size)
]

{ #category : 'control' }
BBLocalHuntingGroup >> drivensOrganizedBySelf [

	^ managedTerritory components flatCollect: [ :plot |
		  self drivensOrganizedBySelfOn: plot ]
]

{ #category : 'control' }
BBLocalHuntingGroup >> drivensOrganizedBySelfOn: aPlot [

	^ aPlot drivens select: [ :d | d organizer == self ]
]

{ #category : 'control' }
BBLocalHuntingGroup >> huntedPlots [

	^ managedTerritory components select: [ :p |
		  p isHuntable and: [ (self drivensOrganizedBySelfOn: p) notEmpty ] ]
]

{ #category : 'accessing' }
BBLocalHuntingGroup >> huntingCapacity [

	^ huntingCapacity
]

{ #category : 'accessing' }
BBLocalHuntingGroup >> huntingCapacity: anInteger [

	huntingCapacity := anInteger
]

{ #category : 'control' }
BBLocalHuntingGroup >> leastEfficientDrivens: numberToReplace among: plots [
	"My hunts on plots that killed the fewest boars; among equals, in the order of plots"

	| drivens |
	drivens := plots collect: [ :plot |
		           (self drivensOrganizedBySelfOn: plot) first ].
	drivens := drivens sorted: [ :d1 :d2 |
		           d1 nbBoarsKilled <= d2 nbBoarsKilled ].
	^ drivens first: (numberToReplace min: drivens size)
]

{ #category : 'accessing' }
BBLocalHuntingGroup >> managedTerritory [

	^ managedTerritory
]

{ #category : 'accessing' }
BBLocalHuntingGroup >> managedTerritory: aHuntingUnit [

	managedTerritory := aHuntingUnit
]

{ #category : 'control' }
BBLocalHuntingGroup >> relocateLeastEfficientDrivens: numberToReplace [
	"Move the hunts that killed the fewest boars last year to the huntable plots without my hunts that have the most boars"

	| worstDrivens candidatePlots |
	worstDrivens := self
		                leastEfficientDrivens: numberToReplace
		                among: self huntedPlots.
	candidatePlots := self bestAvailableHuntingPlots: worstDrivens size.
	1 to: (worstDrivens size min: candidatePlots size) do: [ :i |
	(worstDrivens at: i) moveTo: (candidatePlots at: i) ]
]

{ #category : 'control' }
BBLocalHuntingGroup >> removeDrivensOnUnhuntablePlots [

	self toRemoveDrivens do: [ :plot |
		(self drivensOrganizedBySelfOn: plot) do: [ :d | d die ] ]
]

{ #category : 'control' }
BBLocalHuntingGroup >> removeLeastEfficientDrivens: excess [

	((self drivensOrganizedBySelf sorted: [ :d1 :d2 |
		  d1 nbBoarsKilled <= d2 nbBoarsKilled ]) first: excess) do: [ :d |
		d die ]
]

{ #category : 'control' }
BBLocalHuntingGroup >> replaceLeastEfficientDrivens [
	"Move displacedDrivens of my hunts, rounded up, to better plots"

	| huntedPlots numberToReplace |
	huntedPlots := self huntedPlots.
	huntedPlots isEmpty ifTrue: [ ^ self ].
	numberToReplace := (huntedPlots size * self class displacedDrivens)
		                   ceiling.
	numberToReplace <= 0 ifTrue: [ ^ self ].
	self relocateLeastEfficientDrivens: numberToReplace
]

{ #category : 'control' }
BBLocalHuntingGroup >> targetNumberOfDrivensAt: t [
	"From minDrivens of the huntable plots in 1990 to maxDrivens in 2018, then maxDrivens of my hunting capacity"

	| target potentialPlots |
	potentialPlots := managedTerritory potentialPlotsHunt size.
	target := t <= 28
		          ifTrue: [
				          (self class minDrivens
				           +
				           (t
				            * (self class maxDrivens - self class minDrivens / 28))
				           * potentialPlots) rounded ]
		          ifFalse: [
		          (self class maxDrivens * huntingCapacity) rounded ].
	^ target min: (huntingCapacity min: potentialPlots)
]

{ #category : 'control' }
BBLocalHuntingGroup >> toRemoveDrivens [
	"The plots of my unit where I hunt but can no longer"

	^ managedTerritory components select: [ :p |
		  (self drivensOrganizedBySelfOn: p) notEmpty and: [
			  p isHuntable not ] ]
]

{ #category : 'control' }
BBLocalHuntingGroup >> updateDrivenHuntsAt: t [
	"Remove my hunts from the plots that can no longer be hunted, move the least efficient ones, then reach the number of hunts of year t"

	self removeDrivensOnUnhuntablePlots.
	self replaceLeastEfficientDrivens.
	self adjustDrivenHuntsTo: (self targetNumberOfDrivensAt: t)
]
