"
I am a highway on the edge between two plots. No boar crosses me.

## Responsibility:

- Stop every boar that tries to cross my edge (my `permeability` is 0).
- Know that my ends are `BBHighwayNode`s.
- Be found by the plots of my edge under `#Highway`.

## Collaborators:

- `BBPopBoar`: its dispersing boars are stopped by me.
- `BBHighwayNode`: my ends.

## Public API and Key Messages

- Class-side parameter `permeability` (0).
"
Class {
	#name : 'BBHighway',
	#superclass : 'BBArc',
	#category : 'BoundaryBoar-Model',
	#package : 'BoundaryBoar-Model'
}

{ #category : 'accessing' }
BBHighway class >> arcType [

	^ #Highway
]

{ #category : 'accessing' }
BBHighway class >> nodeType [

	^ BBHighwayNode
]

{ #category : 'accessing' }
BBHighway class >> permeability [
	"The share of dispersing boars that cross a highway"

	<parameterFloatMin: 0 max: 1 default: 0>
	^ permeability
]

{ #category : 'aspects' }
BBHighway >> aspectDefault: look [

	<aspect>
	super aspectDefault: look.
	look
		color: Color black;
		thickness: 0.12
]
