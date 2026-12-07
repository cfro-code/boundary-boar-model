"
I am the land cover of a plot: the fraction of the plot covered by each of eight types, from 1990 to 2028. From it I compute the carrying capacity and the growth rate of the boars of the plot.

## Responsibility:

- Know the observed fractions of 1990, 2000, 2006, 2012 and 2018, the current fractions, and their yearly change between observations, extrapolated after 2018.
- Know the urban vegetation of my plot (`vegetIndex`), the shares of crops in its farmland, the brush-cutting it underwent, and the acorn mast of the year.
- Compute the habitat quality (for K) and potential (for r) of my plot, as the sum over cover types of fraction × reference value × modifiers.

## Collaborators:

- `BBPlot`: my plot, which gives the modifiers of people: waste accessibility, feeding intensity, grain feeding and fences.
- `BBModel`: makes me evolve each year, and resets me to the observed map at 2000, 2006, 2012 and 2018.
- `BBPopBoar` and `BBCity` ask me for K and r, and cities project them with overrides of their policies.

## Public API and Key Messages

- `carryingCapacity` (K) and `growthPotential` (r).
- `carryingCapacityWithOverrides:` and `growthPotentialWithOverrides:`, with a Dictionary that replaces some modifiers or `vegetIndex`.
- `valueFor:base:cover:` gives the part of one cover type in K (`#K`) or r (`#r`).
- `applyEvolutionForKey:`, `currentMainCover`, `mainCoverFor:`.

```
cover := BBCover new.
cover currentCover: (BBCover coverTypes collect: [ :each | each -> 0 ]) asDictionary.
cover currentCover at: #Forest put: 1.
cover vegetIndex: 0; acornAvailability: 0.5.
cover carryingCapacity. """"33.75""""
cover growthPotential. """"0.5""""
```

## Internal Representation

- `currentCover` and each entry of `history`: Dictionaries from cover type (`#City`, `#IndusZone`, `#OpenLand`, `#Forest`, `#Agri`, `#Wetland`, `#Sea`, `#BurntArea`) to fractions.
- `history`: from horizon (`#ninety`, `#twoThousand`, `#six`, `#twelve`, `#eighteen`) to fractions.
- `evolutionSpeed`: from period (`#v1` … `#v5`) to the yearly change of each type.
- `agriComposition`: from crop (`#wine`, `#grain`, `#vegetables`) to share.
- Class side: `r` and `k`, the reference growth rate and carrying capacity; `kRefByCover` and `rRefByCover`, the reference values of each type; `modifiersByCover`, the modifiers of each type; `modifiersValuesByParameter`, the weight of each modifier for `#K` and `#r`; `maxAcornUrbanReduction`; `acornSeries`, the mast of each time step.

### Implementation Points

The class-side values are set by `BBCover class>>initialize`.
"
Class {
	#name : 'BBCover',
	#superclass : 'Object',
	#instVars : [
		'plot',
		'currentCover',
		'history',
		'evolutionSpeed',
		'agriComposition',
		'brushcuttingYear',
		'nbOfBrushcutting',
		'vegetIndex',
		'initVegetIndex',
		'acornAvailability'
	],
	#classInstVars : [
		'r',
		'k',
		'maxAcornUrbanReduction',
		'kRefByCover',
		'rRefByCover',
		'modifiersByCover',
		'modifiersValuesByParameter',
		'acornSeries'
	],
	#category : 'BoundaryBoar-Model',
	#package : 'BoundaryBoar-Model'
}

