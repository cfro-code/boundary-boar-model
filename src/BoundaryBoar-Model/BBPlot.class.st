"
I am a hexagonal plot of the landscape. I know who lives and governs on me, how much food people leave to boars, and which roads, highways and rivers lie on my six edges.

## Responsibility:

- Know my municipality, inter-municipal body and hunting unit, by name and as territories, and the people on me: my neighbourhood association, farmers, regulations.
- Know the access of boars to household waste and their feeding by residents, now and before any city policy, and how attractive I am to dispersing boars.
- Create the arcs of my edges from the codes of the plot table, and tell whether I am suitable for boars, for hunting, and huntable.

## Collaborators:

- `BBCover`: my land cover, which gives my carrying capacity and growth rate.
- `BBPopBoar`: the boars on me.
- `BBArc`: the roads, highways and rivers on my edges, shared with the neighbour across each edge.
- `BBCityTerritory`, `BBAdministrativeTerritory`, `BBHuntingUnit`: my territories.
- `BBNeighborhoodAsso`, `BBDriven`, `BBStand`, `BBTrapping`, `BBFarmer`: the agents located on me.

## Public API and Key Messages

- `attractivity`: how much dispersing boars are drawn to me.
- `isSuitableForBoar`, `isSuitableForHunting`, `isHuntable`.
- `neighbours` and `neighbourPlotTowards:` answer the neighbouring plots of the landscape.
- `arcs` maps each direction (`#N`, `#NE`, `#SE`, `#S`, `#SW`, `#NW`) to the arcs of that edge, by type (`#Highway`, `#Road`, `#River`).
- `initialWasteAccessibility` and `initialFeedingIntensity` compute food from people from my population density, living standard and the coexistence of my association.

```
plot := model cellAt: 9 at: 12.
plot cityName. """"'MONTPELLIER'""""
plot popBoar boars.
plot cover carryingCapacity.
```

## Internal Representation

- `edgeN` … `edgeNW`: the codes of the plot table, such as `'RW'` for a road and a river.
- `arcs`: a Dictionary from direction to a Dictionary from arc type to arc.
- `huntingUnitName`: the name read from the plot table; `huntingUnit`: the territory.
- `isRemoved`: true for a cell of the grid that is not part of the landscape. Such a cell has no boars and a land cover of nothing, and is never anybody's neighbour.
- Class side: the weights of population density, living standard and coexistence in waste accessibility and feeding intensity.
"
Class {
	#name : 'BBPlot',
	#superclass : 'CMCell',
	#instVars : [
		'natura',
		'placeName',
		'cityName',
		'cityTerritory',
		'administrativeName',
		'administrativeTerritory',
		'huntingUnitName',
		'huntingUnit',
		'humanPopDensity',
		'livingStandard',
		'wasteAccessibility',
		'initWasteAccessibility',
		'feedingIntensity',
		'initFeedingIntensity',
		'grainFeedingIntensity',
		'fenceIntensity',
		'edgeN',
		'edgeNE',
		'edgeSE',
		'edgeS',
		'edgeSW',
		'edgeNW',
		'arcs',
		'nbDDTMInterventionCity',
		'currentMainCover',
		'cover',
		'popBoar',
		'isRemoved'
	],
	#classInstVars : [
		'wasteDensityPredictor',
		'wasteLivingStandardPredictor',
		'feedingDensityPredictor',
		'feedingCoexistencePredictor'
	],
	#category : 'BoundaryBoar-Model',
	#package : 'BoundaryBoar-Model'
}

