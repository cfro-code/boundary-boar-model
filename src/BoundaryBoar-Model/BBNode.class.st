"
I am an end of roads, highways or rivers, at one of the six corners of a plot. Arcs of my type that meet at my corner share me. I take no part in the dynamics: I exist so that arcs are drawn along the edges of plots.

## Responsibility:

- Stand at a corner of a plot, numbered from 1 to 6.
- Be shared by the arcs of my type that end at my corner, whichever plot created them.
- Stay invisible: only the arcs are drawn.

## Collaborators:

- `BBPlot`: creates me on itself when it creates an arc, unless a node of the same type is already at that corner, on it or on a neighbour.
- `BBArc`: runs between two of us.

## Public API and Key Messages

- `position`: my corner, 1 at the bottom left, 2 at the left, 3 at the top left, 4 at the top right, 5 at the right, 6 at the bottom right.
- Subclasses: `BBRoadNode`, `BBHighwayNode`, `BBRiverNode`.

## Internal Representation

- `position`: an Integer from 1 to 6. It also sets my `positionInCell`.
"
Class {
	#name : 'BBNode',
	#superclass : 'CMAgent',
	#instVars : [
		'position'
	],
	#category : 'BoundaryBoar-Model',
	#package : 'BoundaryBoar-Model'
}

{ #category : 'accessing' }
BBNode class >> cornerPositions [
	"The corners of a flat-top hexagon, as positions in the box around the plot, from 0@0 at its top left to 1@1 at its bottom right"

	^ {
		  (1 -> (0.25 @ 1)).
		  (2 -> (0 @ 0.5)).
		  (3 -> (0.25 @ 0)).
		  (4 -> (0.75 @ 0)).
		  (5 -> (1 @ 0.5)).
		  (6 -> (0.75 @ 1)) } asDictionary
]

{ #category : 'aspects' }
BBNode >> aspectDefault: look [
	"Only the arcs between nodes are drawn"

	<aspect>
	look beInvisible
]

{ #category : 'accessing' }
BBNode >> position [

	^ position
]

{ #category : 'accessing' }
BBNode >> position: aCorner [

	position := aCorner.
	self positionInCell: (self class cornerPositions at: aCorner)
]