{ #category : 'accessing' }
BBCover class >> acornSeries [

	^ acornSeries
]

{ #category : 'accessing' }
BBCover class >> coverHorizonYears [

	^ Dictionary new
		  at: #ninety put: 1990;
		  at: #twoThousand put: 2000;
		  at: #six put: 2006;
		  at: #twelve put: 2012;
		  at: #eighteen put: 2018;
		  yourself
]

{ #category : 'accessing' }
BBCover class >> coverHorizons [
	"The observed maps, with the suffix of their columns in the cover table"

	^ OrderedCollection new
		  add: #ninety -> '90';
		  add: #twoThousand -> '00';
		  add: #six -> '06';
		  add: #twelve -> '12';
		  add: #eighteen -> '18';
		  yourself
]

{ #category : 'accessing' }
BBCover class >> coverTypes [

	^ #( #City #IndusZone #OpenLand #Forest #Agri #Wetland #Sea #BurntArea )
]

{ #category : 'class initialization' }
BBCover class >> initialize [

	r := 0.4.
	k := 20.
	self initializeKRefByCover.
	self initializeRRefByCover.
	self initializeModifiersByCover.
	self initializeModifierValuesByParameter.
	self initializeAcornSeries.
	self initializeMaxAcornUrbanReduction
]

{ #category : 'class initialization' }
BBCover class >> initializeAcornSeries [
	"The acorn mast of each time step, from 1990 (0) to 2028 (38)"

	acornSeries := Dictionary new.
	#( 0.5 0.6 0.4 0.5 0.6 0.5 0.7 0.5 0.4 0.5 0.6 0.4 0.8 0.5 0.3 0.7
	   0.9 0.4 0.5 0.8 0.3 0.9 0.4 0.6 1.0 0.2 0.8 0.3 0.5 0.9 0.2 0.8
	   0.3 1.0 0.2 0.9 0.4 0.2 1.0 ) withIndexDo: [ :mast :index |
		acornSeries at: index - 1 put: mast ]
]

{ #category : 'class initialization' }
BBCover class >> initializeKRefByCover [

	kRefByCover := Dictionary new.
	kRefByCover at: #Forest put: 1.5.
	kRefByCover at: #OpenLand put: 0.8.
	kRefByCover at: #Agri put: 0.4.
	kRefByCover at: #Wetland put: 0.5.
	kRefByCover at: #BurntArea put: 0.
	kRefByCover at: #Sea put: 0.
	kRefByCover at: #City put: 0.2.
	kRefByCover at: #IndusZone put: 0.1
]

{ #category : 'class initialization' }
BBCover class >> initializeMaxAcornUrbanReduction [

	maxAcornUrbanReduction := 0.7
]

{ #category : 'class initialization' }
BBCover class >> initializeModifierValuesByParameter [

	| kDict rDict |
	modifiersValuesByParameter := Dictionary new.
	kDict := Dictionary new.
	kDict at: #acornAvailability put: 0.25.
	kDict at: #grainFeedingIntensity put: 0.25.
	kDict at: #wasteAccessibility put: 0.25.
	kDict at: #feedingIntensity put: 0.25.
	kDict at: #fenceIntensity put: -1.
	rDict := Dictionary new.
	rDict at: #acornAvailability put: 0.5.
	rDict at: #grainFeedingIntensity put: 0.5.
	rDict at: #wasteAccessibility put: 0.5.
	rDict at: #feedingIntensity put: 0.5.
	rDict at: #fenceIntensity put: -1.
	modifiersValuesByParameter at: #K put: kDict.
	modifiersValuesByParameter at: #r put: rDict
]

{ #category : 'class initialization' }
BBCover class >> initializeModifiersByCover [

	modifiersByCover := Dictionary new.
	modifiersByCover
		at: #City
		put: #( #wasteAccessibility #feedingIntensity ).
	modifiersByCover at: #IndusZone put: #( #wasteAccessibility ).
	modifiersByCover
		at: #OpenLand
		put: #( #acornAvailability #grainFeedingIntensity ).
	modifiersByCover
		at: #Forest
		put: #( #acornAvailability #grainFeedingIntensity ).
	modifiersByCover
		at: #Agri
		put: #( #acornAvailability #grainFeedingIntensity
		   #fenceIntensity ).
	modifiersByCover
		at: #Wetland
		put: #( #acornAvailability #grainFeedingIntensity ).
	modifiersByCover at: #Sea put: #(  ).
	modifiersByCover at: #BurntArea put: #(  )
]

{ #category : 'class initialization' }
BBCover class >> initializeRRefByCover [

	rRefByCover := Dictionary new.
	rRefByCover at: #Forest put: 1.
	rRefByCover at: #OpenLand put: 0.9.
	rRefByCover at: #Agri put: 0.9.
	rRefByCover at: #Wetland put: 0.8.
	rRefByCover at: #BurntArea put: 0.2.
	rRefByCover at: #Sea put: 0.
	rRefByCover at: #City put: 0.7.
	rRefByCover at: #IndusZone put: 0.5
]

{ #category : 'accessing' }
BBCover class >> k [
	"The number of boars that a plot whose habitat quality is 1 can hold"

	^ k
]

{ #category : 'accessing' }
BBCover class >> k: aNumber [

	k := aNumber
]

{ #category : 'accessing' }
BBCover class >> kRefByCover [

	^ kRefByCover
]

{ #category : 'accessing' }
BBCover class >> maxAcornUrbanReduction [
	"How much less boars use towns in a year of full acorn mast"

	^ maxAcornUrbanReduction
]

{ #category : 'accessing' }
BBCover class >> maxAcornUrbanReduction: aNumber [

	maxAcornUrbanReduction := aNumber
]

{ #category : 'accessing' }
BBCover class >> modifierValueFor: parameterSymbol modifier: modifierSymbol [
	"The weight of a modifier in K (#K) or r (#r)"

	^ (modifiersValuesByParameter at: parameterSymbol)
		  at: modifierSymbol
		  ifAbsent: [ 0 ]
]

{ #category : 'accessing' }
BBCover class >> modifiersByCover [

	^ modifiersByCover
]

{ #category : 'accessing' }
BBCover class >> modifiersForCover: coverSymbol [

	^ modifiersByCover at: coverSymbol ifAbsent: [ #(  ) ]
]

{ #category : 'accessing' }
BBCover class >> modifiersValuesByParameter [

	^ modifiersValuesByParameter
]

{ #category : 'accessing' }
BBCover class >> r [
	"The yearly growth rate of the boars of a plot whose habitat potential is 1"

	^ r
]

{ #category : 'accessing' }
BBCover class >> r: aNumber [

	r := aNumber
]

{ #category : 'accessing' }
BBCover class >> rRefByCover [

	^ rRefByCover
]

{ #category : 'accessing' }
BBCover >> acornAvailability [

	^ acornAvailability
]

{ #category : 'accessing' }
BBCover >> acornAvailability: aNumber [

	acornAvailability := aNumber
]

{ #category : 'accessing' }
BBCover >> agriComposition [

	^ agriComposition
]

{ #category : 'accessing' }
BBCover >> agriComposition: aDictionary [

	agriComposition := aDictionary
]

{ #category : 'land cover' }
BBCover >> applyEvolutionForKey: vKey [
	"Change each fraction by its yearly speed of the period vKey, between 0 and 1. If the fractions then sum to more than 1, the types that grow give the excess back, in proportion to their speed"

	| speedDict newValues total |
	speedDict := evolutionSpeed at: vKey.
	newValues := Dictionary new.
	self class coverTypes do: [ :name |
			newValues
				at: name
				put:
				(((currentCover at: name) + (speedDict at: name) max: 0) min: 1) ].
	total := newValues values
		         inject: 0
		         into: [ :sum :value | sum + value ].
	total > 1 ifTrue: [
			| excess increasingTypes totalIncrease |
			excess := total - 1.
			increasingTypes := self class coverTypes select: [ :name |
				                   (speedDict at: name) > 0 ].
			totalIncrease := increasingTypes
				                 inject: 0
				                 into: [ :sum :name | sum + (speedDict at: name) ].
			increasingTypes do: [ :name |
					newValues at: name put: (newValues at: name)
						- (excess * ((speedDict at: name) / totalIncrease)) ] ].
	self class coverTypes do: [ :name |
		currentCover at: name put: (newValues at: name) ]
]

{ #category : 'accessing' }
BBCover >> brushcuttingYear [

	^ brushcuttingYear
]

{ #category : 'accessing' }
BBCover >> brushcuttingYear: aTimeStep [

	brushcuttingYear := aTimeStep
]

{ #category : 'habitat' }
BBCover >> carryingCapacity [
	"K: the number of boars my plot can hold"

	^ self carryingCapacityWithOverrides: self noOverrides
]

{ #category : 'habitat' }
BBCover >> carryingCapacityWithOverrides: overrides [
	"K if some modifiers, or vegetIndex, had the values of overrides"

	^ self class k * (self habitatQualityWithOverrides: overrides)
]

{ #category : 'accessing' }
BBCover >> currentCover [

	^ currentCover
]

{ #category : 'accessing' }
BBCover >> currentCover: aDictionary [

	currentCover := aDictionary
]

{ #category : 'land cover' }
BBCover >> currentMainCover [
	"The cover type with the largest fraction now"

	^ self mainCoverOf: currentCover
]

{ #category : 'accessing' }
BBCover >> evolutionSpeed [

	^ evolutionSpeed
]

{ #category : 'accessing' }
BBCover >> evolutionSpeed: aDictionary [

	evolutionSpeed := aDictionary
]

{ #category : 'habitat' }
BBCover >> growthPotential [
	"r: the yearly growth rate of the boars of my plot"

	^ self growthPotentialWithOverrides: self noOverrides
]

{ #category : 'habitat' }
BBCover >> growthPotentialWithOverrides: overrides [
	"r if some modifiers had the values of overrides"

	^ self class r * (self habitatPotentialWithOverrides: overrides)
]

{ #category : 'habitat' }
BBCover >> habitatPotential [

	^ self habitatPotentialWithOverrides: self noOverrides
]

{ #category : 'habitat' }
BBCover >> habitatPotentialWithOverrides: overrides [
	"The sum over cover types of their parts in r, relative to r"

	^ currentCover keys inject: 0 into: [ :total :coverSymbol |
			  total + (self
				   valueFor: #r
				   base: (self relativeRFor: coverSymbol)
				   cover: coverSymbol
				   overrides: overrides) ]
]

{ #category : 'habitat' }
BBCover >> habitatQuality [

	^ self habitatQualityWithOverrides: self noOverrides
]

{ #category : 'habitat' }
BBCover >> habitatQualityWithOverrides: overrides [
	"The sum over cover types of their parts in K, relative to k"

	^ currentCover keys inject: 0 into: [ :total :coverSymbol |
			  total + (self
				   valueFor: #K
				   base: (self relativeKFor: coverSymbol overrides: overrides)
				   cover: coverSymbol
				   overrides: overrides) ]
]

{ #category : 'land cover' }
BBCover >> historicalBoarSuitability [
	"The density of boars of my plot in 1990, relative to k: 2 % of the capacity of forest and 1 % of that of open land"

	^ (currentCover at: #Forest) * (self class kRefByCover at: #Forest)
	  * 0.02
	  +
		  ((currentCover at: #OpenLand)
		   * (self class kRefByCover at: #OpenLand) * 0.01)
]

{ #category : 'accessing' }
BBCover >> history [

	^ history
]

{ #category : 'accessing' }
BBCover >> history: aDictionary [

	history := aDictionary
]

{ #category : 'accessing' }
BBCover >> initVegetIndex [

	^ initVegetIndex
]

{ #category : 'accessing' }
BBCover >> initVegetIndex: aNumber [

	initVegetIndex := aNumber
]

{ #category : 'initialization' }
BBCover >> initialize [

	super initialize.
	history := Dictionary new.
	evolutionSpeed := Dictionary new.
	agriComposition := Dictionary new.
	nbOfBrushcutting := 0
]

{ #category : 'land cover' }
BBCover >> mainCoverFor: horizonKey [
	"The cover type with the largest fraction in an observed map"

	^ self mainCoverOf: (history at: horizonKey)
]

{ #category : 'land cover' }
BBCover >> mainCoverOf: fractions [
	"The first type of coverTypes with the largest fraction"

	| maxKey maxValue |
	self class coverTypes do: [ :each |
			| value |
			value := fractions at: each.
			(maxValue isNil or: [ value > maxValue ]) ifTrue: [
					maxValue := value.
					maxKey := each ] ].
	^ maxKey
]

{ #category : 'accessing' }
BBCover >> nbOfBrushcutting [

	^ nbOfBrushcutting
]

{ #category : 'accessing' }
BBCover >> nbOfBrushcutting: anInteger [

	nbOfBrushcutting := anInteger
]

{ #category : 'habitat' }
BBCover >> noOverrides [

	^ Dictionary new
]

{ #category : 'accessing' }
BBCover >> plot [

	^ plot
]

{ #category : 'accessing' }
BBCover >> plot: aPlot [

	plot := aPlot
]

{ #category : 'habitat' }
BBCover >> relativeKCityOrIndus: coverSymbol [

	^ self relativeKCityOrIndus: coverSymbol overrides: self noOverrides
]

{ #category : 'habitat' }
BBCover >> relativeKCityOrIndus: coverSymbol overrides: overrides [

	^ (self class kRefByCover at: coverSymbol)
	  * (overrides at: #vegetIndex ifAbsent: [ vegetIndex ])
]

{ #category : 'habitat' }
BBCover >> relativeKFor: coverSymbol [

	^ self relativeKFor: coverSymbol overrides: self noOverrides
]

{ #category : 'habitat' }
BBCover >> relativeKFor: coverSymbol overrides: overrides [
	"The reference value of a cover type in K: none where it is absent, and in proportion to the urban vegetation for towns"

	(currentCover at: coverSymbol ifAbsent: [ 0 ]) <= 0 ifTrue: [ ^ 0 ].
	(coverSymbol = #City or: [ coverSymbol = #IndusZone ]) ifTrue: [
		^ self relativeKCityOrIndus: coverSymbol overrides: overrides ].
	^ self class kRefByCover at: coverSymbol
]

{ #category : 'habitat' }
BBCover >> relativeRFor: coverSymbol [
	"The reference value of a cover type in r, none where it is absent"

	(currentCover at: coverSymbol ifAbsent: [ 0 ]) <= 0 ifTrue: [ ^ 0 ].
	^ self class rRefByCover at: coverSymbol
]

{ #category : 'habitat' }
BBCover >> valueFor: parameterSymbol base: baseValue cover: coverSymbol [

	^ self
		  valueFor: parameterSymbol
		  base: baseValue
		  cover: coverSymbol
		  overrides: self noOverrides
]

{ #category : 'habitat' }
BBCover >> valueFor: parameterSymbol base: baseValue cover: coverSymbol overrides: overrides [
	"The part of a cover type in K (#K) or r (#r): its fraction times its reference value, times 1 + the weighted value of each of its modifiers, each term between -1 and 1. A modifier is the acorn mast, which I know, or a value of my plot, unless overrides gives it"

	| modifier |
	modifier := 1.
	(self class modifiersForCover: coverSymbol) do: [ :selector |
			| value term |
			value := overrides at: selector ifAbsent: [
					         selector = #acornAvailability
						         ifTrue: [ acornAvailability ]
						         ifFalse: [ plot perform: selector ] ].
			term := (value
			         *
			         (self class
				          modifierValueFor: parameterSymbol
				          modifier: selector) max: -1) min: 1.
			modifier := modifier * (1 + term) ].
	^ (currentCover at: coverSymbol) * baseValue * modifier
]

{ #category : 'accessing' }
BBCover >> vegetIndex [

	^ vegetIndex
]

{ #category : 'accessing' }
BBCover >> vegetIndex: aNumber [

	vegetIndex := aNumber
]
