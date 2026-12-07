"
I am BOUNDARYBOAR, Céline's model of wild boar populations at the rural–urban interface of Montpellier and Nîmes. One step is one year, from 1990 (time step 0) to 2028 (time step 38).

## Responsibility:

- Create the landscape of hexagonal plots from the plot and cover tables of my `data` folder: covers, territories, and the roads, highways and rivers on the edges of plots.
- Create the boar populations and the people: neighbourhood associations, cities, inter-municipal bodies, farmers, the State services (DDTM), the hunting groups and their federation.
- Run the year in the order of `stepEvolutionFrom90`: land cover and acorns, growth and dispersal of boars, satisfaction of residents, city policies and DDTM interventions from 2019, driven hunts, mortality, and the flight of hunted boars.

## Collaborators:

- `BBPlot`: my cells. Each holds a `BBCover` and a `BBPopBoar`.
- `BBCityTerritory`, `BBAdministrativeTerritory` and `BBHuntingUnit`: the territories, each managed by a `BBCity`, a `BBAdministrativeEntity` or a `BBLocalHuntingGroup`.
- `BBRoad`, `BBHighway` and `BBRiver`: the arcs on the edges between plots.
- `BBNeighborhoodAsso`, `BBDDTM`, `BBHuntingFederation`, `BBFarmer`: the other people.
- `BBDriven`, `BBStand`, `BBTrapping` and `BBDDTMRegulation`: the regulations placed on plots.

## Public API and Key Messages

- `initMtp90` creates Montpellier in 1990; `initNimes90` creates Nîmes.
- `initExample`, `initExampleRoads`, `initExampleForest` and `initExampleRoadsForest` create a landscape of seven plots with 20 boars in the centre, to be run with `stepExample`.
- `stepEvolutionFrom90` runs one year of the full model.
- `autonomousCityPolicy`, a parameter: when true, cities choose their own waste, feeding and brush-cutting policies from 2019.
- My probes follow boars, the hunting bag, road collisions, urban boars, the satisfaction of residents and city policies.

```
model := BBModel new.
model initMtp90.
model popBoarSize. """"about 30.9""""
```

## Internal Representation

- `autonomousCityPolicy`: a Boolean parameter.
- `activeDrivens`: the driven hunts that kill this year, kept just before the hunting groups organise their hunts.

### Implementation Points

A driven hunt created by a hunting group kills nothing in the year it is created, but it already scares boars. The hunts that kill in `boarMortality` are those alive in `activeDrivens`: the hunts of last year, moved or not, and those of the DDTM.
"
Class {
	#name : 'BBModel',
	#superclass : 'CMModel',
	#instVars : [
		'autonomousCityPolicy',
		'activeDrivens'
	],
	#category : 'BoundaryBoar-Model',
	#package : 'BoundaryBoar-Model'
}

