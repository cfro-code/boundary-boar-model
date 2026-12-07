"
I am a river on the edge between two plots. Boars cross me freely, and I make the plots along me more attractive to dispersing boars.

## Responsibility:

- Let every boar through (my `permeability` is 1).
- Raise the attractivity of the plots of my edge by my `attractivityRate`.
- Be found by the plots of my edge under `#River`.

## Collaborators:

- `BBPlot`: multiplies its attractivity by 1 + my `attractivityRate`.
- `BBRiverNode`: my ends.

## Public API and Key Messages

- `attractivityRate`.
- Class-side parameters `permeability` (1) and `attractivityRate` (1).

## Internal Representation

- `attractivityRate`: a Float set from my class-side parameter.
"
Class {
	#name : 'BBRiver',
	#superclass : 'BBArc',
	#instVars : [
		'attractivityRate'
	],
	#classInstVars : [
		'attractivityRate'
	],
	#category : 'BoundaryBoar-Model',
	#package : 'BoundaryBoar-Model'
}

{ #category : 'accessing' }
BBRiver class >> arcType [

	^ #River
]

{ #category : 'accessing' }
BBRiver class >> attractivityRate [
	"How much a river on one of its edges raises the attractivity of a plot"

	<parameterFloatMin: 0 max: 5 default: 1>
	^ attractivityRate
]

{ #category : 'accessing' }
BBRiver class >> attractivityRate: aNumber [

	attractivityRate := aNumber
]

{ #category : 'accessing' }
BBRiver class >> nodeType [

	^ BBRiverNode
]

{ #category : 'accessing' }
BBRiver class >> permeability [
	"The share of dispersing boars that cross a river"

	<parameterFloatMin: 0 max: 1 default: 1>
	^ permeability
]

{ #category : 'aspects' }
BBRiver >> aspectDefault: look [

	<aspect>
	super aspectDefault: look.
	look
		color: (Color fromHexString: '1F77FF');
		thickness: 0.09
]

{ #category : 'as yet unclassified' }
BBRiver >> attractivityRate [

	^ attractivityRate
]

{ #category : 'as yet unclassified' }
BBRiver >> initializePermeability [

	super initializePermeability.
	attractivityRate := self class attractivityRate
]
