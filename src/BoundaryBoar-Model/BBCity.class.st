"
I am a municipality. From 2019 I apply my policies on waste and on the feeding of boars, I can brush-cut the urban vegetation, and I pass the requests of my residents' associations to the State services.

## Responsibility:

- Know my policy levels on waste and feeding (0, 0.25, 0.5, 0.75 or 1), my brush-cutting campaigns, and whether hunting is allowed on my territory.
- Apply my policies to the plots of my territory, and ask the DDTM to intervene on the plots whose association perceives too many boars.
- When cities are autonomous, choose the policy that most lowers the projected number of urban boars, net of its cost.

## Collaborators:

- `BBCityTerritory`: the territory I manage, and its `BBPlot`s.
- `BBNeighborhoodAsso`: the associations on my plots.
- `BBDDTM`: receives my requests.
- `BBAdministrativeEntity`: may forbid hunting and coordinate my policies with those of the other cities of its territory.

## Public API and Key Messages

- `decidePolicy`, `applyWastePolicy`, `applyFeedingPolicy`, `applyBrushcuttingPolicy:`, `requestHuntDDTM`.
- `projectedUrbanPopulationFor:` with `#none`, `#waste`, `#feeding` or `#brushcutting`.
- Class-side parameters `costWeight` (0.05) and `brushcuttingIntensity` (0.1).

```
city := (model @@ BBCity) detect: [ :each | each managedTerritory name = 'MONTPELLIER' ].
city projectedUrbanPopulationFor: #waste.
```

## Internal Representation

- `ddtm`: the State services, set by the model.
- Class side: `policyCosts`, the cost of each policy level.
"
Class {
	#name : 'BBCity',
	#superclass : 'CMAgent',
	#instVars : [
		'managedTerritory',
		'wastePolicy',
		'feedingPolicy',
		'huntingAllowed',
		'nbBrushcuttingCampaigns',
		'ddtm'
	],
	#classInstVars : [
		'policyCosts',
		'costWeight',
		'brushcuttingIntensity'
	],
	#category : 'BoundaryBoar-Model',
	#package : 'BoundaryBoar-Model'
}

