"
I am a hunting unit: contiguous plots with the same hunting unit name, hunted by one local hunting group.

## Responsibility:

- Group the plots of a hunting unit, and answer those that can be hunted now.
- Record the bag of driven hunts on my plots for the last ten years.
- Answer my boars, my bag of the year and my number of driven hunts.

## Collaborators:

- `BBPlot`: my components.
- `BBLocalHuntingGroup`: my manager.
- `BBDriven`: the hunts on my plots, whose kills make my bag.

## Public API and Key Messages

- `potentialPlotsHunt`: my huntable plots.
- `setTenYearsBagCount`, `tenYearsBagCount`, `meanTenYearsBagCount`.
- Probes `popBoarSize`, `bagCount`, `nbDriven`.

## Internal Representation

- `tenYearsBagCount`: an OrderedCollection of at most ten yearly bags, the oldest first.
"
Class {
	#name : 'BBHuntingUnit',
	#superclass : 'CMSpatialEntityAggregate',
	#instVars : [
		'manager',
		'name',
		'tenYearsBagCount'
	],
	#category : 'BoundaryBoar-Model',
	#package : 'BoundaryBoar-Model'
}

{ #category : 'probes' }
BBHuntingUnit >> bagCount [
	"The boars killed this year by the driven hunts on my plots"

	<probe>
	^ self components inject: 0 into: [ :total :p |
		  p drivens inject: total into: [ :sum :d | sum + d nbBoarsKilled ] ]
]

{ #category : 'initialization' }
BBHuntingUnit >> initialize [

	super initialize.
	tenYearsBagCount := OrderedCollection new
]

{ #category : 'accessing' }
BBHuntingUnit >> manager [

	^ manager
]

{ #category : 'accessing' }
BBHuntingUnit >> manager: aLocalHuntingGroup [

	manager := aLocalHuntingGroup
]

{ #category : 'hunting' }
BBHuntingUnit >> meanTenYearsBagCount [

	tenYearsBagCount isEmpty ifTrue: [ ^ 0 ].
	^ (tenYearsBagCount inject: 0 into: [ :sum :each | sum + each ])
	  / tenYearsBagCount size
]

{ #category : 'accessing' }
BBHuntingUnit >> name [

	^ name
]

{ #category : 'accessing' }
BBHuntingUnit >> name: aString [

	name := aString
]

{ #category : 'probes' }
BBHuntingUnit >> nbDriven [

	<probe>
	^ self components
		  inject: 0
		  into: [ :total :p | total + p drivens size ]
]

{ #category : 'probes' }
BBHuntingUnit >> popBoarSize [

	<probe>
	^ self components
		  inject: 0
		  into: [ :total :p | total + p popBoarSize ]
]

{ #category : 'hunting' }
BBHuntingUnit >> potentialPlotsHunt [

	^ self components select: [ :c | c isHuntable ]
]

{ #category : 'hunting' }
BBHuntingUnit >> setTenYearsBagCount [
	"Record the boars killed this year by the driven hunts on my plots, keeping ten years"

	tenYearsBagCount size >= 10 ifTrue: [ tenYearsBagCount removeFirst ].
	tenYearsBagCount addLast: self bagCount
]

{ #category : 'accessing' }
BBHuntingUnit >> tenYearsBagCount [

	^ tenYearsBagCount
]
