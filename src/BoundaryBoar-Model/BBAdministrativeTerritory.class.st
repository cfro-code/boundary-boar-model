"
I am the territory of an inter-municipal body, such as Montpellier Méditerranée Métropole (`MMM`): contiguous city territories with the same administrative name.

## Responsibility:

- Group the city territories of an inter-municipal body.
- Know my name and my manager, the `BBAdministrativeEntity`.
- Answer the boars and the mean satisfaction of the associations on my plots.

## Collaborators:

- `BBCityTerritory`: my components.
- `BBAdministrativeEntity`: my manager.
- `BBPlot` and `BBNeighborhoodAsso`: reached through my city territories for my probes.

## Public API and Key Messages

- `name`, `manager`, `components`.
- Probes `popBoarSize` and `meanNeighborhoodAssoSatisfaction`.
- Created by `BBModel>>createAdministrativeTerritories`, after the city territories.
"
Class {
	#name : 'BBAdministrativeTerritory',
	#superclass : 'CMSpatialEntityAggregate',
	#instVars : [
		'manager',
		'name'
	],
	#category : 'BoundaryBoar-Model',
	#package : 'BoundaryBoar-Model'
}

{ #category : 'accessing' }
BBAdministrativeTerritory >> manager [

	^ manager
]

{ #category : 'accessing' }
BBAdministrativeTerritory >> manager: anAdministrativeEntity [

	manager := anAdministrativeEntity
]

{ #category : 'probes' }
BBAdministrativeTerritory >> meanNeighborhoodAssoSatisfaction [

	<probe>
	| assos |
	assos := self components flatCollect: [ :territory |
		         territory components flatCollect: [ :plot |
			         plot neighborhoodAsso ] ].
	assos isEmpty ifTrue: [ ^ 0 ].
	^ (assos inject: 0 into: [ :sum :a | sum + a satisfaction ])
	  / assos size
]

{ #category : 'accessing' }
BBAdministrativeTerritory >> name [

	^ name
]

{ #category : 'accessing' }
BBAdministrativeTerritory >> name: aString [

	name := aString
]

{ #category : 'probes' }
BBAdministrativeTerritory >> popBoarSize [

	<probe>
	^ self components inject: 0 into: [ :total :territory |
			  territory components
				  inject: total
				  into: [ :sum :plot | sum + plot popBoarSize ] ]
]
