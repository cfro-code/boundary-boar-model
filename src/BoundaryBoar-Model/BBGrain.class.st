"
I am a grain farmer.

## Responsibility:

- Represent the grain fields of my plot, or a share of them.
- Know my surface and fences, as every `BBFarmer`.
- Take no action.

## Collaborators:

- `BBPlot`: my location.

## Public API and Key Messages

- See `BBFarmer`.
"
Class {
	#name : 'BBGrain',
	#superclass : 'BBFarmer',
	#category : 'BoundaryBoar-Model',
	#package : 'BoundaryBoar-Model'
}

{ #category : 'aspects' }
BBGrain class >> cropColor [

	^ Color fromHexString: 'D4A017'
]
