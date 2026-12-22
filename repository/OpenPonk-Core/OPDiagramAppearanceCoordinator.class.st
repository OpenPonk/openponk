"
Diagram-scoped coordinator managing layered transient fill and stroke highlights keyed by model element. Composes independent highlighter layers onto rendered shapes via shape appearance states, re-applies active layers when elements render, and supports temporary suspension during diagram export.
"
Class {
	#name : 'OPDiagramAppearanceCoordinator',
	#superclass : 'Object',
	#instVars : [
		'diagramController',
		'entriesByLayer',
		'fallbackControllers',
		'nextSequence',
		'suspendDepth'
	],
	#category : 'OpenPonk-Core-Controllers',
	#package : 'OpenPonk-Core',
	#tag : 'Controllers'
}

{ #category : 'instance creation' }
OPDiagramAppearanceCoordinator class >> on: aDiagramController [

	^ self new
		  diagramController: aDiagramController;
		  yourself
]

{ #category : 'private' }
OPDiagramAppearanceCoordinator >> applyActiveLayersForTarget: aTarget toShape: aShape [

	| matchingLayers |
	matchingLayers := OrderedCollection new.
	entriesByLayer valuesDo: [ :targetDict | targetDict at: aTarget ifPresent: [ :layer | matchingLayers add: layer ] ].
	matchingLayers ifEmpty: [ ^ self ].
	(matchingLayers sorted: [ :first :second | first precedes: second ]) do: [ :eachLayer |
		self pushLayer: eachLayer toShape: aShape ]
]

{ #category : 'lifecycle' }
OPDiagramAppearanceCoordinator >> applyToController: aController [

	| shape target |
	self isSuspended ifTrue: [ ^ self ].
	shape := self renderedShapeForController: aController ifAbsent: [ ^ self ].
	target := aController model ifNil: [ ^ self ].
	fallbackControllers removeKey: target ifAbsent: [ ].
	OPRSTheme use: self diagramTheme during: [ self applyActiveLayersForTarget: target toShape: shape ]
]

{ #category : 'highlighting' }
OPDiagramAppearanceCoordinator >> clearFillOfTarget: aTarget layerKey: aLayerKey [

	| layerDict layer |
	layerDict := entriesByLayer at: aLayerKey ifAbsent: [ ^ self ].
	layer := layerDict at: aTarget ifAbsent: [ ^ self ].
	self isSuspended ifFalse: [
			self renderedShapeForTarget: aTarget ifPresent: [ :shape |
					OPRSTheme
						use: self diagramTheme
						during: [ OPRSAppearanceState forShape: shape ifPresent: [ :state | state clearFillOfLayerKey: aLayerKey ] ] ] ].
	layer fillColor: nil.
	layer isEmpty ifFalse: [ ^ self ].
	layerDict removeKey: aTarget ifAbsent: [ ].
	self pruneEmptyLayer: aLayerKey target: aTarget
]

{ #category : 'highlighting' }
OPDiagramAppearanceCoordinator >> clearLayerKey: aLayerKey [

	(self targetsForLayerKey: aLayerKey) do: [ :eachTarget | self removeTarget: eachTarget layerKey: aLayerKey ]
]

{ #category : 'highlighting' }
OPDiagramAppearanceCoordinator >> clearStrokeOfTarget: aTarget layerKey: aLayerKey [

	| layerDict layer |
	layerDict := entriesByLayer at: aLayerKey ifAbsent: [ ^ self ].
	layer := layerDict at: aTarget ifAbsent: [ ^ self ].
	self isSuspended ifFalse: [
			self renderedShapeForTarget: aTarget ifPresent: [ :shape |
					OPRSTheme
						use: self diagramTheme
						during: [ OPRSAppearanceState forShape: shape ifPresent: [ :state | state clearStrokeOfLayerKey: aLayerKey ] ] ] ].
	layer
		strokeColor: nil;
		strokeWidth: nil.
	layer isEmpty ifFalse: [ ^ self ].
	layerDict removeKey: aTarget ifAbsent: [ ].
	self pruneEmptyLayer: aLayerKey target: aTarget
]

{ #category : 'private' }
OPDiagramAppearanceCoordinator >> detachAllLayersFromShapes [

	OPRSTheme use: self diagramTheme during: [
			entriesByLayer keysAndValuesDo: [ :layerKey :targetDict |
					targetDict keysDo: [ :eachTarget |
							self
								renderedShapeForTarget: eachTarget
								ifPresent: [ :shape | OPRSAppearanceState forShape: shape ifPresent: [ :state | state removeLayerKey: layerKey ] ] ] ] ]
]

{ #category : 'accessing' }
OPDiagramAppearanceCoordinator >> diagramController [

	^ diagramController
]

{ #category : 'accessing' }
OPDiagramAppearanceCoordinator >> diagramController: aDiagramController [

	diagramController := aDiagramController
]

{ #category : 'accessing' }
OPDiagramAppearanceCoordinator >> diagramTheme [

	diagramController ifNotNil: [ :controller | controller diagramElement ifExists: [ :diagram | ^ diagram diagramTheme ] ].
	^ OPDiagramTheme current
]

{ #category : 'private' }
OPDiagramAppearanceCoordinator >> ensureLayerForTarget: aTarget layerKey: aLayerKey priority: aPriority [

	| layerDict layer |
	layerDict := entriesByLayer at: aLayerKey ifAbsentPut: [ IdentityDictionary new ].
	layer := layerDict at: aTarget ifAbsentPut: [ OPRSAppearanceLayer key: aLayerKey priority: aPriority ].
	layer priority: aPriority.
	^ layer
]

{ #category : 'accessing' }
OPDiagramAppearanceCoordinator >> hasEntriesForLayerKey: aLayerKey [

	^ (entriesByLayer at: aLayerKey ifAbsent: [ ^ false ]) isNotEmpty
]

{ #category : 'initialization' }
OPDiagramAppearanceCoordinator >> initialize [

	super initialize.
	entriesByLayer := IdentityDictionary new.
	fallbackControllers := IdentityDictionary new.
	nextSequence := 0.
	suspendDepth := 0
]

{ #category : 'accessing' }
OPDiagramAppearanceCoordinator >> isSuspended [

	^ suspendDepth > 0
]

{ #category : 'testing' }
OPDiagramAppearanceCoordinator >> isTargetRendered: aTarget [

	self renderedShapeForTarget: aTarget ifPresent: [ :shape | ^ true ].
	^ false
]

{ #category : 'private' }
OPDiagramAppearanceCoordinator >> isValidTarget: aTarget [

	aTarget ifNil: [ ^ false ].
	diagramController ifNil: [ ^ false ].
	^ aTarget ~~ diagramController model
]

{ #category : 'private' }
OPDiagramAppearanceCoordinator >> pruneEmptyLayer: aLayerKey target: aTarget [

	entriesByLayer
		at: aLayerKey
		ifPresent: [ :layerDict | layerDict isEmpty ifTrue: [ entriesByLayer removeKey: aLayerKey ifAbsent: [ ] ] ].
	(entriesByLayer values anySatisfy: [ :layerDict | layerDict includesKey: aTarget ]) ifFalse: [
		fallbackControllers removeKey: aTarget ifAbsent: [ ] ]
]

{ #category : 'private' }
OPDiagramAppearanceCoordinator >> pruneUnrenderedFallbacks [

	fallbackControllers keys copy do: [ :eachTarget |
			| controller |
			controller := fallbackControllers at: eachTarget.
			(self renderedShapeForController: controller ifAbsent: [ nil ]) ifNil: [
					fallbackControllers removeKey: eachTarget ifAbsent: [ ].
					entriesByLayer keys copy do: [ :layerKey |
							| layerDict |
							layerDict := entriesByLayer at: layerKey.
							layerDict removeKey: eachTarget ifAbsent: [ ].
							layerDict isEmpty ifTrue: [ entriesByLayer removeKey: layerKey ifAbsent: [ ] ] ] ] ]
]

{ #category : 'private' }
OPDiagramAppearanceCoordinator >> pushFillOfLayer: aLayer toShape: aShape [

	OPRSTheme
		use: self diagramTheme
		during: [
		(OPRSAppearanceState forShape: aShape) setFillOfLayerKey: aLayer key priority: aLayer priority color: aLayer fillColor ]
]

{ #category : 'private' }
OPDiagramAppearanceCoordinator >> pushLayer: aLayer toShape: aShape [

	| state |
	state := OPRSAppearanceState forShape: aShape.
	aLayer hasFill ifTrue: [ state setFillOfLayerKey: aLayer key priority: aLayer priority color: aLayer fillColor ].
	aLayer hasStroke ifTrue: [
			state
				setStrokeOfLayerKey: aLayer key
				priority: aLayer priority
				color: aLayer strokeColor
				width: aLayer strokeWidth ]
]

{ #category : 'private' }
OPDiagramAppearanceCoordinator >> pushStrokeOfLayer: aLayer toShape: aShape [

	OPRSTheme use: self diagramTheme during: [
			(OPRSAppearanceState forShape: aShape)
				setStrokeOfLayerKey: aLayer key
				priority: aLayer priority
				color: aLayer strokeColor
				width: aLayer strokeWidth ]
]

{ #category : 'private' }
OPDiagramAppearanceCoordinator >> reattachAllLayersToShapes [

	| targets |
	targets := IdentitySet new.
	entriesByLayer valuesDo: [ :targetDict | targets addAll: targetDict keys ].
	OPRSTheme use: self diagramTheme during: [
			targets do: [ :eachTarget |
				self renderedShapeForTarget: eachTarget ifPresent: [ :shape | self applyActiveLayersForTarget: eachTarget toShape: shape ] ] ]
]

{ #category : 'lifecycle' }
OPDiagramAppearanceCoordinator >> refreshAfterThemeChange [

	| targets |
	self pruneUnrenderedFallbacks.
	self isSuspended ifTrue: [ ^ self ].
	targets := IdentitySet new.
	entriesByLayer valuesDo: [ :targetDict | targets addAll: targetDict keys ].
	OPRSTheme use: self diagramTheme during: [
			targets do: [ :eachTarget |
					self
						renderedShapeForTarget: eachTarget
						ifPresent: [ :shape | OPRSAppearanceState forShape: shape ifPresent: [ :state | state recompute ] ] ] ]
]

{ #category : 'highlighting' }
OPDiagramAppearanceCoordinator >> registerFallbackController: aController forTarget: aTarget [

	(diagramController isNotNil and: [ (diagramController controllerForModel: aTarget ifNone: [ nil ]) isNil ]) ifTrue: [
		fallbackControllers at: aTarget put: aController ]
]

{ #category : 'highlighting' }
OPDiagramAppearanceCoordinator >> removeTarget: aTarget layerKey: aLayerKey [

	| layerDict |
	layerDict := entriesByLayer at: aLayerKey ifAbsent: [ ^ self ].
	(layerDict includesKey: aTarget) ifFalse: [ ^ self ].
	self isSuspended ifFalse: [
			self renderedShapeForTarget: aTarget ifPresent: [ :shape |
					OPRSTheme
						use: self diagramTheme
						during: [ OPRSAppearanceState forShape: shape ifPresent: [ :state | state removeLayerKey: aLayerKey ] ] ] ].
	layerDict removeKey: aTarget ifAbsent: [ ].
	self pruneEmptyLayer: aLayerKey target: aTarget
]

{ #category : 'private' }
OPDiagramAppearanceCoordinator >> renderedShapeForController: aController ifAbsent: aBlock [

	| shape |
	aController ifNil: [ ^ aBlock value ].
	aController == diagramController ifTrue: [ ^ aBlock value ].
	aController diagramElement exists ifFalse: [ ^ aBlock value ].
	shape := aController roassalShape.
	(shape isNotNil and: [ shape isShape ]) ifFalse: [ ^ aBlock value ].
	^ shape
]

{ #category : 'private' }
OPDiagramAppearanceCoordinator >> renderedShapeForTarget: aTarget ifPresent: aBlock [

	| controller shape |
	diagramController ifNil: [ ^ self ].
	controller := diagramController controllerForModel: aTarget ifNone: [ fallbackControllers at: aTarget ifAbsent: [ nil ] ].
	shape := self renderedShapeForController: controller ifAbsent: [ ^ self ].
	aBlock value: shape
]

{ #category : 'highlighting' }
OPDiagramAppearanceCoordinator >> setFillOfTarget: aTarget forHighlighter: aHighlighter color: aColorOrBlock [

	| layer |
	(self isValidTarget: aTarget) ifFalse: [ ^ self ].
	layer := self ensureLayerForTarget: aTarget layerKey: aHighlighter layerKey priority: aHighlighter priority.
	layer
		fillColor: aColorOrBlock;
		sequence: (nextSequence := nextSequence + 1).
	self isSuspended ifTrue: [ ^ self ].
	self renderedShapeForTarget: aTarget ifPresent: [ :shape | self pushFillOfLayer: layer toShape: shape ]
]

{ #category : 'highlighting' }
OPDiagramAppearanceCoordinator >> setStrokeOfTarget: aTarget forHighlighter: aHighlighter color: aColorOrBlock width: aWidthOrNil [

	| layer |
	(self isValidTarget: aTarget) ifFalse: [ ^ self ].
	layer := self ensureLayerForTarget: aTarget layerKey: aHighlighter layerKey priority: aHighlighter priority.
	layer
		strokeColor: aColorOrBlock;
		sequence: (nextSequence := nextSequence + 1).
	aWidthOrNil ifNotNil: [ :width | layer strokeWidth: width ].
	self isSuspended ifTrue: [ ^ self ].
	self renderedShapeForTarget: aTarget ifPresent: [ :shape | self pushStrokeOfLayer: layer toShape: shape ]
]

{ #category : 'lifecycle' }
OPDiagramAppearanceCoordinator >> suspendDuring: aBlock [

	suspendDepth := suspendDepth + 1.
	suspendDepth = 1 ifTrue: [ self detachAllLayersFromShapes ].
	^ [ aBlock value ] ensure: [
			  suspendDepth := suspendDepth - 1.
			  suspendDepth = 0 ifTrue: [ self reattachAllLayersToShapes ] ]
]

{ #category : 'accessing' }
OPDiagramAppearanceCoordinator >> targetsForLayerKey: aLayerKey [

	^ (entriesByLayer at: aLayerKey ifAbsent: [ ^ #(  ) ]) keys copy
]
