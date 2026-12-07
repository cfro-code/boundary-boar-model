"
I am a stand (affût) set by the State services on a plot that cannot be hunted, for one year.

## Responsibility:

- Kill a share of the boars of my plot.
- Scare a small share away.
- Disappear at the start of the next year.

## Collaborators:

- `BBDDTM`: creates me.
- `BBPopBoar`: loses the boars I kill.

## Public API and Key Messages

- `killBoars`.
- Class-side parameters `lethality` (0.4) and `dispersionPressure` (0.1).
"
Class {
	#name : 'BBStand',
	#superclass : 'BBRegulation',
	#category : 'BoundaryBoar-Model',
	#package : 'BoundaryBoar-Model'
}

{ #category : 'parameters' }
BBStand class >> dispersionPressure [
	"The share of the boars of its plot that a stand scares away"

	<parameterFloatMin: 0 max: 1 default: 0.1>
	^ dispersionPressure
]

{ #category : 'parameters' }
BBStand class >> lethality [
	"The share of the boars of its plot that a stand kills"

	<parameterFloatMin: 0 max: 1 default: 0.4>
	^ lethality
]

{ #category : 'aspects' }
BBStand >> aspectDefault: look [

	<aspect>
	look
		color: Color blue;
		shape: #diamond;
		size: 0.3
]

{ #category : 'control' }
BBStand >> killBoars [
	"Kill my lethality of the boars of my plot, at most all of them"

	self cell popBoarSize <= 0 ifTrue: [ ^ self ].
	nbBoarsKilled := self cell popBoarSize * lethality min:
		                 self cell popBoarSize
]