{ #category : 'parameters' }
BBCity class >> brushcuttingIntensity [
	"How much a brush-cutting campaign lowers the urban vegetation of a plot"

	<parameterFloatMin: 0 max: 1 default: 0.1>
	^ brushcuttingIntensity
]

{ #category : 'parameters' }
BBCity class >> brushcuttingIntensity: aNumber [

	brushcuttingIntensity := aNumber
]

{ #category : 'parameters' }
BBCity class >> costWeight [
	"The weight of the cost of a policy against the urban boars it removes"

	<parameterFloatMin: 0 max: 1 default: 0.05>
	^ costWeight
]

{ #category : 'parameters' }
BBCity class >> costWeight: aNumber [

	costWeight := aNumber
]

{ #category : 'class initialization' }
BBCity class >> initialize [

	self initializePolicyCosts
]

{ #category : 'class initialization' }
BBCity class >> initializePolicyCosts [

	policyCosts := Dictionary new.
	policyCosts at: 0.25 put: 1.
	policyCosts at: 0.5 put: 2.
	policyCosts at: 0.75 put: 4.
	policyCosts at: 1.0 put: 8
]

{ #category : 'class initialization' }
BBCity class >> policyCosts [

	^ policyCosts
]

{ #category : 'control' }
BBCity >> applyBrushcuttingPolicy: somePlots [
	"Lower the urban vegetation of somePlots by brushcuttingIntensity, down to 0 at most"

	somePlots do: [ :p |
			| veget |
			veget := p cover vegetIndex.
			veget > 0 ifTrue: [
					p cover vegetIndex:
						veget - (self class brushcuttingIntensity min: veget).
					p cover brushcuttingYear: self currentTimeStep.
					p cover nbOfBrushcutting: p cover nbOfBrushcutting + 1 ] ]
]

{ #category : 'control' }
BBCity >> applyFeedingPolicy [

	managedTerritory components do: [ :p |
		p feedingIntensity: p initFeedingIntensity * (1 - feedingPolicy) ]
]

{ #category : 'control' }
BBCity >> applyWastePolicy [

	managedTerritory components do: [ :p |
		p wasteAccessibility: p initWasteAccessibility * (1 - wastePolicy) ]
]

{ #category : 'accessing' }
BBCity >> associations [
	"The neighbourhood associations of my territory"

	^ managedTerritory components
		  collect: [ :p | p association ]
		  thenReject: [ :each | each isNil ]
]

{ #category : 'control' }
BBCity >> brushcuttingCost [
	"The mean over the priority plots of the cost of the level of vegetation already cut, interpolated between the levels of policyCosts: a first campaign is free"

	| priorityPlots totalCost |
	priorityPlots := self priorityPlotsForBrushcutting.
	priorityPlots isEmpty ifTrue: [ ^ 0 ].
	totalCost := 0.
	priorityPlots do: [ :p |
			| initialVeget |
			initialVeget := p cover initVegetIndex.
			initialVeget > 0 ifTrue: [
					| reduction cost |
					reduction := (initialVeget - p cover vegetIndex / initialVeget
						              max: 0) min: 1.
					reduction = 0
						ifTrue: [ cost := 0 ]
						ifFalse: [
								| lowerLevel upperLevel lowerCost upperCost |
								lowerLevel := (reduction * 4) floor / 4.0.
								upperLevel := (lowerLevel + 0.25 min: 1) asFloat.
								lowerCost := lowerLevel = 0
									             ifTrue: [ 0 ]
									             ifFalse: [
									             self class policyCosts at: lowerLevel ].
								upperCost := self class policyCosts at: upperLevel.
								cost := lowerCost
								        +
								        (reduction - lowerLevel / 0.25
								         * (upperCost - lowerCost)) ].
					totalCost := totalCost + cost ] ].
	^ totalCost / priorityPlots size
]

{ #category : 'accessing' }
BBCity >> ddtm [

	^ ddtm
]

{ #category : 'accessing' }
BBCity >> ddtm: aDDTM [

	ddtm := aDDTM
]

{ #category : 'control' }
BBCity >> decidePolicy [
	"If residents of an association are dissatisfied because they perceive too many boars, take the one policy that most lowers the projected urban boars of next year, net of its cost, if it lowers them at all"

	| scenarios baseline bestScenario bestScore |
	(self associations anySatisfy: [ :a |
			 a satisfaction < BBNeighborhoodAsso dissatisfactionThreshold and: [
				 a perceivedSaturation > a preferredSaturation ] ]) ifFalse: [
		^ self ].
	scenarios := OrderedCollection new.
	wastePolicy < 1 ifTrue: [ scenarios add: #waste ].
	feedingPolicy < 1 ifTrue: [ scenarios add: #feeding ].
	self priorityPlotsForBrushcutting isEmpty ifFalse: [
		scenarios add: #brushcutting ].
	scenarios isEmpty ifTrue: [ ^ self ].
	baseline := self projectedUrbanPopulationFor: #none.
	bestScenario := #none.
	bestScore := 0.
	scenarios do: [ :scenario |
			| score |
			score := self policyScoreFor: scenario baseline: baseline.
			score > bestScore ifTrue: [
					bestScore := score.
					bestScenario := scenario ] ].
	bestScenario = #waste ifTrue: [ self implementWastePolicy ].
	bestScenario = #feeding ifTrue: [ self implementFeedingPolicy ].
	bestScenario = #brushcutting ifTrue: [
		self implementBrushcuttingPolicy ]
]

{ #category : 'accessing' }
BBCity >> feedingPolicy [

	^ feedingPolicy
]

{ #category : 'accessing' }
BBCity >> feedingPolicy: aNumber [

	feedingPolicy := aNumber
]

{ #category : 'accessing' }
BBCity >> huntingAllowed [

	^ huntingAllowed
]

{ #category : 'accessing' }
BBCity >> huntingAllowed: aBoolean [

	huntingAllowed := aBoolean
]

{ #category : 'control' }
BBCity >> implementBrushcuttingPolicy [

	nbBrushcuttingCampaigns := nbBrushcuttingCampaigns + 1.
	self applyBrushcuttingPolicy: self priorityPlotsForBrushcutting
]

{ #category : 'control' }
BBCity >> implementFeedingPolicy [

	feedingPolicy := feedingPolicy + 0.25
]

{ #category : 'control' }
BBCity >> implementWastePolicy [

	wastePolicy := wastePolicy + 0.25
]

{ #category : 'initialization' }
BBCity >> initialize [

	super initialize.
	wastePolicy := 0.
	feedingPolicy := 0.
	huntingAllowed := true.
	nbBrushcuttingCampaigns := 0
]

{ #category : 'accessing' }
BBCity >> managedTerritory [

	^ managedTerritory
]

{ #category : 'accessing' }
BBCity >> managedTerritory: aCityTerritory [

	managedTerritory := aCityTerritory
]

{ #category : 'accessing' }
BBCity >> nbBrushcuttingCampaigns [

	^ nbBrushcuttingCampaigns
]

{ #category : 'accessing' }
BBCity >> nbBrushcuttingCampaigns: anInteger [

	nbBrushcuttingCampaigns := anInteger
]

{ #category : 'control' }
BBCity >> nextPolicyCostFor: aScenario [

	| currentLevel |
	aScenario = #brushcutting ifTrue: [ ^ self brushcuttingCost ].
	currentLevel := aScenario = #waste
		                ifTrue: [ wastePolicy ]
		                ifFalse: [ feedingPolicy ].
	^ self class policyCosts at: (currentLevel + 0.25 min: 1) asFloat
]

{ #category : 'control' }
BBCity >> overridesFor: aPlot scenario: aScenario [
	"The values that aScenario would change on aPlot"

	| overrides |
	overrides := Dictionary new.
	aScenario = #waste ifTrue: [
			overrides
				at: #wasteAccessibility
				put:
				aPlot initWasteAccessibility * (1 - (wastePolicy + 0.25 min: 1)) ].
	aScenario = #feeding ifTrue: [
			overrides
				at: #feedingIntensity
				put:
				aPlot initFeedingIntensity * (1 - (feedingPolicy + 0.25 min: 1)) ].
	aScenario = #brushcutting ifTrue: [
			(self priorityPlotsForBrushcutting includes: aPlot) ifTrue: [
					| veget |
					veget := aPlot cover vegetIndex.
					veget > 0 ifTrue: [
							overrides
								at: #vegetIndex
								put: veget - (self class brushcuttingIntensity min: veget) ] ] ].
	^ overrides
]

{ #category : 'control' }
BBCity >> policyScoreFor: aScenario baseline: baseline [
	"The urban boars a scenario removes, minus its weighted cost"

	^ baseline - (self projectedUrbanPopulationFor: aScenario)
	  - (self class costWeight * (self nextPolicyCostFor: aScenario))
]

{ #category : 'control' }
BBCity >> priorityPlotsForBrushcutting [
	"The fifth of my built plots with urban vegetation that have the most, at least one"

	| candidatePlots sortedPlots |
	candidatePlots := managedTerritory components select: [ :plot |
		                  plot urbanRate > 0.3 and: [
			                  plot cover vegetIndex > 0 ] ].
	candidatePlots isEmpty ifTrue: [ ^ #(  ) ].
	sortedPlots := candidatePlots asSortedCollection: [ :a :b |
		               a cover vegetIndex >= b cover vegetIndex ].
	^ sortedPlots first: ((sortedPlots size * 0.2) ceiling max: 1)
]

{ #category : 'control' }
BBCity >> projectedPopulationFor: aPlot scenario: aScenario [
	"The boars of aPlot next year by growth alone, with the r and K that aScenario would give"

	| overrides r K N |
	overrides := self overridesFor: aPlot scenario: aScenario.
	r := aPlot cover growthPotentialWithOverrides: overrides.
	K := aPlot cover carryingCapacityWithOverrides: overrides.
	N := aPlot popBoar boars.
	K <= 0 ifTrue: [ ^ N ].
	^ N + (r * N * (1 - (N / K raisedTo: BBPopBoar thetaDensityDep)))
]

{ #category : 'control' }
BBCity >> projectedUrbanBoarsFor: aPlot scenario: aScenario [

	| overrides population habitatQuality urbanK |
	(aPlot cover currentCover at: #City ifAbsent: [ 0 ]) <= 0 ifTrue: [
		^ 0 ].
	overrides := self overridesFor: aPlot scenario: aScenario.
	population := self projectedPopulationFor: aPlot scenario: aScenario.
	habitatQuality := aPlot cover habitatQualityWithOverrides: overrides.
	habitatQuality <= 0 ifTrue: [ ^ 0 ].
	urbanK := aPlot cover
		          valueFor: #K
		          base:
		          (aPlot cover relativeKFor: #City overrides: overrides)
		          cover: #City
		          overrides: overrides.
	^ population * urbanK / habitatQuality * aPlot popBoar urbanUseFactor
]

{ #category : 'control' }
BBCity >> projectedUrbanPopulationFor: aScenario [
	"The urban boars of my territory next year, by growth alone, if I took aScenario: #none, #waste, #feeding or #brushcutting"

	^ managedTerritory components inject: 0 into: [ :total :p |
		  total + (self projectedUrbanBoarsFor: p scenario: aScenario) ]
]

{ #category : 'control' }
BBCity >> requestHuntDDTM [
	"Ask the State services to intervene on the plots whose association perceives too many boars"

	self associations do: [ :a |
			a perceivedSaturation > a interventionSatThreshold ifTrue: [
				ddtm cityRequest add: a cell ] ]
]

{ #category : 'accessing' }
BBCity >> wastePolicy [

	^ wastePolicy
]

{ #category : 'accessing' }
BBCity >> wastePolicy: aNumber [

	wastePolicy := aNumber
]
