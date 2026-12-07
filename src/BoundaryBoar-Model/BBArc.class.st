"
I am a linear feature on the edge between two plots: a road, a highway or a river. I run between two nodes at the corners of the edge, and the two plots of the edge share me.

## Responsibility:

- Let through a share of the boars that cross my edge: my permeability.
- Know the class of the nodes at my ends.
- Be found by the plots of my edge, under my type.

## Collaborators:

- `BBPlot`: creates me from the codes of the plot table and keeps me in its `arcs`, as do the plots across my edge.
- `BBNode`: my two ends.
- `BBPopBoar`: asks my permeability when boars cross my edge.

## Public API and Key Messages

- `permeability`: from 0 (nobody crosses) to 1.
- `arcType`: `#Road`, `#Highway` or `#River`, the key of the arcs of a plot.
- `nodeType`: the class of my nodes.
- Subclasses: `BBRoad`, `BBHighway`, `BBRiver`. They are created by the plots: `plot createArc: $R direction: #N`.

## Internal Representation

- `permeability`: a Float, set from the class-side parameter of my subclass by `initializePermeability`.
"
Class {
	#name : 'BBArc',
	#superclass : 'CMLink',
	#instVars : [
		'permeability'
	],
	#classInstVars : [
		'permeability'
	],
	#category : 'BoundaryBoar-Model',
	#package : 'BoundaryBoar-Model'
}

{ #category : 'accessing' }
BBArc class >> arcType [
	"My key in the arcs of a plot"

	^ self subclassResponsibility
]

{ #category : 'accessing' }
BBArc class >> classForLetter: aCharacter [
	"The arc class of a letter of the edge codes of the plot table"

	^ {
		  ($R -> BBRoad).
		  ($H -> BBHighway).
		  ($W -> BBRiver) } asDictionary at: aCharacter
]

{ #category : 'accessing' }
BBArc class >> nodeType [

	^ self subclassResponsibility
]

{ #category : 'accessing' }
BBArc class >> permeability: aNumber [

	permeability := aNumber
]

{ #category : 'accessing' }
BBArc class >> typeForLetter: aCharacter [

	^ (self classForLetter: aCharacter) arcType
]

{ #category : 'accessing' }
BBArc >> arcType [

	^ self class arcType
]

{ #category : 'aspects' }
BBArc >> aspectDefault: look [
	<aspect>
	super aspectDefault: look.
	look hasArrowhead: false
]

{ #category : 'initialization' }
BBArc >> initializePermeability [

	permeability := self class permeability
]

{ #category : 'accessing' }
BBArc >> nodeType [

	^ self class nodeType
]

{ #category : 'accessing' }
BBArc >> permeability [

	^ permeability
]

{ #category : 'accessing' }
BBArc >> permeability: aNumber [

	permeability := aNumber
]
