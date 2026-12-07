"
I am the association of the residents of an urban plot. I perceive how full of boars the urban part of my plot is, compare it with what my residents prefer, and ask for interventions when there are far too many boars.

## Responsibility:

- Know the shares of three profiles among my residents: `#coexistence`, `#ambivalent` and `#worried`.
- Compute the satisfaction of my residents each year, and keep the last three.
- Tell my city whether the State services should intervene on my plot.

## Collaborators:

- `BBPlot`: my location; its `BBPopBoar` gives the urban boars I perceive.
- `BBCity`: reads my satisfaction to decide its policies, and my perceived saturation to request interventions.
- `BBDDTM`: sorts the requested plots by my perceived saturation.

## Public API and Key Messages

- `perceivedSaturation`, `preferredSaturation`, `satisfaction`, `setSatisfaction`, `updateSatisfactionHistory`.
- `feedingCoexistenceScore`: how much my residents feed boars.
- Class-side parameter `dissatisfactionThreshold` (0.6); `interventionSatThreshold` (0.9), the perceived saturation above which my city asks for an intervention.

```
asso := (model @@ BBNeighborhoodAsso) first.
asso profil. """"a Dictionary(#ambivalent->0.2 #coexistence->0.5 #worried->0.3 )""""
asso satisfaction.
```

## Internal Representation

- `profil`: a Dictionary from profile to share.
- `satisfactionHistory`: an OrderedCollection of at most three satisfactions.
- Class side: `preferedDensityByProfil`, the saturation preferred by each profile.
"
Class {
	#name : 'BBNeighborhoodAsso',
	#superclass : 'CMAgent',
	#instVars : [
		'satisfaction',
		'profil',
		'satisfactionHistory',
		'interventionSatThreshold'
	],
	#classInstVars : [
		'preferedDensityByProfil',
		'dissatisfactionThreshold',
		'interventionSatThreshold'
	],
	#category : 'BoundaryBoar-Model',
	#package : 'BoundaryBoar-Model'
}

{ #category : 'parameters' }
BBNeighborhoodAsso class >> dissatisfactionThreshold [
	"The satisfaction under which residents push their city to act"

	<parameterFloatMin: 0 max: 1 default: 0.6>
	^ dissatisfactionThreshold
]

{ #category : 'parameters' }
BBNeighborhoodAsso class >> dissatisfactionThreshold: aNumber [

	dissatisfactionThreshold := aNumber
]

{ #category : 'class initialization' }
BBNeighborhoodAsso class >> initialize [

	self initializePreferedDensityByProfil
]

{ #category : 'class initialization' }
BBNeighborhoodAsso class >> initializePreferedDensityByProfil [

	preferedDensityByProfil := Dictionary new.
	preferedDensityByProfil at: #coexistence put: 0.5.
	preferedDensityByProfil at: #ambivalent put: 0.2.
	preferedDensityByProfil at: #worried put: 0
]

{ #category : 'parameters' }
BBNeighborhoodAsso class >> interventionSatThreshold [
	"The perceived saturation above which residents ask the State services to intervene"

	<parameterFloatMin: 0 max: 2 default: 0.9>
	^ interventionSatThreshold
]

{ #category : 'parameters' }
BBNeighborhoodAsso class >> interventionSatThreshold: aNumber [

	interventionSatThreshold := aNumber
]

{ #category : 'class initialization' }
BBNeighborhoodAsso class >> preferedDensityByProfil [

	^ preferedDensityByProfil
]

{ #category : 'aspects' }
BBNeighborhoodAsso >> aspectDefault: look [
	"A circle, from red when my residents are not satisfied at all to green when they are fully satisfied"

	<aspect>
	look
		colorBetween: Color red
		and: Color green
		forValue: satisfaction
		from: 0
		to: 1;
		shape: #circle;
		size: 0.3
]

{ #category : 'accessing' }
BBNeighborhoodAsso >> feedingCoexistenceScore [
	"How much my residents feed boars: only those of the coexistence profile do"

	^ 1 * (profil at: #coexistence) + (0 * (profil at: #ambivalent))
	  + (0 * (profil at: #worried))
]

{ #category : 'initialization' }
BBNeighborhoodAsso >> initialize [

	super initialize.
	profil := Dictionary new.
	satisfactionHistory := OrderedCollection new.
	interventionSatThreshold := self class interventionSatThreshold
]

{ #category : 'accessing' }
BBNeighborhoodAsso >> interventionSatThreshold [

	^ interventionSatThreshold
]

{ #category : 'accessing' }
BBNeighborhoodAsso >> interventionSatThreshold: aNumber [

	interventionSatThreshold := aNumber
]

{ #category : 'accessing' }
BBNeighborhoodAsso >> perceivedSaturation [
	"How full of boars my residents perceive the urban part of my plot"

	| urbanBoars maxUrbanBoars |
	urbanBoars := self cell popBoar urbanBoars.
	maxUrbanBoars := self cell popBoar maxUrbanBoars.
	maxUrbanBoars <= 0 ifTrue: [
			urbanBoars <= 0 ifTrue: [ ^ 0 ].
			self error: 'Urban boars on a plot whose towns can hold no boar' ].
	^ urbanBoars / maxUrbanBoars
]

{ #category : 'accessing' }
BBNeighborhoodAsso >> preferredSaturation [
	"The saturation my residents prefer, from the preferences of each profile"

	^ (self class preferedDensityByProfil at: #coexistence)
	  * (profil at: #coexistence)
	  + ((self class preferedDensityByProfil at: #ambivalent)
		   * (profil at: #ambivalent))
	  + ((self class preferedDensityByProfil at: #worried)
		   * (profil at: #worried))
]

{ #category : 'accessing' }
BBNeighborhoodAsso >> profil [

	^ profil
]

{ #category : 'accessing' }
BBNeighborhoodAsso >> satisfaction [

	^ satisfaction
]

{ #category : 'accessing' }
BBNeighborhoodAsso >> satisfaction: aNumber [

	satisfaction := aNumber
]

{ #category : 'accessing' }
BBNeighborhoodAsso >> satisfactionHistory [

	^ satisfactionHistory
]

{ #category : 'control' }
BBNeighborhoodAsso >> setSatisfaction [
	"The closer the perceived saturation to the preferred one, the more satisfied my residents"

	satisfaction := (1
	                 -
	                 (self perceivedSaturation - self preferredSaturation)
		                 abs max: 0) min: 1
]

{ #category : 'control' }
BBNeighborhoodAsso >> updateSatisfactionHistory [

	satisfactionHistory add: satisfaction.
	satisfactionHistory size > 3 ifTrue: [
		satisfactionHistory removeFirst ]
]
