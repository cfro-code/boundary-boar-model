"
I am an inter-municipal body, such as Montpellier Méditerranée Métropole. I can forbid hunting in all my cities, and coordinate their waste and feeding policies.

## Responsibility:

- Know whether hunting is allowed on my territory, and whether I coordinate the policies of my cities.
- Forbid hunting in my cities that still allow it, when I forbid it.
- When I coordinate, raise the policy of each of my cities to at most one level below the highest.

## Collaborators:

- `BBAdministrativeTerritory`: the territory I manage.
- `BBCity`: the managers of its city territories.

## Public API and Key Messages

- `applyHuntingPolicy`, `coordinatePolicy:setter:`.
- `huntingAllowed:` and `coordination:` are set by hand, by inspecting me.

## Internal Representation

- `huntingAllowed` (true) and `coordination` (false): Booleans.
"
Class {
	#name : 'BBAdministrativeEntity',
	#superclass : 'CMAgent',
	#instVars : [
		'managedTerritory',
		'huntingAllowed',
		'coordination'
	],
	#category : 'BoundaryBoar-Model',
	#package : 'BoundaryBoar-Model'
}

{ #category : 'control' }
BBAdministrativeEntity >> applyHuntingPolicy [
	"My cities that allow hunting take my decision"

	managedTerritory components do: [ :c |
			c manager huntingAllowed ifTrue: [
				c manager huntingAllowed: huntingAllowed ] ]
]

{ #category : 'control' }
BBAdministrativeEntity >> coordinatePolicy: getter setter: setter [
	"Raise the policy of each of my cities to one level below the highest of them, if it is lower"

	| cities max |
	cities := managedTerritory components.
	max := (cities collect: [ :ct | ct manager perform: getter ])
		       inject: -999999
		       into: [ :m :v | m max: v ].
	cities do: [ :ct |
			(ct manager perform: getter) < (max - 0.25) ifTrue: [
				ct manager perform: setter with: max - 0.25 ] ]
]

{ #category : 'accessing' }
BBAdministrativeEntity >> coordination [

	^ coordination
]

{ #category : 'accessing' }
BBAdministrativeEntity >> coordination: aBoolean [

	coordination := aBoolean
]

{ #category : 'accessing' }
BBAdministrativeEntity >> huntingAllowed [

	^ huntingAllowed
]

{ #category : 'accessing' }
BBAdministrativeEntity >> huntingAllowed: aBoolean [

	huntingAllowed := aBoolean
]

{ #category : 'initialization' }
BBAdministrativeEntity >> initialize [

	super initialize.
	huntingAllowed := true.
	coordination := false
]

{ #category : 'accessing' }
BBAdministrativeEntity >> managedTerritory [

	^ managedTerritory
]

{ #category : 'accessing' }
BBAdministrativeEntity >> managedTerritory: anAdministrativeTerritory [

	managedTerritory := anAdministrativeTerritory
]
