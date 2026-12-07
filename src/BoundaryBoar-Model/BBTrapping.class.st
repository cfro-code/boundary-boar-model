"
I am a trap set by the State services on a densely built plot, for one year.

## Responsibility:

- Kill a large share of the boars of my plot.
- Scare very few away.
- Disappear at the start of the next year.

## Collaborators:

- `BBDDTM`: creates me.
- `BBPopBoar`: loses the boars I kill.

## Public API and Key Messages

- `killBoars`.
- Class-side parameters `lethality` (0.7) and `dispersionPressure` (0.05).
"
Class {
	#name : 'BBTrapping',
	#superclass : 'BBRegulation',
	#category : 'BoundaryBoar-Model',
	#package : 'BoundaryBoar-Model'
}

{ #category : 'parameters' }
BBTrapping class >> dispersionPressure [
	"The share of the boars of its plot that a trap scares away"

	<parameterFloatMin: 0 max: 1 default: 0.05>
	^ dispersionPressure
]

{ #category : 'parameters' }
BBTrapping class >> lethality [
	"The share of the boars of its plot that a trap kills"

	<parameterFloatMin: 0 max: 1 default: 0.7>
	^ lethality
]

{ #category : 'aspects' }
BBTrapping >> aspectDefault: look [

	<aspect>
	look
		color: Color black;
		shape: #square;
		size: 0.3
]
