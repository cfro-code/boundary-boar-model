"
I am a road on the edge between two plots. I stop half of the boars that try to cross me, kill some of those that cross, and kill some of the boars that live beside me on both sides.

## Responsibility:

- Let through a share of the dispersing boars (`permeability`).
- Count the boars killed by cars in the year, while crossing or living beside me (`collision`).
- Know the mortality of crossing boars and of boars living beside me.

## Collaborators:

- `BBPopBoar`: asks me while its boars cross (`mortalityDispersion`) and each year for those living beside me (`mortalityNeighbors`), and adds the dead to my `collision`.
- `BBModel`: resets my `collision` at the start of each year and sums it in its probe `roadCollision`.
- `BBRoadNode`: my ends.

## Public API and Key Messages

- `collision`, `mortalityDispersion`, `mortalityNeighbors`.
- Class-side parameters `permeability` (0.5), `mortalityDispersion` (0.05) and `mortalityNeighbors` (0.005).

## Internal Representation

- `collision`: a Float, the boars killed in the year.
- `mortalityDispersion`, `mortalityNeighbors`: Floats set from my class-side parameters.
"
Class {
	#name : 'BBRoad',
	#superclass : 'BBArc',
	#instVars : [
		'collision',
		'mortalityDispersion',
		'mortalityNeighbors'
	],
	#classInstVars : [
		'mortalityDispersion',
		'mortalityNeighbors'
	],
	#category : 'BoundaryBoar-Model',
	#package : 'BoundaryBoar-Model'
}

{ #category : 'accessing' }
BBRoad class >> arcType [

	^ #Road
]

{ #category : 'parameters' }
BBRoad class >> mortalityDispersion [
	"The share of the boars crossing a road that cars kill"

	<parameterFloatMin: 0 max: 1 default: 0.05>
	^ mortalityDispersion
]

{ #category : 'parameters' }
BBRoad class >> mortalityDispersion: aNumber [

	mortalityDispersion := aNumber
]

{ #category : 'parameters' }
BBRoad class >> mortalityNeighbors [
	"The share of the boars of a plot that the cars of a road on one of its edges kill each year"

	<parameterFloatMin: 0 max: 1 default: 0.005>
	^ mortalityNeighbors
]

{ #category : 'parameters' }
BBRoad class >> mortalityNeighbors: aNumber [

	mortalityNeighbors := aNumber
]

{ #category : 'accessing' }
BBRoad class >> nodeType [

	^ BBRoadNode
]

{ #category : 'parameters' }
BBRoad class >> permeability [
	"The share of dispersing boars that cross a road"

	<parameterFloatMin: 0 max: 1 default: 0.5>
	^ permeability
]

{ #category : 'aspects' }
BBRoad >> aspectCollision: look [
	"The boars killed by cars on me this year, from grey for none to red for one or more"

	<aspect>
	self aspectDefault: look.
	look
		colorBetween: Color lightGray
		and: Color red
		forValue: collision
		from: 0
		to: 1
]

{ #category : 'aspects' }
BBRoad >> aspectDefault: look [

	<aspect>
	super aspectDefault: look.
	look
		color: (Color fromHexString: '5E5E5E');
		thickness: 0.06
]

{ #category : 'accessing' }
BBRoad >> collision [

	^ collision
]

{ #category : 'accessing' }
BBRoad >> collision: aNumber [

	collision := aNumber
]

{ #category : 'initialization' }
BBRoad >> initializePermeability [

	super initializePermeability.
	collision := 0.
	mortalityDispersion := self class mortalityDispersion.
	mortalityNeighbors := self class mortalityNeighbors
]

{ #category : 'accessing' }
BBRoad >> mortalityDispersion [

	^ mortalityDispersion
]

{ #category : 'accessing' }
BBRoad >> mortalityNeighbors [

	^ mortalityNeighbors
]
