"
I am a farmer on a plot with farmland in 1990, representing a share of its farmland with one crop. I take no action in the dynamics of the model.

## Responsibility:

- Know the share of my plot that I represent.
- Know how much my farmland is protected by fences, from 0 to 1.
- Stand on my plot, with the other farmers of its farmland.

## Collaborators:

- `BBPlot`: my location.
- `BBModel`: creates the farmers of each plot from its farmland and crop shares.

## Public API and Key Messages

- `representedSurface`, `fence`.
- Subclasses: `BBWine`, `BBGrain`, `BBVegetable`, one per crop.

## Internal Representation

- `representedSurface`: a Float, a share of the plot.
- `fence`: a Float, 0 at creation.

### Implementation Points

A plot computes its `fenceIntensity`, the mean `fence` of its farmers, in `BBPlot>>setFenceIntensity`. Nothing sends it, so `fenceIntensity` stays 0.
"
Class {
	#name : 'BBFarmer',
	#superclass : 'CMAgent',
	#instVars : [
		'representedSurface',
		'fence'
	],
	#category : 'BoundaryBoar-Model',
	#package : 'BoundaryBoar-Model'
}

{ #category : 'aspects' }
BBFarmer class >> cropColor [

	^ self subclassResponsibility
]

{ #category : 'aspects' }
BBFarmer >> aspectDefault: look [
	"A small square in the colour of my crop"

	<aspect>
	look
		color: self class cropColor;
		shape: #square;
		size: 0.25
]

{ #category : 'accessing' }
BBFarmer >> fence [

	^ fence
]

{ #category : 'accessing' }
BBFarmer >> fence: aNumber [

	fence := aNumber
]

{ #category : 'initialization' }
BBFarmer >> initialize [

	super initialize.
	fence := 0
]

{ #category : 'accessing' }
BBFarmer >> representedSurface [

	^ representedSurface
]

{ #category : 'accessing' }
BBFarmer >> representedSurface: aNumber [

	representedSurface := aNumber
]
