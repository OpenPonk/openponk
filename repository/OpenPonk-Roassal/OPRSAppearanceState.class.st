"
Per-shape transient appearance composer stored as a property on a rendered shape. Captures pure base fill and stroke attributes before applying prioritized overlay layers, composes overlays deterministically on top of base appearance, updates borders in-place without detaching border references, and supports re-entrant base appearance updates.
"
Class {
	#name : 'OPRSAppearanceState',
	#superclass : 'Object',
	#instVars : [
		'shape',
		'layers',
		'nextSequence',
		'hasCapturedBase',
		'baseFillColor',
		'baseHasBorder',
		'baseBorderColor',
		'baseBorderWidth',
		'baseBorderDashArray',
		'baseLineColor',
		'baseLineWidth',
		'baseUpdateDepth'
	],
	#category : 'OpenPonk-Roassal-Interactions',
	#package : 'OpenPonk-Roassal',
	#tag : 'Interactions'
}

{ #category : 'instance creation' }
OPRSAppearanceState class >> forShape: aShape [

	^ aShape propertyAt: self ifAbsentPut: [
			  self new
				  shape: aShape;
				  yourself ]
]

{ #category : 'instance creation' }
OPRSAppearanceState class >> forShape: aShape ifPresent: aBlock [

	aShape ifNil: [ ^ self ].
	aShape propertyAt: self ifPresent: aBlock
]

{ #category : 'constants' }
OPRSAppearanceState class >> selectionLayerKey [

	^ #selection
]

{ #category : 'constants' }
OPRSAppearanceState class >> selectionPriority [

	^ 500
]

{ #category : 'private' }
OPRSAppearanceState >> applyActiveLayers [

	| sortedLayers |
	sortedLayers := layers sorted: [ :first :second | first precedes: second ].
	shape isLine
		ifTrue: [ self applyLineLayers: sortedLayers ]
		ifFalse: [ self applyNodeLayers: sortedLayers ].
	shape signalUpdate
]

{ #category : 'private' }
OPRSAppearanceState >> applyCurrentAppearance [

	baseUpdateDepth > 0 ifTrue: [ ^ self ].
	layers isEmpty ifTrue: [
			hasCapturedBase ifTrue: [
					self restoreBaseAppearance.
					hasCapturedBase := false.
					shape signalUpdate ].
			^ self ].
	self applyActiveLayers
]

{ #category : 'private' }
OPRSAppearanceState >> applyLineColor: aColor width: aWidth [

	aColor ifNotNil: [ shape color = aColor ifFalse: [ shape color: aColor ] ].
	aWidth ifNotNil: [ (shape hasBorder not or: [ shape border width ~= aWidth ]) ifTrue: [ shape width: aWidth ] ]
]

{ #category : 'private' }
OPRSAppearanceState >> applyLineLayers: sortedLayers [

	| effectiveColor effectiveWidth |
	effectiveColor := baseLineColor.
	effectiveWidth := baseLineWidth.
	sortedLayers do: [ :eachLayer |
			(eachLayer resolvedStrokeColorFor: shape) ifNotNil: [ :strokeColor | effectiveColor := strokeColor ].
			eachLayer strokeWidth ifNotNil: [ :strokeWidth | effectiveWidth := strokeWidth ] ].
	self applyLineColor: effectiveColor width: effectiveWidth
]

{ #category : 'private' }
OPRSAppearanceState >> applyNodeBorderColor: aColor width: aWidth dashArray: aDashArrayOrNil [

	| targetBorder |
	shape border ifNil: [ shape withBorder ].
	targetBorder := shape border.
	targetBorder color = aColor ifFalse: [ targetBorder color: aColor ].
	aWidth ifNotNil: [ targetBorder width = aWidth ifFalse: [ targetBorder width: aWidth ] ].
	targetBorder dashArray = aDashArrayOrNil ifFalse: [
		aDashArrayOrNil ifNil: [ targetBorder style: nil ] ifNotNil: [ targetBorder dashArray: aDashArrayOrNil copy ] ].
	shape resetBBox.
	shape invalidate
]

{ #category : 'private' }
OPRSAppearanceState >> applyNodeFill: aFillColor hasBorder: aBoolean borderColor: aBorderColor borderWidth: aBorderWidth [

	shape color = aFillColor ifFalse: [ shape color: aFillColor ].
	aBoolean
		ifTrue: [
			self
				applyNodeBorderColor: (aBorderColor ifNil: [ Color black ])
				width: (aBorderWidth ifNil: [ 1 ])
				dashArray: baseBorderDashArray ]
		ifFalse: [ shape hasBorder ifTrue: [ shape noBorder ] ]
]

{ #category : 'private' }
OPRSAppearanceState >> applyNodeLayers: sortedLayers [

	| effectiveFill effectiveHasBorder effectiveBorderColor effectiveBorderWidth |
	effectiveFill := baseFillColor.
	effectiveHasBorder := baseHasBorder.
	effectiveBorderColor := baseBorderColor.
	effectiveBorderWidth := baseBorderWidth.
	sortedLayers do: [ :eachLayer |
			(eachLayer resolvedFillColorFor: shape) ifNotNil: [ :fillColor | effectiveFill := fillColor ].
			(eachLayer resolvedStrokeColorFor: shape) ifNotNil: [ :strokeColor |
					effectiveHasBorder := true.
					effectiveBorderColor := strokeColor ].
			eachLayer strokeWidth ifNotNil: [ :strokeWidth |
					effectiveHasBorder := true.
					effectiveBorderWidth := strokeWidth ] ].
	self
		applyNodeFill: effectiveFill
		hasBorder: effectiveHasBorder
		borderColor: effectiveBorderColor
		borderWidth: effectiveBorderWidth
]

{ #category : 'private' }
OPRSAppearanceState >> captureBaseAppearance [

	shape isLine
		ifTrue: [
				baseLineColor := shape color.
				baseLineWidth := shape hasBorder
					                 ifTrue: [ shape border width ]
					                 ifFalse: [ 1 ] ]
		ifFalse: [
				baseFillColor := shape color.
				baseHasBorder := shape hasBorder.
				baseHasBorder
					ifTrue: [
							baseBorderColor := shape borderColor.
							baseBorderWidth := shape border width.
							baseBorderDashArray := shape border dashArray ifNotNil: [ :dashes | dashes copy ] ]
					ifFalse: [
							baseBorderColor := nil.
							baseBorderWidth := nil.
							baseBorderDashArray := nil ] ].
	hasCapturedBase := true
]

{ #category : 'layers' }
OPRSAppearanceState >> clearFillOfLayerKey: aKey [

	layers detect: [ :eachLayer | eachLayer key = aKey ] ifFound: [ :layer |
			layer fillColor: nil.
			layer isEmpty ifTrue: [ layers remove: layer ifAbsent: [ ] ].
			self applyCurrentAppearance ]
]

{ #category : 'layers' }
OPRSAppearanceState >> clearStrokeOfLayerKey: aKey [

	layers detect: [ :eachLayer | eachLayer key = aKey ] ifFound: [ :layer |
			layer
				strokeColor: nil;
				strokeWidth: nil.
			layer isEmpty ifTrue: [ layers remove: layer ifAbsent: [ ] ].
			self applyCurrentAppearance ]
]

{ #category : 'private' }
OPRSAppearanceState >> ensureBaseCaptured [

	(hasCapturedBase or: [ baseUpdateDepth > 0 ]) ifFalse: [ self captureBaseAppearance ]
]

{ #category : 'private' }
OPRSAppearanceState >> ensureLayerKey: aKey priority: aPriority [

	^ layers
		  detect: [ :eachLayer | eachLayer key = aKey ]
		  ifFound: [ :existingLayer |
				  existingLayer priority: aPriority.
				  existingLayer ]
		  ifNone: [
				  | newLayer |
				  newLayer := OPRSAppearanceLayer key: aKey priority: aPriority.
				  layers add: newLayer.
				  newLayer ]
]

{ #category : 'accessing' }
OPRSAppearanceState >> hasActiveLayers [

	^ layers isNotEmpty
]

{ #category : 'initialization' }
OPRSAppearanceState >> initialize [

	super initialize.
	layers := OrderedCollection new.
	nextSequence := 0.
	hasCapturedBase := false.
	baseUpdateDepth := 0
]

{ #category : 'accessing' }
OPRSAppearanceState >> layers [

	^ layers
]

{ #category : 'layers' }
OPRSAppearanceState >> recompute [

	(hasCapturedBase and: [ baseUpdateDepth = 0 and: [ layers isNotEmpty ] ]) ifTrue: [ self applyActiveLayers ]
]

{ #category : 'layers' }
OPRSAppearanceState >> removeLayerKey: aKey [

	layers detect: [ :eachLayer | eachLayer key = aKey ] ifFound: [ :layer |
			layers remove: layer ifAbsent: [ ].
			self applyCurrentAppearance ]
]

{ #category : 'private' }
OPRSAppearanceState >> restoreBaseAppearance [

	shape isLine
		ifTrue: [ self applyLineColor: baseLineColor width: baseLineWidth ]
		ifFalse: [
				shape color = baseFillColor ifFalse: [ shape color: baseFillColor ].
				baseHasBorder
					ifTrue: [ self applyNodeBorderColor: baseBorderColor width: baseBorderWidth dashArray: baseBorderDashArray ]
					ifFalse: [ shape hasBorder ifTrue: [ shape noBorder ] ] ]
]

{ #category : 'layers' }
OPRSAppearanceState >> setFillOfLayerKey: aKey priority: aPriority color: aColorOrBlock [

	| layer |
	self ensureBaseCaptured.
	layer := self ensureLayerKey: aKey priority: aPriority.
	layer
		fillColor: aColorOrBlock;
		sequence: (nextSequence := nextSequence + 1).
	self applyCurrentAppearance
]

{ #category : 'layers' }
OPRSAppearanceState >> setStrokeOfLayerKey: aKey priority: aPriority color: aColorOrBlock width: aWidthOrNil [

	| layer |
	self ensureBaseCaptured.
	layer := self ensureLayerKey: aKey priority: aPriority.
	layer
		strokeColor: aColorOrBlock;
		sequence: (nextSequence := nextSequence + 1).
	aWidthOrNil ifNotNil: [ :width | layer strokeWidth: width ].
	self applyCurrentAppearance
]

{ #category : 'accessing' }
OPRSAppearanceState >> shape [

	^ shape
]

{ #category : 'accessing' }
OPRSAppearanceState >> shape: aRoassalShape [

	shape := aRoassalShape
]

{ #category : 'updating' }
OPRSAppearanceState >> withBaseAppearanceUpdateDo: aBlock [

	| wasCapturing |
	wasCapturing := baseUpdateDepth = 0 and: [ hasCapturedBase ].
	wasCapturing ifTrue: [ self restoreBaseAppearance ].
	baseUpdateDepth := baseUpdateDepth + 1.
	^ [ aBlock value ] ensure: [
			  baseUpdateDepth := baseUpdateDepth - 1.
			  baseUpdateDepth = 0 ifTrue: [
					  layers isEmpty
						  ifTrue: [ hasCapturedBase := false ]
						  ifFalse: [
								  self captureBaseAppearance.
								  self applyActiveLayers ] ] ]
]
