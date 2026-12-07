"
I am a vegetable grower.

## Responsibility:

- Represent the vegetable fields of my plot, or a share of them.
- Know my surface and fences, as every `BBFarmer`.
- Take no action.

## Collaborators:

- `BBPlot`: my location.

## Public API and Key Messages

- See `BBFarmer`.
"
Class {
	#name : 'BBVegetable',
	#superclass : 'BBFarmer',
	#category : 'BoundaryBoar-Model',
	#package : 'BoundaryBoar-Model'
}

{ #category : 'aspects' }
BBVegetable class >> cropColor [

	^ Color fromHexString: '3A9D23'
]
