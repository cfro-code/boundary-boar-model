"
I hold a model of Montpellier in 1990, created once for the tests that only read it.

## Responsibility:

- Create the model with `initMtp90` when tests start.
- Give it to the tests that read the initial landscape.
- Never step it.

## Collaborators:

- `BBModel`.
- `BBLandscapeTest`: uses me.

## Public API and Key Messages

- `model`.
"
Class {
	#name : 'BBMontpellierResource',
	#superclass : 'TestResource',
	#instVars : [
		'model'
	],
	#category : 'BoundaryBoar-Tests',
	#package : 'BoundaryBoar-Tests'
}

{ #category : 'as yet unclassified' }
BBMontpellierResource >> model [

	^ model
]

{ #category : 'as yet unclassified' }
BBMontpellierResource >> setUp [

	super setUp.
	model := BBModel new.
	model initMtp90
]
