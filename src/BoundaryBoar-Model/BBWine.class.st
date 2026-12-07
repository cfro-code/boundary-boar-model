"
I am a wine grower.

## Responsibility:

- Represent the vineyards of my plot, or a share of them.
- Know my surface and fences, as every `BBFarmer`.
- Take no action.

## Collaborators:

- `BBPlot`: my location.

## Public API and Key Messages

- See `BBFarmer`.
"
Class {
	#name : 'BBWine',
	#superclass : 'BBFarmer',
	#category : 'BoundaryBoar-Model',
	#package : 'BoundaryBoar-Model'
}

{ #category : 'aspects' }
BBWine class >> cropColor [

	^ Color fromHexString: '7B2D8E'
]