{ #category : 'steps' }
BBModel >> applyCityPolicies [
	"Autonomous cities choose their policies; inter-municipal bodies forbid hunting or coordinate their cities; then every city applies its policies on waste and feeding"

	self autonomousCityPolicy ifTrue: [
		self askInOrder: BBCity toDo: #decidePolicy ].
	self askInOrder: BBAdministrativeEntity toDo: [ :ae |
			ae applyHuntingPolicy.
			ae coordination ifTrue: [
					ae coordinatePolicy: #wastePolicy setter: #wastePolicy:.
					ae coordinatePolicy: #feedingPolicy setter: #feedingPolicy: ] ].
	self askInOrder: BBCity toDo: [ :c |
			c applyFeedingPolicy.
			c applyWastePolicy ]
]

{ #category : 'parameters' }
BBModel >> autonomousCityPolicy [
	"When true, cities choose their own waste, feeding and brush-cutting policies from 2019"

	<parameterBooleanDefault: false>
	^ autonomousCityPolicy
]

{ #category : 'parameters' }
BBModel >> autonomousCityPolicy: aBoolean [

	autonomousCityPolicy := aBoolean
]

{ #category : 'probes' }
BBModel >> bagCount [
	"The boars killed this year by driven hunts"

	<probe>
	^ self @@ BBHuntingUnit
		  inject: 0
		  into: [ :sum :hu | sum + hu bagCount ]
]

{ #category : 'steps' }
BBModel >> boarMortality [
	"Driven hunts kill, and their kills make the bag of the hunting units; then stands, traps and the cars of roads. Only the driven hunts that existed before the hunting groups acted this year kill"

	self
		askInOrder: (activeDrivens reject: [ :d | d isDead ])
		toDo: #killBoars.
	self askInOrder: BBHuntingUnit toDo: #setTenYearsBagCount.
	self askInOrder: BBPopBoar toDo: #drivenMortality.
	self askInOrder: BBStand toDo: #killBoars.
	self askInOrder: BBPopBoar toDo: #standMortality.
	self askInOrder: BBTrapping toDo: #killBoars.
	self askInOrder: BBPopBoar toDo: #trappingMortality.
	self askInOrder: BBPopBoar toDo: #roadMortality
]

{ #category : 'charts' }
BBModel >> chartBoars [
	"How many boars, in all and in towns?"

	<chart>
	^ CMChart new
		  title: 'Boars';
		  lineX: #currentTimeStep y: #popBoarSize;
		  lineX: #currentTimeStep y: #urbanPopBoarSize;
		  yourself
]

{ #category : 'charts' }
BBModel >> chartDeaths [
	"How many boars do hunts and cars kill?"

	<chart>
	^ CMChart new
		  title: 'Boars killed';
		  lineX: #currentTimeStep y: #bagCount;
		  lineX: #currentTimeStep y: #roadCollision;
		  yourself
]

{ #category : 'charts' }
BBModel >> chartPolicies [
	"What policies do cities take?"

	<chart>
	^ CMChart new
		  title: 'City policies';
		  lineX: #currentTimeStep y: #meanWastePolicyLevel;
		  lineX: #currentTimeStep y: #meanFeedingPolicyLevel;
		  lineX: #currentTimeStep y: #meanNbBrushcuttingCampaigns;
		  yourself
]

{ #category : 'charts' }
BBModel >> chartSatisfaction [
	"How satisfied are residents?"

	<chart>
	^ CMChart new
		  title: 'Satisfaction';
		  lineX: #currentTimeStep y: #meanNeighborhoodAssoSatisfaction;
		  yourself
]

{ #category : 'instance creation' }
BBModel >> computeEvolutionSpeeds: aCover [
	"The yearly change of each fraction between consecutive observed maps (v1 to v4), and after 2018 (v5, the same as v4)"

	| horizonOrder years |
	horizonOrder := #( #ninety #twoThousand #six #twelve #eighteen ).
	years := BBCover coverHorizonYears.
	1 to: 4 do: [ :i |
			| h1 h2 dt speeds |
			h1 := horizonOrder at: i.
			h2 := horizonOrder at: i + 1.
			dt := (years at: h2) - (years at: h1).
			speeds := aCover evolutionSpeed
				          at: (#( #v1 #v2 #v3 #v4 ) at: i)
				          put: Dictionary new.
			BBCover coverTypes do: [ :type |
					speeds at: type put: ((aCover history at: h2) at: type)
						- ((aCover history at: h1) at: type) asFloat / dt ] ].
	aCover evolutionSpeed
		at: #v5
		put: (aCover evolutionSpeed at: #v4) copy
]

{ #category : 'steps' }
BBModel >> coverEvolution: t [
	"Change land cover by the speeds of the period of t, set it to the observed map in 2000, 2006, 2012 and 2018, and take the acorns of the year"

	(self evolutionKeyFor: t) ifNotNil: [ :vKey |
		self plots do: [ :p | p cover applyEvolutionForKey: vKey ] ].
	self updateHorizonsFor: t.
	self plots do: [ :p |
			p currentMainCover: p cover currentMainCover.
			p cover acornAvailability: (BBCover acornSeries at: t) ]
]

{ #category : 'instance creation' }
BBModel >> createAdministrativeTerritories [

	(self
		 createAggregates: BBAdministrativeTerritory
		 fromEntities: self @@ BBCityTerritory
		 attribute: #administrativeName) do: [ :at |
			at components do: [ :ct |
					at name: ct administrativeName.
					ct administrativeTerritory: at.
					ct components do: [ :plot | plot administrativeTerritory: at ] ] ]
]

{ #category : 'instance creation' }
BBModel >> createAggregates: anAggregateClass fromEntities: someEntities attribute: aSelector [
	"One aggregate for each set of contiguous entities with the same value of aSelector, as createAggregates:from:attribute:, but from someEntities only. Aggregates are created, and hold their components, in the order of ids"

	| groups |
	groups := (someEntities groupedBy: aSelector) values flatCollect: [
			          :each |
			          (CMSpatialEntity connectedCellsAmong: each) collect: [
				          :group |
				          group asSortedCollection: [ :a :b | a id <= b id ] ] ].
	^ (groups asSortedCollection: [ :a :b | a first id <= b first id ])
		  collect: [ :each |
		  self createAggregate: anAggregateClass from: each ]
]

{ #category : 'instance creation' }
BBModel >> createCityTerritories [

	| territories |
	territories := self
		               createAggregates: BBCityTerritory
		               fromEntities: self plots
		               attribute: #cityName.
	territories do: [ :ct |
			ct initNeighbourhood.
			ct components do: [ :plot |
					ct name: plot cityName.
					plot cityTerritory: ct.
					ct administrativeName: plot administrativeName ] ]
]

{ #category : 'instance creation' }
BBModel >> createCovers [

	self plots do: [ :each |
			each cover: (BBCover new
					 acornAvailability: (BBCover acornSeries at: 0);
					 yourself) ]
]

{ #category : 'instance creation' }
BBModel >> createCoversFromFile: aFileName at: horizon [

	self createCovers.
	self initCoversData: (self tableNamed: aFileName) at: horizon
]

{ #category : 'init' }
BBModel >> createFarmers: nbAgents forActivity: activity proportion: prop agriProp: agriProp onPlot: p [

	nbAgents timesRepeat: [
			(self newEntity: (self farmerClassFor: activity) locatedAt: p)
				representedSurface: prop * agriProp / nbAgents ]
]

{ #category : 'instance creation' }
BBModel >> createHuntingUnits [

	(self
		 createAggregates: BBHuntingUnit
		 fromEntities: self plots
		 attribute: #huntingUnitName) do: [ :hu |
			hu components do: [ :plot |
					hu name: plot huntingUnitName.
					plot huntingUnit: hu ] ]
]

{ #category : 'instance creation' }
BBModel >> createPlotsFromFile: aFileName [
	"A grid of flat-top hexagons whose odd columns are shifted down, as large as the largest row and column of the table. A cell without a row in the table is not part of the landscape"

	| rows |
	rows := self tableNamed: aFileName.
	self
		createGridNumberOfRows:
		(rows collect: [ :each | (each at: 'rowIndex') asNumber ]) max
		numberOfColumns:
		(rows collect: [ :each | (each at: 'colIndex') asNumber ]) max
		neighbourhood: #flat6OddColumnsDown
		closed: true.
	self cells do: [ :each | each isRemoved: true ].
	self initPlotsData: rows
]

{ #category : 'steps' }
BBModel >> ddtmActions [

	self askInOrder: BBDDTM toDo: #organizeAdministrativeHunt
]

{ #category : 'steps' }
BBModel >> evolutionKeyFor: t [

	t <= 10 ifTrue: [ ^ #v1 ].
	t <= 16 ifTrue: [ ^ #v2 ].
	t <= 22 ifTrue: [ ^ #v3 ].
	t <= 28 ifTrue: [ ^ #v4 ].
	t <= 38 ifTrue: [ ^ #v5 ].
	^ nil
]

{ #category : 'init' }
BBModel >> farmerClassFor: activity [

	^ {
		  (#wine -> BBWine).
		  (#grain -> BBGrain).
		  (#vegetables -> BBVegetable) } asDictionary at: activity
]

{ #category : 'steps' }
BBModel >> horizonTransitions [

	^ Dictionary new
		  at: 10 put: #twoThousand;
		  at: 16 put: #six;
		  at: 22 put: #twelve;
		  at: 28 put: #eighteen;
		  yourself
]

{ #category : 'init' }
BBModel >> initAdministrativeEntities [

	self @@ BBAdministrativeTerritory do: [ :at |
			| entity |
			entity := self newEntity: BBAdministrativeEntity.
			at manager: entity.
			entity managedTerritory: at ]
]

{ #category : 'init' }
BBModel >> initAgents [
	"The people and boars of a landscape. Waste and feeding are computed once the associations exist, since residents who coexist with boars feed them. The DDTM is created before the cities, which know it, and the hunting groups before their federation"

	self initNeighborhoodAsso.
	self initPopBoars.
	self initWasteAndFeeding.
	self @@ BBNeighborhoodAsso do: [ :na |
			na setSatisfaction.
			na updateSatisfactionHistory ].
	self initDDTM.
	self initCities.
	self initAdministrativeEntities.
	self initFarmers.
	self initLocalHuntingGroups.
	self initHuntingFede
]

{ #category : 'init' }
BBModel >> initAgentsExample [
	"The people and boars of the example landscape: 20 boars on the plot with id 5, none elsewhere"

	self initPopBoarsExample.
	self initDDTM.
	self initCities.
	self initAdministrativeEntities.
	self initFarmers.
	self initNeighborhoodAsso.
	self initWasteAndFeeding.
	self @@ BBNeighborhoodAsso do: [ :na |
			na setSatisfaction.
			na updateSatisfactionHistory ].
	self initLocalHuntingGroups.
	self initHuntingFede
]

{ #category : 'instance creation' }
BBModel >> initArcs [
	"The roads, highways and rivers of the edge codes of each plot"

	self plots do: [ :p |
			p edgeN do: [ :char | p createArc: char direction: #N ].
			p edgeNE do: [ :char | p createArc: char direction: #NE ].
			p edgeSE do: [ :char | p createArc: char direction: #SE ].
			p edgeS do: [ :char | p createArc: char direction: #S ].
			p edgeSW do: [ :char | p createArc: char direction: #SW ].
			p edgeNW do: [ :char | p createArc: char direction: #NW ] ].
	self @@ BBArc do: [ :each | each initializePermeability ]
]

{ #category : 'init' }
BBModel >> initCities [

	self @@ BBCityTerritory do: [ :ct |
			| city |
			city := self newEntity: BBCity.
			ct manager: city.
			city managedTerritory: ct.
			city ddtm: (self @@ BBDDTM) first ]
]

{ #category : 'instance creation' }
BBModel >> initCoversData: someRows at: horizon [

	someRows do: [ :row |
			| plot cover |
			plot := self plotForRow: row.
			cover := plot cover.
			self initializeCoverHistory: cover fromData: row.
			self initializeCurrentCover: cover forPlot: plot horizon: horizon.
			self initializeAgricultureFor: cover fromData: row.
			self initializeUrbanVegetationFor: cover fromData: row.
			self computeEvolutionSpeeds: cover ]
]

{ #category : 'init' }
BBModel >> initDDTM [

	self newEntity: BBDDTM
]

{ #category : 'init' }
BBModel >> initExample [
	"Seven plots with 20 boars in the centre: forest, open land and farmland, without arcs"

	<init>
	self initExamplePlots: 'exPlot.csv' covers: 'exCover.csv'
]

{ #category : 'init' }
BBModel >> initExampleForest [
	"The example landscape covered with forest, without arcs"

	<init>
	self initExamplePlots: 'exPlot.csv' covers: 'exCoverForest.csv'
]

{ #category : 'init' }
BBModel >> initExamplePlots: aPlotFile covers: aCoverFile [

	self initSpaceFromPlots: aPlotFile covers: aCoverFile at: #ninety.
	self initAgentsExample
]

{ #category : 'init' }
BBModel >> initExampleRoads [
	"The example landscape with roads on some edges"

	<init>
	self initExamplePlots: 'exPlotRoads.csv' covers: 'exCover.csv'
]

{ #category : 'init' }
BBModel >> initExampleRoadsForest [
	"The example landscape covered with forest, with roads on some edges"

	<init>
	self initExamplePlots: 'exPlotRoads.csv' covers: 'exCoverForest.csv'
]

{ #category : 'init' }
BBModel >> initFarmers [

	self plots do: [ :p | self initFarmersForPlot: p ]
]

{ #category : 'init' }
BBModel >> initFarmersForPlot: p [
	"1 farmer, plus 1 for each half of farmland, shared between the crops of at least 5 % of the farmland, with at least one farmer per crop"

	| agriProp totalFarmers |
	agriProp := p cover currentCover at: #Agri.
	agriProp <= 0 ifTrue: [ ^ self ].
	totalFarmers := self nbFarmersForAgriProp: agriProp.
	#( #wine #grain #vegetables ) do: [ :activity |
			| prop |
			prop := p cover agriComposition at: activity.
			prop >= self minActivityProp ifTrue: [
					self
						createFarmers: ((prop * totalFarmers) rounded max: 1)
						forActivity: activity
						proportion: prop
						agriProp: agriProp
						onPlot: p ] ]
]

{ #category : 'init' }
BBModel >> initHuntingFede [

	(self newEntity: BBHuntingFederation) components:
		self @@ BBLocalHuntingGroup
]

{ #category : 'init' }
BBModel >> initLocalHuntingGroups [

	self @@ BBHuntingUnit do: [ :hu |
			| group |
			group := self newEntity: BBLocalHuntingGroup.
			hu manager: group.
			group managedTerritory: hu ]
]

{ #category : 'init' }
BBModel >> initMtp90 [
	"Montpellier in 1990"

	<init>
	self
		initSpaceFromPlots: 'plotMtpBis.csv'
		covers: 'coverMtpBis.csv'
		at: #ninety.
	self initAgents
]

{ #category : 'init' }
BBModel >> initNeighborhoodAsso [
	"One association on each plot that is more than 30 % town in 2018. Residents of MMM coexist more with boars than others"

	(self plots select: [ :p |
		 ((p cover history at: #eighteen) at: #City) > 0.3 ]) do: [ :p |
			| asso |
			asso := self newEntity: BBNeighborhoodAsso locatedAt: p.
			p administrativeName = 'MMM'
				ifTrue: [
						asso profil at: #ambivalent put: 0.2.
						asso profil at: #worried put: 0.3.
						asso profil at: #coexistence put: 0.5 ]
				ifFalse: [
						asso profil at: #ambivalent put: 0.5.
						asso profil at: #worried put: 0.4.
						asso profil at: #coexistence put: 0.1 ] ]
]

{ #category : 'init' }
BBModel >> initNimes90 [
	"Nimes in 1990. Its cover table has no vegetIndex column yet"

	<init>
	((self tableNamed: 'coverNimes.csv') first includesKey: 'vegetIndex')
		ifFalse: [
				self error:
					'coverNimes.csv has no vegetIndex column, so the urban vegetation of Nimes is unknown' ].
	self
		initSpaceFromPlots: 'plotNimes.csv'
		covers: 'coverNimes.csv'
		at: #ninety.
	self initAgents
]

{ #category : 'instance creation' }
BBModel >> initPlotsData: someRows [

	someRows do: [ :row |
			(self plotForRow: row)
				isRemoved: false;
				natura: (row at: 'natura') = 'true';
				administrativeName: (row at: 'administrativeTerritory');
				cityName: (row at: 'cityTerritory');
				huntingUnitName: (row at: 'huntingUnit');
				placeName: (row at: 'placeName');
				humanPopDensity: (row at: 'humanPopDensity');
				livingStandard: (row at: 'livingStandard');
				edgeN: (row at: 'edgeN');
				edgeNE: (row at: 'edgeNE');
				edgeSE: (row at: 'edgeSE');
				edgeS: (row at: 'edgeS');
				edgeSW: (row at: 'edgeSW');
				edgeNW: (row at: 'edgeNW') ]
]

{ #category : 'init' }
BBModel >> initPopBoars [
	"No boars on a plot that is mainly town, or next to one; elsewhere 2 % of the capacity of its forest and 1 % of that of its open land"

	self plots do: [ :p |
			| popBoar urban |
			popBoar := self newEntity: BBPopBoar locatedAt: p.
			urban := (p neighbours copyWith: p) anySatisfy: [ :each |
					         each currentMainCover = #City or: [
						         each currentMainCover = #IndusZone ] ].
			popBoar boars: (urban
					 ifTrue: [ 0 ]
					 ifFalse: [ p cover historicalBoarSuitability * BBCover k ]).
			popBoar previousSize: popBoar boars.
			p popBoar: popBoar ]
]

{ #category : 'init' }
BBModel >> initPopBoarsExample [

	self plots do: [ :p |
			| popBoar |
			popBoar := self newEntity: BBPopBoar locatedAt: p.
			popBoar boars: (p id = 5
					 ifTrue: [ 20 ]
					 ifFalse: [ 0 ]).
			popBoar previousSize: popBoar boars.
			p popBoar: popBoar ]
]

{ #category : 'init' }
BBModel >> initSpaceFromPlots: aPlotFile covers: aCoverFile at: horizon [
	"The plots, their covers in the year of horizon, the territories and the arcs"

	self createPlotsFromFile: aPlotFile.
	self createCoversFromFile: aCoverFile at: horizon.
	self createCityTerritories.
	self createAdministrativeTerritories.
	self createHuntingUnits.
	self initArcs
]

{ #category : 'init' }
BBModel >> initWasteAndFeeding [

	self plots do: [ :p |
			p initWasteAccessibility: p initialWasteAccessibility.
			p wasteAccessibility: p initWasteAccessibility.
			p initFeedingIntensity: p initialFeedingIntensity.
			p feedingIntensity: p initFeedingIntensity ]
]

{ #category : 'instance creation' }
BBModel >> initializeAgricultureFor: cover fromData: aRow [

	cover agriComposition: (Dictionary new
			 at: #wine put: (self numberIn: aRow at: 'wine');
			 at: #grain put: (self numberIn: aRow at: 'grain');
			 at: #vegetables put: (self numberIn: aRow at: 'vegetable');
			 yourself)
]

{ #category : 'instance creation' }
BBModel >> initializeCoverHistory: cover fromData: aRow [

	BBCover coverHorizons do: [ :each |
			| fractions |
			fractions := cover history at: each key put: Dictionary new.
			BBCover coverTypes do: [ :type |
					fractions
						at: type
						put: (self numberIn: aRow at: 'cover' , type , '_' , each value) ] ]
]

{ #category : 'instance creation' }
BBModel >> initializeCurrentCover: cover forPlot: plot horizon: horizon [

	cover currentCover: (cover history at: horizon) copy.
	plot currentMainCover: (cover mainCoverFor: horizon)
]

{ #category : 'instance creation' }
BBModel >> initializeUrbanVegetationFor: cover fromData: aRow [

	cover initVegetIndex: (self numberIn: aRow at: 'vegetIndex').
	cover vegetIndex: cover initVegetIndex
]

{ #category : 'steps' }
BBModel >> localHuntingGroupsActions: t [

	self askInOrder: BBLocalHuntingGroup toDo: [ :lhg |
			lhg huntingCapacity: lhg managedTerritory potentialPlotsHunt size.
			lhg updateDrivenHuntsAt: t ]
]

{ #category : 'init' }
BBModel >> maxFarmersPerPlot [

	^ 3
]

{ #category : 'probes' }
BBModel >> meanFeedingPolicyLevel [

	<probe>
	^ self meanOfCities: #feedingPolicy
]

{ #category : 'probes' }
BBModel >> meanNbBrushcuttingCampaigns [

	<probe>
	^ self meanOfCities: #nbBrushcuttingCampaigns
]

{ #category : 'probes' }
BBModel >> meanNeighborhoodAssoSatisfaction [

	<probe>
	| assos |
	assos := self @@ BBNeighborhoodAsso.
	assos isEmpty ifTrue: [ ^ 0 ].
	^ (assos inject: 0 into: [ :sum :a | sum + a satisfaction ])
	  / assos size
]

{ #category : 'probes' }
BBModel >> meanOfCities: aSelector [

	| cities |
	cities := self @@ BBCity.
	cities isEmpty ifTrue: [ ^ 0 ].
	^ (cities inject: 0 into: [ :sum :c | sum + (c perform: aSelector) ])
	  / cities size
]

{ #category : 'probes' }
BBModel >> meanR [
	"The mean growth rate of the plots where boars can grow"

	<probe>
	| rs |
	rs := (self plots collect: [ :p | p cover growthPotential ]) select: [
		      :r | r > 0 ].
	rs isEmpty ifTrue: [ ^ 0 ].
	^ (rs inject: 0 into: [ :sum :r | sum + r ]) / rs size
]

{ #category : 'probes' }
BBModel >> meanWastePolicyLevel [

	<probe>
	^ self meanOfCities: #wastePolicy
]

{ #category : 'init' }
BBModel >> minActivityProp [

	^ 0.05
]

{ #category : 'probes' }
BBModel >> montferrierPopBoarSize [

	<probe>
	^ self popBoarSizeOfPlotsWithIds: #( 131 132 156 )
]

{ #category : 'probes' }
BBModel >> mossonPopBoarSize [

	<probe>
	^ self popBoarSizeOfPlotsWithIds: #( 203 226 227 )
]

{ #category : 'probes' }
BBModel >> nbDriven [

	<probe>
	^ (self @@ BBDriven) size
]

{ #category : 'init' }
BBModel >> nbFarmersForAgriProp: agriProp [

	^ 1 + (agriProp * (self maxFarmersPerPlot - 1)) floor
]

{ #category : 'instance creation' }
BBModel >> numberIn: aRow at: aColumnName [
	"A number of a cover table, written with a decimal comma. An empty field is 0"

	| text |
	text := aRow at: aColumnName.
	text isEmpty ifTrue: [ ^ 0 ].
	^ (text copyReplaceAll: ',' with: '.') asNumber
]

{ #category : 'perspectives' }
BBModel >> perspectiveBoarChange [

	<perspective>
	^ (self perspectiveOnPlots: #aspectEPopBoarSizeChange:)
		  name: 'Change of boars';
		  yourself
]

{ #category : 'perspectives' }
BBModel >> perspectiveBoars [

	<perspective>
	^ (self perspectiveOnPlots: #aspectDPopBoar:)
		  name: 'Boars';
		  yourself
]

{ #category : 'perspectives' }
BBModel >> perspectiveHabitat [

	<perspective>
	^ (self perspectiveOnPlots: #aspectFSaturation:)
		  name: 'Saturation';
		  yourself
]

{ #category : 'perspectives' }
BBModel >> perspectiveHunting [
	"The boars, with the driven hunts, stands and traps of the year in the colour of their organizer"

	<perspective>
	^ (self perspectiveOnPlots: #aspectDPopBoar:)
		  show: BBRegulation as: #aspectOrganizer:;
		  name: 'Hunting';
		  yourself
]

{ #category : 'perspectives' }
BBModel >> perspectiveLandCover [

	<perspective>
	^ (self perspectiveOnPlots: #aspectACover:)
		  name: 'Land cover';
		  yourself
]

{ #category : 'perspectives' }
BBModel >> perspectiveOnPlots: anAspectSelector [
	"Show the plots with an aspect, and hide the people and the boar populations who live on them"

	^ CMPerspective new
		  show: BBPlot as: anAspectSelector;
		  hide: BBPopBoar;
		  hide: BBFarmer;
		  hide: BBNeighborhoodAsso;
		  hide: BBRegulation;
		  hide: BBDDTMRegulation;
		  hide: BBCityTerritory;
		  hide: BBHuntingUnit;
		  hide: BBAdministrativeTerritory;
		  yourself
]

{ #category : 'perspectives' }
BBModel >> perspectiveTowns [
	"The urban boars, with the satisfaction of each association"

	<perspective>
	^ (self perspectiveOnPlots: #aspectDPopBoarCity:)
		  show: BBNeighborhoodAsso;
		  name: 'Urban boars';
		  yourself
]

{ #category : 'instance creation' }
BBModel >> plotForRow: aRow [

	^ self
		  cellAt: (aRow at: 'rowIndex') asNumber
		  at: (aRow at: 'colIndex') asNumber
]

{ #category : 'instance creation' }
BBModel >> plots [
	"The plots of the landscape, without the cells of the grid that are not part of it"

	^ self cells reject: [ :each | each isRemoved ]
]

{ #category : 'steps' }
BBModel >> popBoarDensityMovement [

	self popBoarMovement: #density
]

{ #category : 'steps' }
BBModel >> popBoarHuntingMovement [

	self popBoarMovement: #hunting
]

{ #category : 'steps' }
BBModel >> popBoarMovement: pressure [
	"All populations compute where their boars go from the same state, then all apply the flows"

	self askInOrder: BBPopBoar toDo: [ :pb |
			pb
				nbArriving: 0;
				nbLeaving: 0 ].
	self askInOrder: BBPopBoar toDo: [ :pb | pb repartition: pressure ].
	self askInOrder: BBPopBoar toDo: #dispersion
]

{ #category : 'probes' }
BBModel >> popBoarSize [

	<probe>
	^ self @@ BBPopBoar inject: 0 into: [ :sum :pb | sum + pb boars ]
]

{ #category : 'probes' }
BBModel >> popBoarSizeOfPlotsWithIds: someIds [

	^ (self plots select: [ :p | someIds includes: p id ])
		  inject: 0
		  into: [ :sum :p | sum + p popBoarSize ]
]

{ #category : 'steps' }
BBModel >> popBoarsGrowth [

	self askInOrder: BBPopBoar toDo: #updatePreviousSize.
	self askInOrder: BBPopBoar toDo: #growth
]

{ #category : 'steps' }
BBModel >> removeLastYearRegulations [
	"Remove the traps, stands, driven hunts and marks of the State services of last year, and reset the collisions and the requests of cities. The driven hunts of hunting groups stay"

	self @@ BBTrapping do: [ :each | each die ].
	self @@ BBDriven do: [ :each |
		(each organizer isKindOf: BBLocalHuntingGroup) ifFalse: [ each die ] ].
	self @@ BBStand do: [ :each | each die ].
	self @@ BBDDTMRegulation do: [ :each | each die ].
	self @@ BBRoad do: [ :r | r collision: 0 ].
	self @@ BBDDTM do: [ :ddtm | ddtm cityRequest: OrderedCollection new ]
]

{ #category : 'probes' }
BBModel >> roadCollision [
	"The boars killed by cars this year"

	<probe>
	^ self @@ BBRoad inject: 0 into: [ :sum :r | sum + r collision ]
]

{ #category : 'steps' }
BBModel >> setCoversToHorizon: horizonKey [

	self plots do: [ :p |
		p cover currentCover: (p cover history at: horizonKey) copy ]
]

{ #category : 'control' }
BBModel >> stepEvolutionFrom90 [
	"One year, from 1991 (time step 1) to 2028 (time step 38)"

	<control>
	| t |
	t := self currentTimeStep.
	t > 38 ifTrue: [
			self error:
				'The acorn series ends in 2028: the model cannot go beyond time step 38' ].
	self removeLastYearRegulations.
	self coverEvolution: t.
	self popBoarsGrowth.
	self popBoarDensityMovement.
	self askInOrder: BBNeighborhoodAsso toDo: [ :nA |
			nA setSatisfaction.
			nA updateSatisfactionHistory ].
	t > 28 ifTrue: [
			self applyCityPolicies.
			self askInOrder: BBCity toDo: #requestHuntDDTM.
			self ddtmActions ].
	activeDrivens := self @@ BBDriven.
	self localHuntingGroupsActions: t.
	self boarMortality.
	self popBoarHuntingMovement
]

{ #category : 'control' }
BBModel >> stepExample [
	"One year of the example landscape: growth, dispersal and deaths, with constant land cover and acorns"

	<control>
	self @@ BBRoad do: [ :r | r collision: 0 ].
	self popBoarsGrowth.
	self popBoarDensityMovement.
	activeDrivens := self @@ BBDriven.
	self boarMortality.
	self popBoarHuntingMovement
]

{ #category : 'instance creation' }
BBModel >> tableNamed: aFileName [
	"The rows of a table of my data folder, separated by semicolons, as Dictionaries from column names to texts"

	| lines columnNames |
	lines := (self folder / 'data' / aFileName) contents lines reject: [
		         :each | each isEmpty ].
	columnNames := lines first splitOn: $;.
	^ lines allButFirst collect: [ :line |
			  (columnNames
				   with: (line splitOn: $;)
				   collect: [ :name :text | name -> text ]) asDictionary ]
]

{ #category : 'probes' }
BBModel >> totalK [

	<probe>
	^ self plots
		  inject: 0
		  into: [ :sum :p | sum + p cover carryingCapacity ]
]

{ #category : 'steps' }
BBModel >> updateHorizonsFor: t [

	self horizonTransitions
		at: t
		ifPresent: [ :horizon | self setCoversToHorizon: horizon ]
]

{ #category : 'probes' }
BBModel >> urbanPopBoarSize [
	"The boars living in the towns of all plots, in proportion to the capacity towns add to each plot"

	<probe>
	^ self plots inject: 0 into: [ :sum :p |
			  | potential |
			  potential := p cover habitatPotential.
			  potential > 0
				  ifTrue: [
						  sum + (p popBoarSize
						   *
						   (p cover
							    valueFor: #K
							    base: (p cover relativeKFor: #City)
							    cover: #City) / potential) ]
				  ifFalse: [ sum ] ]
]

{ #category : 'probes' }
BBModel >> urbanPopBoarSizeCorrected [
	"The urban boars per unit of town surface"

	<probe>
	| cityArea |
	cityArea := self plots
		            inject: 0
		            into: [ :sum :p |
		            sum + (p cover currentCover at: #City) ].
	cityArea = 0 ifTrue: [ ^ 0 ].
	^ self urbanPopBoarSize / cityArea
]
