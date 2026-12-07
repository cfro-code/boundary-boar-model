"
I am a regulation of boars on a plot: a driven hunt, a stand or a trap. I kill a share of the boars of my plot and scare others away.

## Responsibility:

- Know who organised me: a local hunting group or the State services.
- Know my lethality, the share of the boars of my plot I kill, and my dispersion pressure, the share I scare away.
- Remember how many boars I killed this year.

## Collaborators:

- `BBPlot`: my location.
- `BBPopBoar`: loses the boars I kill and flees under my pressure.
- `BBLocalHuntingGroup` and `BBDDTM`: my organizers.

## Public API and Key Messages

- `killBoars`, `nbBoarsKilled`, `dispersionPressure`, `lethality`, `organizer`.
- `initializeLethality` and `initializeDispersionPressure` take the class-side parameters of my subclass.
- Subclasses: `BBDriven`, `BBStand`, `BBTrapping`.

## Internal Representation

- `nbBoarsKilled`: a Float, 0 until I kill.
"
Class {
	#name : 'BBRegulation',
	#superclass : 'CMAgent',
	#instVars : [
		'nbBoarsKilled',
		'dispersionPressure',
		'lethality',
		'organizer'
	],
	#classInstVars : [
		'lethality',
		'dispersionPressure'
	],
	#category : 'BoundaryBoar-Model',
	#package : 'BoundaryBoar-Model'
}

{ #category : 'accessing' }
BBRegulation class >> dispersionPressure: aNumber [

	dispersionPressure := aNumber
]

{ #category : 'accessing' }
BBRegulation class >> lethality: aNumber [

	lethality := aNumber
]

{ #category : 'aspects' }
BBRegulation >> aspectOrganizer: look [
	"My default look, in one colour for each kind of organizer: hunting groups and the State services"

	<aspect>
	self aspectDefault: look.
	look colorGroupedBy: organizer class
]

{ #category : 'accessing' }
BBRegulation >> dispersionPressure [

	^ dispersionPressure
]

{ #category : 'initialization' }
BBRegulation >> initialize [

	super initialize.
	nbBoarsKilled := 0
]

{ #category : 'initialization' }
BBRegulation >> initializeDispersionPressure [

	dispersionPressure := self class dispersionPressure
]

{ #category : 'initialization' }
BBRegulation >> initializeLethality [

	lethality := self class lethality
]

{ #category : 'control' }
BBRegulation >> killBoars [
	"Kill my lethality of the boars of my plot"

	nbBoarsKilled := self cell popBoarSize * lethality
]

{ #category : 'accessing' }
BBRegulation >> lethality [

	^ lethality
]

{ #category : 'accessing' }
BBRegulation >> nbBoarsKilled [

	^ nbBoarsKilled
]

{ #category : 'accessing' }
BBRegulation >> nbBoarsKilled: aNumber [

	nbBoarsKilled := aNumber
]

{ #category : 'accessing' }
BBRegulation >> organizer [

	^ organizer
]

{ #category : 'accessing' }
BBRegulation >> organizer: anAgent [

	organizer := anAgent
]
