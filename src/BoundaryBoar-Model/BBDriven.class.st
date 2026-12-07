"
I am a driven hunt (battue) on a plot, organised by a local hunting group, or by the State services for one year.

## Responsibility:

- Kill a share of the boars of my plot each year.
- Scare a larger share away.
- Count in the bag of the hunting unit of my plot.

## Collaborators:

- `BBLocalHuntingGroup`: creates, moves and removes me.
- `BBDDTM`: creates me for one year on plots requested by cities.
- `BBHuntingUnit`: adds my kills to its bag.

## Public API and Key Messages

- `killBoars`.
- Class-side parameters `lethality` (0.1) and `dispersionPressure` (0.3).
"
Class {
	#name : 'BBDriven',
	#superclass : 'BBRegulation',
	#category : 'BoundaryBoar-Model',
	#package : 'BoundaryBoar-Model'
}

{ #category : 'parameters' }
BBDriven class >> dispersionPressure [
	"The share of the boars of its plot that a driven hunt scares away"

	<parameterFloatMin: 0 max: 1 default: 0.3>
	^ dispersionPressure
]

{ #category : 'parameters' }
BBDriven class >> lethality [
	"The share of the boars of its plot that a driven hunt kills"

	<parameterFloatMin: 0 max: 1 default: 0.1>
	^ lethality
]

{ #category : 'aspects' }
BBDriven >> aspectBag: look [
	"Larger the more boars I killed this year"

	<aspect>
	self aspectDefault: look.
	look sizeForValue: nbBoarsKilled from: 0 to: 3
]

{ #category : 'aspects' }
BBDriven >> aspectDefault: look [

	<aspect>
	look
		color: Color orange;
		shape: #triangle;
		size: 0.4
]
