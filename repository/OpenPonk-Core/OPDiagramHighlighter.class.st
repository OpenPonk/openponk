"
Layer-scoped facade for applying transient fill, stroke, and timed flash highlights on a diagram without mutating persistent styles. Delegates model-keyed layered state to the diagram controller's appearance coordinator so independent features, themes, styles, and canvas selection compose cleanly.
"
Class {
	#name : 'OPDiagramHighlighter',
	#superclass : 'Object',
	#instVars : [
		'diagramController',
		'flashProcesses',
		'uiDispatcher',
		'layerKey',
		'priority',
		'activeBatchTargets'
	],
	#category : 'OpenPonk-Core-Controllers',
	#package : 'OpenPonk-Core',
	#tag : 'Controllers'
}

{ #category : 'constants' }
OPDiagramHighlighter class >> defaultPriority [

	^ 200
]

{ #category : 'instance creation' }
OPDiagramHighlighter class >> on: aDiagramController [

	^ self on: aDiagramController priority: self defaultPriority
]

{ #category : 'instance creation' }
OPDiagramHighlighter class >> on: aDiagramController layer: aLayerKey priority: anInteger [

	^ self new
		  layerKey: aLayerKey;
		  priority: anInteger;
		  diagramController: aDiagramController;
		  yourself
]

{ #category : 'instance creation' }
OPDiagramHighlighter class >> on: aDiagramController priority: anInteger [

	^ self new
		  priority: anInteger;
		  diagramController: aDiagramController;
		  yourself
]

{ #category : 'constants' }
OPDiagramHighlighter class >> simulationAnimationPriority [

	^ 350
]

{ #category : 'constants' }
OPDiagramHighlighter class >> simulationStatePriority [

	^ 300
]

{ #category : 'constants' }
OPDiagramHighlighter class >> validationSelectionPriority [

	^ 150
]

{ #category : 'constants' }
OPDiagramHighlighter class >> validationSeverityPriority [

	^ 100
]

{ #category : 'highlighting' }
OPDiagramHighlighter >> clearAll [

	flashProcesses values copy do: [ :eachProcess | eachProcess ~~ Processor activeProcess ifTrue: [ eachProcess terminate ] ].
	flashProcesses removeAll.
	self coordinator ifNotNil: [ :activeCoordinator | activeCoordinator clearLayerKey: layerKey ]
]

{ #category : 'accessing' }
OPDiagramHighlighter >> coordinator [

	^ diagramController ifNotNil: [ :controller | controller appearanceCoordinator ]
]

{ #category : 'accessing' }
OPDiagramHighlighter >> diagramController [

	^ diagramController
]

{ #category : 'accessing' }
OPDiagramHighlighter >> diagramController: aDiagramController [

	diagramController := aDiagramController
]

{ #category : 'accessing' }
OPDiagramHighlighter >> diagramTheme [

	diagramController ifNotNil: [ :controller | controller diagramElement ifExists: [ :diagram | ^ diagram diagramTheme ] ].
	^ OPDiagramTheme current
]

{ #category : 'private' }
OPDiagramHighlighter >> finishFlashRestoreFor: aTarget process: aProcess [

	aTarget ifNil: [ ^ self ].
	(flashProcesses at: aTarget ifAbsent: [ nil ]) == aProcess ifFalse: [ ^ self ].
	flashProcesses removeKey: aTarget ifAbsent: [ ].
	self coordinator ifNotNil: [ :activeCoordinator | activeCoordinator clearFillOfTarget: aTarget layerKey: layerKey ]
]

{ #category : 'highlighting' }
OPDiagramHighlighter >> flashFillOfController: aController color: aColor duration: aDuration [

	| target |
	target := self resolvedTargetForController: aController.
	target ifNil: [ ^ self ].
	self flashFillOfTarget: target color: aColor duration: aDuration
]

{ #category : 'highlighting' }
OPDiagramHighlighter >> flashFillOfModel: aModel color: aColor duration: aDuration [

	| activeCoordinator |
	activeCoordinator := self coordinator ifNil: [ ^ self ].
	(activeCoordinator isTargetRendered: aModel) ifFalse: [ ^ self ].
	self flashFillOfTarget: aModel color: aColor duration: aDuration
]

{ #category : 'private' }
OPDiagramHighlighter >> flashFillOfTarget: aTarget color: aColor duration: aDuration [

	self terminateFlashProcessFor: aTarget.
	self coordinator setFillOfTarget: aTarget forHighlighter: self color: (self wrapColorForTheme: aColor).
	self scheduleFlashRestoreFor: aTarget duration: aDuration
]

{ #category : 'highlighting' }
OPDiagramHighlighter >> highlightFillOfController: aController color: aColor [

	| target |
	target := self resolvedTargetForController: aController.
	target ifNil: [ ^ self ].
	self highlightFillOfTarget: target color: aColor
]

{ #category : 'highlighting' }
OPDiagramHighlighter >> highlightFillOfModel: aModel color: aColor [

	self highlightFillOfTarget: aModel color: aColor
]

{ #category : 'private' }
OPDiagramHighlighter >> highlightFillOfTarget: aTarget color: aColor [

	| activeCoordinator |
	activeCoordinator := self coordinator ifNil: [ ^ self ].
	(activeCoordinator isValidTarget: aTarget) ifFalse: [ ^ self ].
	self recordBatchTarget: aTarget.
	self terminateFlashProcessFor: aTarget.
	activeCoordinator setFillOfTarget: aTarget forHighlighter: self color: (self wrapColorForTheme: aColor)
]

{ #category : 'highlighting' }
OPDiagramHighlighter >> highlightStrokeOfController: aController color: aColor [

	self highlightStrokeOfController: aController color: aColor width: nil
]

{ #category : 'highlighting' }
OPDiagramHighlighter >> highlightStrokeOfController: aController color: aColor width: aWidthOrNil [

	| target |
	target := self resolvedTargetForController: aController.
	target ifNil: [ ^ self ].
	self highlightStrokeOfTarget: target color: aColor width: aWidthOrNil
]

{ #category : 'highlighting' }
OPDiagramHighlighter >> highlightStrokeOfModel: aModel color: aColor [

	self highlightStrokeOfModel: aModel color: aColor width: nil
]

{ #category : 'highlighting' }
OPDiagramHighlighter >> highlightStrokeOfModel: aModel color: aColor width: aWidthOrNil [

	self highlightStrokeOfTarget: aModel color: aColor width: aWidthOrNil
]

{ #category : 'private' }
OPDiagramHighlighter >> highlightStrokeOfTarget: aTarget color: aColor width: aWidthOrNil [

	| activeCoordinator |
	activeCoordinator := self coordinator ifNil: [ ^ self ].
	(activeCoordinator isValidTarget: aTarget) ifFalse: [ ^ self ].
	self recordBatchTarget: aTarget.
	activeCoordinator
		setStrokeOfTarget: aTarget
		forHighlighter: self
		color: (self wrapColorForTheme: aColor)
		width: aWidthOrNil
]

{ #category : 'initialization' }
OPDiagramHighlighter >> initialize [

	super initialize.
	layerKey := self.
	priority := self class defaultPriority.
	flashProcesses := IdentityDictionary new.
	uiDispatcher := [ :aBlock | UIManager default defer: aBlock ]
]

{ #category : 'accessing' }
OPDiagramHighlighter >> layerKey [

	^ layerKey
]

{ #category : 'accessing' }
OPDiagramHighlighter >> layerKey: aKey [

	layerKey := aKey
]

{ #category : 'accessing' }
OPDiagramHighlighter >> priority [

	^ priority
]

{ #category : 'accessing' }
OPDiagramHighlighter >> priority: anInteger [

	priority := anInteger
]

{ #category : 'private' }
OPDiagramHighlighter >> recordBatchTarget: aTarget [

	activeBatchTargets ifNotNil: [ :batch | batch add: aTarget ]
]

{ #category : 'highlighting' }
OPDiagramHighlighter >> refreshAfterThemeChange [

	self coordinator ifNotNil: [ :activeCoordinator | activeCoordinator refreshAfterThemeChange ]
]

{ #category : 'highlighting' }
OPDiagramHighlighter >> replaceHighlightsDuring: aBlock [

	| activeCoordinator previouslyHighlighted |
	activeCoordinator := self coordinator.
	previouslyHighlighted := activeCoordinator ifNil: [ #(  ) ] ifNotNil: [ activeCoordinator targetsForLayerKey: layerKey ].
	activeBatchTargets := IdentitySet new.
	[ aBlock value ] ensure: [
			| touchedTargets |
			touchedTargets := activeBatchTargets.
			activeBatchTargets := nil.
			previouslyHighlighted
				reject: [ :eachTarget | touchedTargets includes: eachTarget ]
				thenDo: [ :eachTarget | self restoreTarget: eachTarget ] ]
]

{ #category : 'private' }
OPDiagramHighlighter >> resolvedTargetForController: aController [

	| activeCoordinator target |
	activeCoordinator := self coordinator ifNil: [ ^ nil ].
	(activeCoordinator renderedShapeForController: aController ifAbsent: [ nil ]) ifNil: [ ^ nil ].
	target := aController model ifNil: [ aController ].
	activeCoordinator registerFallbackController: aController forTarget: target.
	^ target
]

{ #category : 'highlighting' }
OPDiagramHighlighter >> restoreController: aController [

	self restoreTarget: (self targetKeyForController: aController)
]

{ #category : 'highlighting' }
OPDiagramHighlighter >> restoreFillOfController: aController [

	self restoreFillOfTarget: (self targetKeyForController: aController)
]

{ #category : 'highlighting' }
OPDiagramHighlighter >> restoreFillOfModel: aModel [

	self restoreFillOfTarget: aModel
]

{ #category : 'private' }
OPDiagramHighlighter >> restoreFillOfTarget: aTarget [

	aTarget ifNil: [ ^ self ].
	self terminateFlashProcessFor: aTarget.
	self coordinator ifNotNil: [ :activeCoordinator | activeCoordinator clearFillOfTarget: aTarget layerKey: layerKey ]
]

{ #category : 'highlighting' }
OPDiagramHighlighter >> restoreModel: aModel [

	self restoreTarget: aModel
]

{ #category : 'highlighting' }
OPDiagramHighlighter >> restoreStrokeOfController: aController [

	self restoreStrokeOfTarget: (self targetKeyForController: aController)
]

{ #category : 'highlighting' }
OPDiagramHighlighter >> restoreStrokeOfModel: aModel [

	self restoreStrokeOfTarget: aModel
]

{ #category : 'private' }
OPDiagramHighlighter >> restoreStrokeOfTarget: aTarget [

	aTarget ifNil: [ ^ self ].
	self coordinator ifNotNil: [ :activeCoordinator | activeCoordinator clearStrokeOfTarget: aTarget layerKey: layerKey ]
]

{ #category : 'private' }
OPDiagramHighlighter >> restoreTarget: aTarget [

	aTarget ifNil: [ ^ self ].
	self terminateFlashProcessFor: aTarget.
	self coordinator ifNotNil: [ :activeCoordinator | activeCoordinator removeTarget: aTarget layerKey: layerKey ]
]

{ #category : 'private' }
OPDiagramHighlighter >> scheduleFlashRestoreFor: aTarget duration: aDuration [

	| timerProcess |
	timerProcess := [
		                | currentProcess |
		                currentProcess := Processor activeProcess.
		                aDuration wait.
		                self uiDispatcher value: [ self finishFlashRestoreFor: aTarget process: currentProcess ] ] newProcess.
	flashProcesses at: aTarget put: timerProcess.
	timerProcess resume
]

{ #category : 'private' }
OPDiagramHighlighter >> targetKeyForController: aController [

	aController ifNil: [ ^ nil ].
	^ aController model ifNil: [ aController ]
]

{ #category : 'private' }
OPDiagramHighlighter >> terminateFlashProcessFor: aTarget [

	(flashProcesses removeKey: aTarget ifAbsent: [ nil ]) ifNotNil: [ :existingProcess |
		existingProcess ~~ Processor activeProcess ifTrue: [ existingProcess terminate ] ]
]

{ #category : 'accessing' }
OPDiagramHighlighter >> uiDispatcher [

	^ uiDispatcher
]

{ #category : 'accessing' }
OPDiagramHighlighter >> uiDispatcher: aBlock [

	uiDispatcher := aBlock
]

{ #category : 'private' }
OPDiagramHighlighter >> wrapColorForTheme: aColorOrBlock [

	aColorOrBlock isBlock ifFalse: [ ^ aColorOrBlock ].
	^ [ :shape | aColorOrBlock cull: self diagramTheme ]
]
