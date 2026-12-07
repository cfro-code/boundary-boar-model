"
I am the territory of a municipality: contiguous plots with the same city name.

## Responsibility:

- Group the plots of a municipality.
- Know my name, and the name and territory of my inter-municipal body.
- Know my manager, the `BBCity` that governs me.

## Collaborators:

- `BBPlot`: my components; each knows me as its `cityTerritory`.
- `BBCity`: my manager.
- `BBAdministrativeTerritory`: the inter-municipal territory I belong to.

## Public API and Key Messages

- `name`, `administrativeName`, `administrativeTerritory`, `manager`, `components`.
- Created by `BBModel>>createCityTerritories`. A city name whose plots do not touch gives several territories.

## Internal Representation

- `name`, `administrativeName`: Strings from the plot table.
"
Class {
	#name : 'BBCityTerritory',
	#superclass : 'CMSpatialEntityAggregate',
	#instVars : [
		'manager',
		'name',
		'administrativeName',
		'administrativeTerritory'
	],
	#category : 'BoundaryBoar-Model',
	#package : 'BoundaryBoar-Model'
}

{ #category : 'accessing' }
BBCityTerritory >> administrativeName [

	^ administrativeName
]

{ #category : 'accessing' }
BBCityTerritory >> administrativeName: aString [

	administrativeName := aString
]

{ #category : 'accessing' }
BBCityTerritory >> administrativeTerritory [

	^ administrativeTerritory
]

{ #category : 'accessing' }
BBCityTerritory >> administrativeTerritory: anAdministrativeTerritory [

	administrativeTerritory := anAdministrativeTerritory
]

{ #category : 'accessing' }
BBCityTerritory >> manager [

	^ manager
]

{ #category : 'accessing' }
BBCityTerritory >> manager: aCity [

	manager := aCity
]

{ #category : 'accessing' }
BBCityTerritory >> name [

	^ name
]

{ #category : 'accessing' }
BBCityTerritory >> name: aString [

	name := aString
]
