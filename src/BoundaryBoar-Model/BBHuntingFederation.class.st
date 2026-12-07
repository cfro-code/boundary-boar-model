"
I am the departmental hunting federation, made of the local hunting groups. I take no action in the dynamics of the model.

## Responsibility:

- Know the local hunting groups I federate.
- Be the place where the actions of the federation will be written.
- Take no action each year.

## Collaborators:

- `BBLocalHuntingGroup`: my components.

## Public API and Key Messages

- `components`.

## Internal Representation

- `components`: the collection of local hunting groups.
"
Class {
	#name : 'BBHuntingFederation',
	#superclass : 'CMAgent',
	#instVars : [
		'components'
	],
	#category : 'BoundaryBoar-Model',
	#package : 'BoundaryBoar-Model'
}

{ #category : 'accessing' }
BBHuntingFederation >> components [

	^ components
]

{ #category : 'accessing' }
BBHuntingFederation >> components: someLocalHuntingGroups [

	components := someLocalHuntingGroups
]