{ #category : 'accessing' }
BBPlot class >> cornerNeighbours [
	"For each of my corners, the two neighbours that share it, with the number of the corner for them"

	^ {
		  (1 -> {
			   (#SW -> 5).
			   (#S -> 3) }).
		  (2 -> {
			   (#SW -> 4).
			   (#NW -> 6) }).
		  (3 -> {
			   (#NW -> 5).
			   (#N -> 1) }).
		  (4 -> {
			   (#N -> 6).
			   (#NE -> 2) }).
		  (5 -> {
			   (#NE -> 1).
			   (#SE -> 3) }).
		  (6 -> {
			   (#SE -> 2).
			   (#S -> 4) }) } asDictionary
]

{ #category : 'aspects' }
BBPlot class >> coverColors [
	"The colours of the types of land cover"

	^ {
		  (#City -> (Color fromHexString: 'D62728')).
		  (#IndusZone -> (Color fromHexString: '9467BD')).
		  (#OpenLand -> (Color fromHexString: '98DF8A')).
		  (#Forest -> (Color fromHexString: '2C7A2C')).
		  (#Agri -> (Color fromHexString: 'F1D54B')).
		  (#Wetland -> (Color fromHexString: '7FD3E8')).
		  (#Sea -> (Color fromHexString: '1F5FBF')).
		  (#BurntArea -> (Color fromHexString: '222222')) } asDictionary
]

{ #category : 'accessing' }
BBPlot class >> directions [
	"The directions of the edges of a plot, in the order of the columns of the plot table"

	^ #( #N #NE #SE #S #SW #NW )
]

{ #category : 'accessing' }
BBPlot class >> edgeCorners [
	"The two corners of my edge in each direction, as in V4"

	^ {
		  (#N -> #( 3 4 )).
		  (#NE -> #( 4 5 )).
		  (#SE -> #( 5 6 )).
		  (#S -> #( 1 6 )).
		  (#SW -> #( 2 1 )).
		  (#NW -> #( 3 2 )) } asDictionary
]

{ #category : 'parameters' }
BBPlot class >> feedingCoexistencePredictor [
	"The weight of the coexistence of residents in feeding intensity"

	<parameterFloatMin: 0 max: 1 default: 0.7>
	^ feedingCoexistencePredictor
]

{ #category : 'parameters' }
BBPlot class >> feedingCoexistencePredictor: aNumber [

	feedingCoexistencePredictor := aNumber
]

{ #category : 'parameters' }
BBPlot class >> feedingDensityPredictor [
	"The weight of population density in feeding intensity"

	<parameterFloatMin: 0 max: 1 default: 0.3>
	^ feedingDensityPredictor
]

{ #category : 'parameters' }
BBPlot class >> feedingDensityPredictor: aNumber [

	feedingDensityPredictor := aNumber
]

{ #category : 'accessing' }
BBPlot class >> oppositeOf: aDirection [

	^ {
		  (#N -> #S).
		  (#NE -> #SW).
		  (#SE -> #NW).
		  (#S -> #N).
		  (#SW -> #NE).
		  (#NW -> #SE) } asDictionary at: aDirection
]

{ #category : 'parameters' }
BBPlot class >> wasteDensityPredictor [
	"The weight of population density in waste accessibility"

	<parameterFloatMin: 0 max: 1 default: 0.6>
	^ wasteDensityPredictor
]

{ #category : 'parameters' }
BBPlot class >> wasteDensityPredictor: aNumber [

	wasteDensityPredictor := aNumber
]

{ #category : 'parameters' }
BBPlot class >> wasteLivingStandardPredictor [
	"The weight of living standard in waste accessibility"

	<parameterFloatMin: 0 max: 1 default: 0.4>
	^ wasteLivingStandardPredictor
]

{ #category : 'parameters' }
BBPlot class >> wasteLivingStandardPredictor: aNumber [

	wasteLivingStandardPredictor := aNumber
]

{ #category : 'accessing' }
BBPlot >> administrativeName [

	^ administrativeName
]

{ #category : 'accessing' }
BBPlot >> administrativeName: aString [

	administrativeName := aString
]

{ #category : 'accessing' }
BBPlot >> administrativeTerritory [

	^ administrativeTerritory
]

{ #category : 'accessing' }
BBPlot >> administrativeTerritory: anAdministrativeTerritory [

	administrativeTerritory := anAdministrativeTerritory
]

{ #category : 'accessing' }
BBPlot >> arcs [

	^ arcs
]

{ #category : 'aspects' }
BBPlot >> aspectACover: look [
	"The main land cover"

	<aspect>
	self aspectDefault: look
]

{ #category : 'aspects' }
BBPlot >> aspectBVegetCover: look [
	"The share of forest and open land"

	<aspect>
	self aspectDefault: look.
	isRemoved ifTrue: [ ^ self ].
	look
		colorShadeOf: self forestColor
		forValue:
		(cover currentCover at: #Forest)
		+ (cover currentCover at: #OpenLand)
		from: 0
		to: 1
]

{ #category : 'aspects' }
BBPlot >> aspectCForestCover: look [
	"The share of forest"

	<aspect>
	self aspectDefault: look.
	isRemoved ifTrue: [ ^ self ].
	look
		colorShadeOf: self forestColor
		forValue: (cover currentCover at: #Forest)
		from: 0
		to: 1
]

{ #category : 'aspects' }
BBPlot >> aspectDAgriCover: look [
	"The share of farmland"

	<aspect>
	self aspectDefault: look.
	isRemoved ifTrue: [ ^ self ].
	look
		colorShadeOf: (Color fromHexString: 'E6A600')
		forValue: (cover currentCover at: #Agri)
		from: 0
		to: 1
]

{ #category : 'aspects' }
BBPlot >> aspectDPopBoar: look [
	"The boars, from 0 to 35"

	<aspect>
	self aspectDefault: look.
	isRemoved ifTrue: [ ^ self ].
	look
		colorShadeOf: self boarColor
		forValue: self popBoarSize
		from: 0
		to: 35
]

{ #category : 'aspects' }
BBPlot >> aspectDPopBoarCity: look [
	"The boars in the towns of the plot, from 0 to 5, and grey where towns can hold no boar"

	<aspect>
	self aspectDefault: look.
	isRemoved ifTrue: [ ^ self ].
	popBoar maxUrbanBoars = 0 ifTrue: [
		^ look color: Color veryLightGray ].
	look
		colorShadeOf: self boarColor
		forValue: popBoar urbanBoars
		from: 0
		to: 5
]

{ #category : 'aspects' }
BBPlot >> aspectDefault: look [
	"The look shared by all my aspects: no border, so that the map shows no grid lines, invisible when I am not part of the landscape, and else the colour of my main land cover"

	<aspect>
	look borderThickness: 0.
	isRemoved ifTrue: [ ^ look beInvisible ].
	look color: (self class coverColors at: currentMainCover)
]

{ #category : 'aspects' }
BBPlot >> aspectEPopBoarSizeChange: look [
	"The change of the boars in the year, from blue for 5 boars fewer through white to red for 5 more"

	<aspect>
	| change |
	self aspectDefault: look.
	isRemoved ifTrue: [ ^ self ].
	change := popBoar boars - popBoar previousSize.
	change >= 0
		ifTrue: [
				look
					colorBetween: Color white
					and: Color red
					forValue: change
					from: 0
					to: 5 ]
		ifFalse: [
				look
					colorBetween: Color white
					and: Color blue
					forValue: change negated
					from: 0
					to: 5 ]
]

{ #category : 'aspects' }
BBPlot >> aspectFSaturation: look [
	"How full of boars the plot is, from white when empty to red when full, and grey where boars cannot live"

	<aspect>
	self aspectDefault: look.
	isRemoved ifTrue: [ ^ self ].
	self isSuitableForBoar ifFalse: [ ^ look color: Color veryLightGray ].
	look
		colorBetween: Color white
		and: Color red
		forValue: popBoar saturation
		from: 0
		to: 1
]

{ #category : 'aspects' }
BBPlot >> aspectGWasteCity: look [
	"The access of boars to waste, in towns"

	<aspect>
	self aspectDefault: look.
	isRemoved ifTrue: [ ^ self ].
	self isTown ifFalse: [ ^ look color: Color veryLightGray ].
	look
		colorShadeOf: Color orange
		forValue: wasteAccessibility
		from: 0
		to: 1
]

{ #category : 'aspects' }
BBPlot >> aspectHFeedingCity: look [
	"The feeding of boars by residents, in towns"

	<aspect>
	self aspectDefault: look.
	isRemoved ifTrue: [ ^ self ].
	self isTown ifFalse: [ ^ look color: Color veryLightGray ].
	look
		colorShadeOf: Color red
		forValue: feedingIntensity
		from: 0
		to: 1
]

{ #category : 'aspects' }
BBPlot >> aspectIVegetCityScore: look [
	"The urban vegetation, in towns"

	<aspect>
	self aspectDefault: look.
	isRemoved ifTrue: [ ^ self ].
	self isTown ifFalse: [ ^ look color: Color veryLightGray ].
	look
		colorShadeOf: self forestColor
		forValue: cover vegetIndex
		from: 0
		to: 1
]

{ #category : 'aspects' }
BBPlot >> aspectJBrushcutting: look [
	"The brush-cutting campaigns on the plot, from 0 to 5"

	<aspect>
	self aspectDefault: look.
	isRemoved ifTrue: [ ^ self ].
	look
		colorShadeOf: self forestColor
		forValue: cover nbOfBrushcutting
		from: 0
		to: 5
]

{ #category : 'aspects' }
BBPlot >> aspectKFeedingPolicy: look [
	"The feeding policy of the city"

	<aspect>
	self aspectDefault: look.
	isRemoved ifTrue: [ ^ self ].
	look
		colorShadeOf: Color red
		forValue: cityTerritory manager feedingPolicy
		from: 0
		to: 1
]

{ #category : 'aspects' }
BBPlot >> aspectLWastePolicy: look [
	"The waste policy of the city"

	<aspect>
	self aspectDefault: look.
	isRemoved ifTrue: [ ^ self ].
	look
		colorShadeOf: Color orange
		forValue: cityTerritory manager wastePolicy
		from: 0
		to: 1
]

{ #category : 'aspects' }
BBPlot >> aspectMNbDDTMInterventionCity: look [
	"The interventions of the State services asked by the city, from 0 to 5"

	<aspect>
	self aspectDefault: look.
	isRemoved ifTrue: [ ^ self ].
	look
		colorShadeOf: Color blue
		forValue: nbDDTMInterventionCity
		from: 0
		to: 5
]

{ #category : 'people' }
BBPlot >> association [
	"My neighbourhood association, or nil"

	^ (self occupantsOfClass: BBNeighborhoodAsso)
		  ifEmpty: [ nil ]
		  ifNotEmpty: [ :assos | assos first ]
]

{ #category : 'boars' }
BBPlot >> attractivity [
	"How much I draw dispersing boars: my free capacity, doubled by a river on one of my edges"

	^ cover carryingCapacity * (1 - popBoar saturation)
	  * (1 + self maxRiverAttractivity)
]

{ #category : 'aspects' }
BBPlot >> boarColor [

	^ Color fromHexString: '8B4513'
]

{ #category : 'accessing' }
BBPlot >> cityName [

	^ cityName
]

{ #category : 'accessing' }
BBPlot >> cityName: aString [

	cityName := aString
]

{ #category : 'accessing' }
BBPlot >> cityTerritory [

	^ cityTerritory
]

{ #category : 'accessing' }
BBPlot >> cityTerritory: aCityTerritory [

	cityTerritory := aCityTerritory
]

{ #category : 'accessing' }
BBPlot >> cover [

	^ cover
]

{ #category : 'accessing' }
BBPlot >> cover: aCover [

	cover := aCover.
	aCover plot: self
]

{ #category : 'arcs' }
BBPlot >> createArc: aChar direction: aDirection [
	"Create the arc of aChar ($R road, $H highway, $W river) on my edge in aDirection, between nodes at the two corners of the edge, and share it with my neighbour there. Do nothing at the edge of the landscape, or if the edge already has an arc of this type"

	| arcClass neighbour corners arc |
	arcClass := BBArc classForLetter: aChar.
	neighbour := self neighbourPlotTowards: aDirection.
	neighbour ifNil: [ ^ self ].
	((neighbour arcs at: (self class oppositeOf: aDirection))
		 includesKey: arcClass arcType) ifTrue: [ ^ self ].
	corners := self class edgeCorners at: aDirection.
	arc := cormasModel
		       newEntity: arcClass
		       from:
		       (self nodeOfType: arcClass nodeType atPosition: corners first)
		       to:
		       (self nodeOfType: arcClass nodeType atPosition: corners last).
	(arcs at: aDirection) at: arcClass arcType put: arc.
	(neighbour arcs at: (self class oppositeOf: aDirection))
		at: arcClass arcType
		put: arc
]

{ #category : 'accessing' }
BBPlot >> currentMainCover [

	^ currentMainCover
]

{ #category : 'accessing' }
BBPlot >> currentMainCover: aSymbol [

	currentMainCover := aSymbol
]

{ #category : 'people' }
BBPlot >> drivens [

	^ self occupantsOfClass: BBDriven
]

{ #category : 'accessing' }
BBPlot >> edgeN [

	^ edgeN
]

{ #category : 'accessing' }
BBPlot >> edgeN: aString [

	edgeN := aString
]

{ #category : 'accessing' }
BBPlot >> edgeNE [

	^ edgeNE
]

{ #category : 'accessing' }
BBPlot >> edgeNE: aString [

	edgeNE := aString
]

{ #category : 'accessing' }
BBPlot >> edgeNW [

	^ edgeNW
]

{ #category : 'accessing' }
BBPlot >> edgeNW: aString [

	edgeNW := aString
]

{ #category : 'accessing' }
BBPlot >> edgeS [

	^ edgeS
]

{ #category : 'accessing' }
BBPlot >> edgeS: aString [

	edgeS := aString
]

{ #category : 'accessing' }
BBPlot >> edgeSE [

	^ edgeSE
]

{ #category : 'accessing' }
BBPlot >> edgeSE: aString [

	edgeSE := aString
]

{ #category : 'accessing' }
BBPlot >> edgeSW [

	^ edgeSW
]

{ #category : 'accessing' }
BBPlot >> edgeSW: aString [

	edgeSW := aString
]

{ #category : 'people' }
BBPlot >> farmers [

	^ self occupantsOfClass: BBFarmer
]

{ #category : 'people' }
BBPlot >> feedingDensityScore [

	humanPopDensity = 'urbanDense' ifTrue: [ ^ 1 ].
	humanPopDensity = 'urbanSemiDense' ifTrue: [ ^ 0.6 ].
	humanPopDensity = 'ruralLowToVeryLow' ifTrue: [ ^ 0.3 ].
	^ 0
]

{ #category : 'accessing' }
BBPlot >> feedingIntensity [

	^ feedingIntensity
]

{ #category : 'accessing' }
BBPlot >> feedingIntensity: aNumber [

	feedingIntensity := aNumber
]

{ #category : 'accessing' }
BBPlot >> fenceIntensity [

	^ fenceIntensity
]

{ #category : 'accessing' }
BBPlot >> fenceIntensity: aNumber [

	fenceIntensity := aNumber
]

{ #category : 'aspects' }
BBPlot >> forestColor [

	^ self class coverColors at: #Forest
]

{ #category : 'arcs' }
BBPlot >> getNeighbourNode: aNodeClass atPosition: aPosition [
	"A node of this class at my corner aPosition, on me or on one of the two neighbours that share this corner, or nil"

	| nodes |
	nodes := (self nodes: aNodeClass atPosition: aPosition)
		         asOrderedCollection.
	(self class cornerNeighbours at: aPosition) do: [ :each |
			(self neighbourPlotTowards: each key) ifNotNil: [ :neighbour |
				nodes addAll: (neighbour nodes: aNodeClass atPosition: each value) ] ].
	^ nodes ifEmpty: [ nil ] ifNotEmpty: [ nodes first ]
]

{ #category : 'accessing' }
BBPlot >> grainFeedingIntensity [

	^ grainFeedingIntensity
]

{ #category : 'accessing' }
BBPlot >> grainFeedingIntensity: aNumber [

	grainFeedingIntensity := aNumber
]

{ #category : 'people' }
BBPlot >> humanDensityScore [

	humanPopDensity = 'urbanDense' ifTrue: [ ^ 1 ].
	humanPopDensity = 'urbanSemiDense' ifTrue: [ ^ 0.8 ].
	humanPopDensity = 'ruralLowToVeryLow' ifTrue: [ ^ 0.5 ].
	^ 0
]

{ #category : 'accessing' }
BBPlot >> humanPopDensity [

	^ humanPopDensity
]

{ #category : 'accessing' }
BBPlot >> humanPopDensity: aString [

	humanPopDensity := aString
]

{ #category : 'accessing' }
BBPlot >> huntingUnit [

	^ huntingUnit
]

{ #category : 'accessing' }
BBPlot >> huntingUnit: aHuntingUnit [

	huntingUnit := aHuntingUnit
]

{ #category : 'accessing' }
BBPlot >> huntingUnitName [

	^ huntingUnitName
]

{ #category : 'accessing' }
BBPlot >> huntingUnitName: aString [

	huntingUnitName := aString
]

{ #category : 'accessing' }
BBPlot >> initFeedingIntensity [

	^ initFeedingIntensity
]

{ #category : 'accessing' }
BBPlot >> initFeedingIntensity: aNumber [

	initFeedingIntensity := aNumber
]

{ #category : 'accessing' }
BBPlot >> initWasteAccessibility [

	^ initWasteAccessibility
]

{ #category : 'accessing' }
BBPlot >> initWasteAccessibility: aNumber [

	initWasteAccessibility := aNumber
]

{ #category : 'people' }
BBPlot >> initialFeedingIntensity [
	"The feeding of boars by residents before any policy, from my population density and the coexistence of my association"

	| coexistenceScore |
	coexistenceScore := self association
		                    ifNil: [ 0 ]
		                    ifNotNil: [ :asso |
		                    asso feedingCoexistenceScore ].
	^ self class feedingDensityPredictor * self feedingDensityScore
	  + (self class feedingCoexistencePredictor * coexistenceScore) min:
		  1
]

{ #category : 'people' }
BBPlot >> initialWasteAccessibility [
	"The access of boars to household waste before any policy, from my population density and living standard"

	^ self class wasteDensityPredictor * self humanDensityScore
	  +
	  (self class wasteLivingStandardPredictor * self livingStandardScore)
		  min: 1
]

{ #category : 'initialization' }
BBPlot >> initialize [

	super initialize.
	natura := true.
	grainFeedingIntensity := 0.
	fenceIntensity := 0.
	wasteAccessibility := 0.
	initWasteAccessibility := 0.
	feedingIntensity := 0.
	initFeedingIntensity := 0.
	nbDDTMInterventionCity := 0.
	isRemoved := false.
	self initializeArcs
]

{ #category : 'initialization' }
BBPlot >> initializeArcs [

	arcs := Dictionary new.
	self class directions do: [ :each |
		arcs at: each put: Dictionary new ]
]

{ #category : 'testing' }
BBPlot >> isHuntable [
	"Suitable for hunting, and my city allows hunting"

	^ self isSuitableForHunting and: [
		  cityTerritory manager huntingAllowed ]
]

{ #category : 'accessing' }
BBPlot >> isRemoved [

	^ isRemoved
]

{ #category : 'accessing' }
BBPlot >> isRemoved: aBoolean [

	isRemoved := aBoolean
]

{ #category : 'testing' }
BBPlot >> isSuitableForBoar [

	^ cover carryingCapacity > 0
]

{ #category : 'testing' }
BBPlot >> isSuitableForHunting [
	"Boars can live on me, and less than half of me is built"

	^ self isSuitableForBoar and: [ self urbanRate < 0.5 ]
]

{ #category : 'aspects' }
BBPlot >> isTown [
	"More than 30 % of me is town or industrial zone"

	^ self urbanRate > 0.3
]

{ #category : 'accessing' }
BBPlot >> livingStandard [

	^ livingStandard
]

{ #category : 'accessing' }
BBPlot >> livingStandard: aString [

	livingStandard := aString
]

{ #category : 'people' }
BBPlot >> livingStandardScore [

	livingStandard = 'veryLow' ifTrue: [ ^ 1 ].
	livingStandard = 'low' ifTrue: [ ^ 0.8 ].
	livingStandard = 'medium' ifTrue: [ ^ 0.6 ].
	livingStandard = 'high' ifTrue: [ ^ 0.4 ].
	livingStandard = 'veryHigh' ifTrue: [ ^ 0.2 ].
	^ 0
]

{ #category : 'boars' }
BBPlot >> maxRiverAttractivity [

	^ arcs inject: 0 into: [ :max :arcsByDir |
			  (arcsByDir at: #River ifAbsent: [ nil ])
				  ifNil: [ max ]
				  ifNotNil: [ :river | max max: river attractivityRate ] ]
]

{ #category : 'accessing' }
BBPlot >> natura [

	^ natura
]

{ #category : 'accessing' }
BBPlot >> natura: aBoolean [

	natura := aBoolean
]

{ #category : 'accessing' }
BBPlot >> nbDDTMInterventionCity [

	^ nbDDTMInterventionCity
]

{ #category : 'accessing' }
BBPlot >> nbDDTMInterventionCity: anInteger [

	nbDDTMInterventionCity := anInteger
]

{ #category : 'people' }
BBPlot >> neighborhoodAsso [

	^ self occupantsOfClass: BBNeighborhoodAsso
]

{ #category : 'environment - sensing - space' }
BBPlot >> neighbourPlotTowards: aDirection [
	"My neighbour across my edge in aDirection, or nil at the edge of the landscape"

	| neighbour |
	(self hasNeighbourTowards: aDirection) ifFalse: [ ^ nil ].
	neighbour := self neighbourTowards: aDirection.
	^ neighbour isRemoved
		  ifTrue: [ nil ]
		  ifFalse: [ neighbour ]
]

{ #category : 'environment - sensing - space' }
BBPlot >> neighbours [
	"My neighbouring plots of the landscape, from the north clockwise"

	^ self class directions
		  collect: [ :each | self neighbourPlotTowards: each ]
		  thenReject: [ :each | each isNil ]
]

{ #category : 'arcs' }
BBPlot >> nodeOfType: aNodeClass atPosition: aPosition [
	"The node of this class at one of my corners: mine, or that of a neighbour that shares the corner, or else a new one on me"

	^ (self getNeighbourNode: aNodeClass atPosition: aPosition) ifNil: [
			  (cormasModel newEntity: aNodeClass locatedAt: self)
				  position: aPosition;
				  yourself ]
]

{ #category : 'arcs' }
BBPlot >> nodes: aNodeClass atPosition: aPosition [

	^ (self occupantsOfClass: aNodeClass) select: [ :each |
		  each position = aPosition ]
]

{ #category : 'accessing' }
BBPlot >> placeName [

	^ placeName
]

{ #category : 'accessing' }
BBPlot >> placeName: aString [

	placeName := aString
]

{ #category : 'accessing' }
BBPlot >> popBoar [

	^ popBoar
]

{ #category : 'accessing' }
BBPlot >> popBoar: aPopBoar [

	popBoar := aPopBoar
]

{ #category : 'boars' }
BBPlot >> popBoarSize [

	^ popBoar boars
]

{ #category : 'people' }
BBPlot >> recommendedAdministrativeInterventionClass [
	"The intervention of the State services on me: a driven hunt if I can be hunted, else a trap in dense towns and a stand elsewhere"

	self isSuitableForHunting ifTrue: [ ^ BBDriven ].
	^ self urbanRate > 0.8
		  ifTrue: [ BBTrapping ]
		  ifFalse: [ BBStand ]
]

{ #category : 'people' }
BBPlot >> setFenceIntensity [
	"The mean protection of my farmers. Nothing sends it, as in V4, so fenceIntensity stays 0"

	| farmers |
	farmers := self farmers.
	fenceIntensity := farmers isEmpty
		                  ifTrue: [ 0 ]
		                  ifFalse: [
			                  (farmers
				                   inject: 0
				                   into: [ :sum :f | sum + f fence ])
			                  / farmers size ]
]

{ #category : 'people' }
BBPlot >> stands [

	^ self occupantsOfClass: BBStand
]

{ #category : 'people' }
BBPlot >> trappings [

	^ self occupantsOfClass: BBTrapping
]

{ #category : 'testing' }
BBPlot >> urbanRate [
	"The share of towns and industrial zones"

	^ (cover currentCover at: #City)
	  + (cover currentCover at: #IndusZone)
]

{ #category : 'accessing' }
BBPlot >> wasteAccessibility [

	^ wasteAccessibility
]

{ #category : 'accessing' }
BBPlot >> wasteAccessibility: aNumber [

	wasteAccessibility := aNumber
]
