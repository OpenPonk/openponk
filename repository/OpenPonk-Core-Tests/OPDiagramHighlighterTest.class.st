"
Unit tests verifying fill, stroke, batch replacement, timed flash, and lossless restoration in OPDiagramHighlighter.
"
Class {
	#name : 'OPDiagramHighlighterTest',
	#superclass : 'TestCase',
	#instVars : [
		'rootModel',
		'firstElement',
		'secondElement',
		'relationElement',
		'diagramController',
		'highlighter'
	],
	#category : 'OpenPonk-Core-Tests-Controllers',
	#package : 'OpenPonk-Core-Tests',
	#tag : 'Controllers'
}

{ #category : 'running' }
OPDiagramHighlighterTest >> setUp [

	super setUp.
	OPPluginRegistry setDefault: (OPPluginRegistry new
			 add: OPTestPlugin new;
			 yourself).
	self
		setUpModel;
		setUpDiagramController.
	highlighter := OPDiagramHighlighter on: diagramController.
	highlighter uiDispatcher: [ :aBlock | aBlock value ]
]

{ #category : 'running' }
OPDiagramHighlighterTest >> setUpDiagramController [

	| project diagram projectController |
	project := OPProject named: 'Highlighter Test'.
	project addModel: rootModel.
	diagram := OPOpenPonkDiagram forModelElement: rootModel.
	project addDiagram: diagram.
	projectController := OPProjectController forProject: project.
	diagramController := OPTestDiagramController new.
	projectController addDiagramController: diagramController.
	diagramController
		canvasPresenter: OPHeadlessCanvasPresenter new;
		diagramElement: diagram;
		model: rootModel
]

{ #category : 'running' }
OPDiagramHighlighterTest >> setUpModel [

	rootModel := OPTestContainerModel new.
	rootModel instVarNamed: #uuid put: UUID new.
	firstElement := OPTestEntityModel new.
	firstElement instVarNamed: #uuid put: UUID new.
	secondElement := OPTestEntityModel new.
	secondElement instVarNamed: #uuid put: UUID new.
	relationElement := OPTestRelationModel new
		                   source: firstElement;
		                   target: secondElement;
		                   yourself.
	relationElement instVarNamed: #uuid put: UUID new.
	rootModel
		add: firstElement;
		add: secondElement;
		add: relationElement
]

{ #category : 'running' }
OPDiagramHighlighterTest >> tearDown [

	highlighter ifNotNil: [ highlighter clearAll ].
	OPPluginRegistry resetDefault.
	highlighter := nil.
	diagramController := nil.
	relationElement := nil.
	secondElement := nil.
	firstElement := nil.
	rootModel := nil.
	super tearDown
]

{ #category : 'tests' }
OPDiagramHighlighterTest >> testDualHighlightersComposeAndRevealRemainingLayerInEitherCloseOrder [

	| firstController firstShape validationHighlighter simulationHighlighter searchHighlighter originalBorderColor |
	firstController := diagramController showInDiagramModel: firstElement.
	firstShape := firstController roassalShape.
	firstShape borderColor: Color black.
	firstShape borderWidth: 1.
	originalBorderColor := firstShape borderColor.

	validationHighlighter := OPDiagramHighlighter
		                         on: diagramController
		                         layer: #validation
		                         priority: OPDiagramHighlighter validationSeverityPriority.
	searchHighlighter := OPDiagramHighlighter on: diagramController priority: OPDiagramHighlighter defaultPriority.
	simulationHighlighter := OPDiagramHighlighter
		                         on: diagramController
		                         layer: #simulation
		                         priority: OPDiagramHighlighter simulationStatePriority.

	validationHighlighter highlightStrokeOfModel: firstElement color: Color red.
	self assert: firstShape borderColor equals: Color red.

	searchHighlighter highlightStrokeOfModel: firstElement color: Color orange width: 2.
	self assert: firstShape borderColor equals: Color orange.
	self assert: firstShape border width equals: 2.

	simulationHighlighter highlightStrokeOfModel: firstElement color: Color green width: 3.
	self assert: firstShape borderColor equals: Color green.
	self assert: firstShape border width equals: 3.

	"Closing validation must not wipe active simulation highlight"
	validationHighlighter clearAll.
	self assert: firstShape borderColor equals: Color green.
	self assert: firstShape border width equals: 3.

	"Closing simulation reveals search highlight underneath"
	simulationHighlighter clearAll.
	self assert: firstShape borderColor equals: Color orange.
	self assert: firstShape border width equals: 2.

	"Closing search restores original base border"
	searchHighlighter clearAll.
	self assert: firstShape borderColor equals: originalBorderColor.
	self assert: firstShape border width equals: 1
]

{ #category : 'tests' }
OPDiagramHighlighterTest >> testFillStrokeAndLineHighlightsPreserveCustomColorsAndRestoreOnClearAll [

	| firstController secondController relationController firstShape secondShape relationShape customFill |
	firstController := diagramController showInDiagramModel: firstElement.
	secondController := diagramController showInDiagramModel: secondElement.
	relationController := diagramController showInDiagramModel: relationElement.
	firstShape := firstController roassalShape.
	secondShape := secondController roassalShape.
	relationShape := relationController roassalShape.

	customFill := Color cyan.
	firstShape color: customFill.
	firstShape borderColor: Color blue.
	secondShape noBorder.
	relationShape color: Color darkGray.

	highlighter
		highlightFillOfModel: firstElement color: Color green;
		highlightStrokeOfModel: firstElement color: Color red;
		highlightStrokeOfModel: secondElement color: Color orange;
		highlightStrokeOfModel: relationElement color: Color green darker.

	self assert: firstShape color equals: Color green.
	self assert: firstShape borderColor equals: Color red.
	self assert: secondShape hasBorder description: 'Highlighting stroke on borderless shape must add temporary border'.
	self assert: secondShape borderColor equals: Color orange.
	self assert: relationShape color equals: Color green darker.

	highlighter clearAll.
	self assert: firstShape color equals: customFill.
	self assert: firstShape borderColor equals: Color blue.
	self deny: secondShape hasBorder description: 'Clearing highlight must restore noBorder on originally borderless shape'.
	self assert: relationShape color equals: Color darkGray
]

{ #category : 'tests' }
OPDiagramHighlighterTest >> testFlashFillCancelsPreviousTimerIgnoresStaleRestoreAndClearsOnClearAll [

	| firstController firstShape originalColor firstProcess secondProcess |
	firstController := diagramController showInDiagramModel: firstElement.
	firstShape := firstController roassalShape.
	originalColor := firstShape color.

	highlighter flashFillOfModel: firstElement color: Color lightOrange lighter duration: 5 seconds.
	firstProcess := (highlighter instVarNamed: #flashProcesses) at: firstElement.
	self assert: firstShape color equals: Color lightOrange lighter.
	self deny: firstProcess isTerminated description: 'Flash timer process must be active'.

	highlighter flashFillOfModel: firstElement color: Color lightOrange lighter duration: 5 seconds.
	secondProcess := (highlighter instVarNamed: #flashProcesses) at: firstElement.
	self assert: firstProcess isTerminated description: 'Re-flashing the same element must terminate prior timer'.
	self deny: secondProcess identicalTo: firstProcess.

	highlighter finishFlashRestoreFor: firstElement process: firstProcess.
	self assert: firstShape color equals: Color lightOrange lighter.

	highlighter clearAll.
	self assert: secondProcess isTerminated description: 'clearAll must terminate active flash timers'.
	self assert: firstShape color equals: originalColor.
	self assertEmpty: (highlighter instVarNamed: #flashProcesses)
]

{ #category : 'tests' }
OPDiagramHighlighterTest >> testGuardPathsForNilUnrenderedUnknownAndBorderlessShapes [

	| detachedHighlighter firstController secondController unattachedController |
	detachedHighlighter := OPDiagramHighlighter new.
	detachedHighlighter
		highlightFillOfModel: firstElement color: Color green;
		flashFillOfModel: firstElement color: Color yellow duration: 1 second;
		replaceHighlightsDuring: [ detachedHighlighter highlightFillOfModel: firstElement color: Color red ];
		restoreModel: firstElement;
		restoreFillOfModel: firstElement;
		restoreStrokeOfModel: firstElement;
		refreshAfterThemeChange;
		clearAll.
	self assert: detachedHighlighter coordinator identicalTo: nil.
	self assert: detachedHighlighter diagramTheme class identicalTo: OPDiagramTheme current class.

	highlighter
		restoreModel: secondElement;
		restoreFillOfModel: secondElement;
		restoreStrokeOfModel: secondElement;
		highlightFillOfController: nil color: Color green;
		highlightStrokeOfController: nil color: Color red width: 2;
		flashFillOfController: nil color: Color yellow duration: 1 second;
		restoreController: nil;
		restoreFillOfController: nil;
		restoreStrokeOfController: nil;
		finishFlashRestoreFor: nil process: Processor activeProcess.
	self
		deny: (diagramController appearanceCoordinator hasEntriesForLayerKey: highlighter layerKey)
		description: 'Invalid nil targets must not record highlight entries'.

	unattachedController := OPTestEntityController new
		                        diagramController: diagramController;
		                        model: secondElement;
		                        yourself.
	highlighter
		highlightFillOfController: unattachedController color: Color green;
		highlightStrokeOfController: unattachedController color: Color red width: 2;
		flashFillOfController: unattachedController color: Color yellow duration: 1 second.
	diagramController controllers add: unattachedController.
	[
		highlighter highlightFillOfController: unattachedController color: Color green.
		self
			deny: (diagramController appearanceCoordinator hasEntriesForLayerKey: highlighter layerKey)
			description: 'Unrendered controller must not record highlight entries' ] ensure: [
		diagramController controllers remove: unattachedController ifAbsent: [ ] ].

	firstController := diagramController showInDiagramModel: firstElement.
	highlighter highlightFillOfController: firstController color: Color yellow.
	firstController removeRender.
	highlighter restoreController: firstController.
	self
		deny: (diagramController appearanceCoordinator hasEntriesForLayerKey: highlighter layerKey)
		description: 'Restoring an unrendered controller must clear its highlight entry'.

	firstController := diagramController showInDiagramModel: firstElement.
	highlighter highlightStrokeOfController: firstController color: Color red width: 2.
	firstController removeRender.
	highlighter
		restoreFillOfController: firstController;
		restoreStrokeOfController: firstController.
	highlighter restoreStrokeOfController: firstController.
	self
		deny: (diagramController appearanceCoordinator hasEntriesForLayerKey: highlighter layerKey)
		description: 'Restoring stroke on an unrendered controller must clear its highlight entry'.

	secondController := diagramController showInDiagramModel: secondElement.
	secondController roassalShape noBorder.
	highlighter highlightStrokeOfController: secondController color: Color orange width: 2.
	secondController roassalShape noBorder.
	highlighter restoreStrokeOfController: secondController.
	self
		deny: secondController roassalShape hasBorder
		description: 'Restoring externally cleared borderless shape must leave it borderless'
]

{ #category : 'tests' }
OPDiagramHighlighterTest >> testHighlightAndCanvasSelectionInterleaveCleanlyInBothOrders [

	| borderNode borderController shape selectable baseBorderColor |
	borderNode := OPTestBorderColoredShape in: diagramController diagramElement.
	borderNode modelElement: firstElement.
	borderNode renderIn: diagramController canvas.
	borderController := OPTestEntityController new
		                    diagramController: diagramController;
		                    model: firstElement;
		                    diagramElement: borderNode;
		                    yourself.
	diagramController addController: borderController.
	shape := borderNode roassalShape.
	selectable := shape propertyAt: OPRSSelectable.
	baseBorderColor := borderNode renderedBorderColor.

	"Order 1: Highlight -> Select -> Restore highlight -> Deselect"
	highlighter highlightStrokeOfModel: firstElement color: Color green width: 2.
	selectable announceHighlight: shape source: diagramController canvas.
	self assert: shape borderColor equals: OPRSTheme current selectionColor.

	highlighter restoreModel: firstElement.
	self assert: shape borderColor equals: OPRSTheme current selectionColor.

	selectable announceUnHightlight: shape source: diagramController canvas.
	self assert: shape borderColor equals: baseBorderColor.

	"Order 2: Select -> Highlight -> Deselect -> Restore highlight"
	selectable announceHighlight: shape source: diagramController canvas.
	highlighter highlightStrokeOfModel: firstElement color: Color green width: 2.
	self assert: shape borderColor equals: OPRSTheme current selectionColor.

	selectable announceUnHightlight: shape source: diagramController canvas.
	self assert: shape borderColor equals: Color green.
	self assert: shape border width equals: 2.

	highlighter restoreModel: firstElement.
	self assert: shape borderColor equals: baseBorderColor.
	self assert: shape border width equals: 1
]

{ #category : 'tests' }
OPDiagramHighlighterTest >> testHighlightStrokeWithWidthPreservesAndRestoresNodeAndLineWidths [

	| firstController secondController relationController firstShape secondShape relationShape originalNodeWidth originalLineWidth |
	firstController := diagramController showInDiagramModel: firstElement.
	secondController := diagramController showInDiagramModel: secondElement.
	relationController := diagramController showInDiagramModel: relationElement.
	firstShape := firstController roassalShape.
	secondShape := secondController roassalShape.
	relationShape := relationController roassalShape.

	firstShape borderColor: Color blue.
	firstShape borderWidth: 1.5.
	originalNodeWidth := firstShape border width.
	secondShape noBorder.
	relationShape color: Color black.
	relationShape width: 1.
	originalLineWidth := relationShape border width.

	highlighter
		highlightStrokeOfModel: firstElement color: Color green darker width: 3;
		highlightStrokeOfModel: secondElement color: Color orange width: 2.5;
		highlightStrokeOfModel: relationElement color: Color orange width: 3.

	self assert: firstShape borderColor equals: Color green darker.
	self assert: firstShape border width equals: 3.
	self assert: secondShape borderColor equals: Color orange.
	self assert: secondShape border width equals: 2.5.
	self assert: relationShape color equals: Color orange.
	self assert: relationShape border width equals: 3.

	highlighter clearAll.
	self assert: firstShape borderColor equals: Color blue.
	self assert: firstShape border width equals: originalNodeWidth.
	self deny: secondShape hasBorder description: 'Clearing stroke highlight must restore noBorder on originally borderless shape'.
	self assert: relationShape color equals: Color black.
	self assert: relationShape border width equals: originalLineWidth
]

{ #category : 'tests' }
OPDiagramHighlighterTest >> testHighlightingRootModelWithCanvasRoassalShapeIsIgnoredSafely [

	| firstController firstShape |
	firstController := diagramController showInDiagramModel: firstElement.
	firstShape := firstController roassalShape.
	highlighter highlightStrokeOfModel: firstElement color: Color red.

	highlighter
		highlightStrokeOfModel: rootModel color: Color green;
		highlightFillOfModel: rootModel color: Color yellow;
		flashFillOfModel: rootModel color: Color orange duration: 1 second;
		highlightStrokeOfController: diagramController color: Color green;
		restoreModel: rootModel.

	self assert: firstShape borderColor equals: Color red.
	self
		assertCollection: (diagramController appearanceCoordinator targetsForLayerKey: highlighter layerKey)
		equals: { firstElement }
]

{ #category : 'tests' }
OPDiagramHighlighterTest >> testIgnoresHiddenAndUnrenderedElements [

	| firstController |
	highlighter
		highlightFillOfModel: firstElement color: Color green;
		highlightStrokeOfModel: firstElement color: Color red;
		flashFillOfModel: firstElement color: Color yellow duration: 1 second.
	self assertEmpty: (highlighter instVarNamed: #flashProcesses).

	"When a highlighted model is later rendered, its active highlights apply automatically"
	firstController := diagramController showInDiagramModel: firstElement.
	self assert: firstController roassalShape color equals: Color green.
	self assert: firstController roassalShape borderColor equals: Color red.

	firstController removeRender.
	highlighter highlightFillOfModel: firstElement color: Color blue.
	self assert: firstController roassalShape identicalTo: nil.
	highlighter clearAll.
	self
		deny: (diagramController appearanceCoordinator hasEntriesForLayerKey: highlighter layerKey)
		description: 'clearAll must remove pending entries for unrendered models'
]

{ #category : 'tests' }
OPDiagramHighlighterTest >> testPriorityBandsAndMultiLayerRerenderAndSuspendedMutations [

	| validationHighlighter simulationHighlighter firstController secondController secondShape unrenderedBoundary |
	self
		assert: OPDiagramHighlighter validationSeverityPriority < OPDiagramHighlighter validationSelectionPriority
		description: 'Validation selection must outrank severity'.
	self
		assert: OPDiagramHighlighter validationSelectionPriority < OPDiagramHighlighter defaultPriority
		description: 'Default/search priority must outrank validation selection'.
	self
		assert: OPDiagramHighlighter defaultPriority < OPDiagramHighlighter simulationStatePriority
		description: 'Simulation state must outrank default/search priority'.
	self
		assert: OPDiagramHighlighter simulationStatePriority < OPDiagramHighlighter simulationAnimationPriority
		description: 'Simulation animation must outrank simulation state'.
	self
		assert: OPDiagramHighlighter simulationAnimationPriority < OPRSAppearanceState selectionPriority
		description: 'Canvas selection must outrank simulation animation'.
	self assert: diagramController appearanceCoordinator diagramController identicalTo: diagramController.

	"Unrendered OPDiagramElement safely executes style and base update helpers"
	unrenderedBoundary := OPBoundary new.
	unrenderedBoundary updateRenderFromStyles.
	self assert: (unrenderedBoundary withBaseAppearanceUpdateDo: [ #ok ]) equals: #ok.

	"Multiple active layers re-apply in deterministic priority order when re-rendered"
	validationHighlighter := OPDiagramHighlighter
		                         on: diagramController
		                         layer: #validationSeverity
		                         priority: OPDiagramHighlighter validationSeverityPriority.
	simulationHighlighter := OPDiagramHighlighter
		                         on: diagramController
		                         layer: #simulationState
		                         priority: OPDiagramHighlighter simulationStatePriority.

	firstController := diagramController showInDiagramModel: firstElement.
	validationHighlighter highlightStrokeOfModel: firstElement color: Color red.
	simulationHighlighter highlightStrokeOfModel: firstElement color: Color green width: 3.
	firstController removeController.

	firstController := diagramController showInDiagramModel: firstElement.
	self assert: firstController roassalShape borderColor equals: Color green.
	self assert: firstController roassalShape border width equals: 3.

	"Mutations and new renders during withoutHighlightsDo: stay hidden until resume"
	secondShape := nil.
	diagramController withoutHighlightsDo: [
			self deny: firstController roassalShape hasBorder description: 'Suspended coordinator must hide highlight borders'.
			validationHighlighter highlightFillOfModel: secondElement color: Color yellow.
			validationHighlighter highlightStrokeOfModel: secondElement color: Color orange width: 2.
			secondController := diagramController showInDiagramModel: secondElement.
			secondShape := secondController roassalShape.
			self deny: secondShape hasBorder description: 'Newly rendered elements must stay clean while suspended'.
			diagramController refreshHighlightersAfterThemeChange.
			validationHighlighter restoreFillOfModel: secondElement.
			simulationHighlighter restoreStrokeOfModel: firstElement.
			simulationHighlighter restoreModel: secondElement ].

	"After resume, updated layers appear cleanly"
	self assert: firstController roassalShape borderColor equals: Color red.
	self assert: secondShape borderColor equals: Color orange.
	self assert: secondShape border width equals: 2.

	validationHighlighter clearAll.
	simulationHighlighter clearAll
]

{ #category : 'tests' }
OPDiagramHighlighterTest >> testRefreshAfterThemeChangeCleansUnrenderedAndHandlesEmptyHighlighter [

	| unregisteredBoundary unregisteredController |
	OPTestDiagramController new refreshHighlightersAfterThemeChange.
	highlighter refreshAfterThemeChange.
	self
		deny: (diagramController appearanceCoordinator hasEntriesForLayerKey: highlighter layerKey)
		description: 'Empty highlighter should stay empty after theme refresh'.

	unregisteredBoundary := OPBoundary in: diagramController diagramElement.
	unregisteredBoundary renderIn: diagramController canvas.
	unregisteredController := OPBoundaryController new
		                          diagramController: diagramController;
		                          model: unregisteredBoundary;
		                          diagramElement: unregisteredBoundary;
		                          yourself.
	highlighter
		highlightFillOfController: unregisteredController color: Color yellow;
		highlightStrokeOfController: unregisteredController color: Color red width: 2.
	unregisteredController removeRender.
	highlighter refreshAfterThemeChange.
	self
		deny: (diagramController appearanceCoordinator hasEntriesForLayerKey: highlighter layerKey)
		description: 'Theme refresh must prune unrendered unregistered fallback controllers'
]

{ #category : 'tests' }
OPDiagramHighlighterTest >> testRefreshAfterThemeChangeRestoresNewThemeColorsWidthBorderlessAndFlash [

	| lightTheme darkTheme boundary boundaryController boundaryShape borderlessController borderlessShape sourceNode targetNode edge edgeModel edgeController edgeShape flashProcess |
	lightTheme := OPDiagramTheme light.
	darkTheme := OPDiagramTheme dark.
	boundary := nil.
	boundaryController := nil.
	boundaryShape := nil.
	borderlessShape := nil.
	edgeShape := nil.
	flashProcess := nil.

	OPDiagramTheme use: lightTheme during: [
			boundary := OPBoundary in: diagramController diagramElement.
			boundary fillColor: Color white.
			boundary renderIn: diagramController canvas.
			boundaryShape := boundary roassalShape.
			boundaryShape borderWidth: 1.5.
			boundaryController := OPBoundaryController new
				                      diagramController: diagramController;
				                      model: boundary;
				                      diagramElement: boundary;
				                      yourself.

			borderlessController := diagramController showInDiagramModel: secondElement.
			borderlessShape := borderlessController roassalShape.
			borderlessShape noBorder.

			sourceNode := (OPTestBoundNode in: diagramController diagramElement)
				              renderIn: diagramController canvas;
				              yourself.
			targetNode := (OPTestBoundNode in: diagramController diagramElement)
				              renderIn: diagramController canvas;
				              yourself.
			edgeModel := OPTestRelationModel new.
			edge := (OPTestColoredStrokeEdge in: diagramController diagramElement)
				        modelElement: edgeModel;
				        source: sourceNode;
				        target: targetNode;
				        renderIn: diagramController canvas;
				        yourself.
			edgeShape := edge roassalShape.
			edgeShape width: 1.
			edgeController := OPTestRelationController new
				                  diagramController: diagramController;
				                  model: edgeModel;
				                  diagramElement: edge;
				                  yourself.

			highlighter
				highlightFillOfController: boundaryController color: Color yellow;
				highlightStrokeOfController: boundaryController color: Color red width: 3;
				highlightStrokeOfController: boundaryController color: Color orange;
				highlightStrokeOfController: borderlessController color: Color green width: 2;
				highlightStrokeOfController: edgeController color: Color red width: 3 ].

	OPDiagramTheme use: darkTheme during: [
			diagramController diagramElement updateRenderFromTheme.
			diagramController refreshHighlightersAfterThemeChange.

			"Highlights remain visibly active after theme switch"
			self assert: boundaryShape color equals: Color yellow.
			self assert: boundaryShape borderColor equals: Color orange.
			self assert: boundaryShape border width equals: 3.
			self assert: borderlessShape borderColor equals: Color green.
			self assert: borderlessShape border width equals: 2.
			self assert: edgeShape color equals: Color red.
			self assert: edgeShape border width equals: 3.

			"Clearing restores NEW dark theme colors, original widths, and noBorder"
			highlighter clearAll.
			self assert: boundaryShape color equals: darkTheme surfaceColor.
			self assert: boundaryShape borderColor equals: darkTheme mutedInkColor.
			self assert: boundaryShape border width equals: 1.5.
			self
				deny: borderlessShape hasBorder
				description: 'Clearing highlight after theme switch must keep originally borderless shape borderless'.
			self assert: edgeShape color equals: darkTheme inkColor.
			self assert: edgeShape border width equals: 1 ].

	"Active flash timer survives theme switch and restores NEW theme fill on completion"
	OPDiagramTheme use: lightTheme during: [
			diagramController diagramElement updateRenderFromTheme.
			highlighter flashFillOfController: boundaryController color: Color yellow duration: 5 seconds.
			flashProcess := (highlighter instVarNamed: #flashProcesses) at: boundary ].

	OPDiagramTheme use: darkTheme during: [
			diagramController diagramElement updateRenderFromTheme.
			highlighter refreshAfterThemeChange.
			self deny: flashProcess isTerminated description: 'Theme refresh must not terminate active flash timer'.
			self assert: boundaryShape color equals: Color yellow.
			highlighter finishFlashRestoreFor: boundary process: flashProcess.
			self assert: boundaryShape color equals: darkTheme surfaceColor.
			self assertEmpty: (highlighter instVarNamed: #flashProcesses) ]
]

{ #category : 'tests' }
OPDiagramHighlighterTest >> testRemovedElementReappliesHighlightWhenRerendered [

	| firstController reShownController |
	firstController := diagramController showInDiagramModel: firstElement.
	highlighter highlightStrokeOfModel: firstElement color: Color red width: 2.
	self assert: firstController roassalShape borderColor equals: Color red.

	firstController removeController.
	reShownController := diagramController showInDiagramModel: firstElement.
	self assert: reShownController roassalShape borderColor equals: Color red.
	self assert: reShownController roassalShape border width equals: 2.

	highlighter clearAll.
	self
		deny: reShownController roassalShape hasBorder
		description: 'Clearing highlight on re-shown borderless test node must restore noBorder'
]

{ #category : 'tests' }
OPDiagramHighlighterTest >> testReplaceHighlightsDuringRestoresInactiveElementsOnly [

	| firstController secondController firstShape secondShape originalFirstColor originalSecondColor |
	firstController := diagramController showInDiagramModel: firstElement.
	secondController := diagramController showInDiagramModel: secondElement.
	firstShape := firstController roassalShape.
	secondShape := secondController roassalShape.
	originalFirstColor := firstShape color.
	originalSecondColor := secondShape color.

	highlighter replaceHighlightsDuring: [ highlighter highlightFillOfModel: firstElement color: Color green ].
	self assert: firstShape color equals: Color green.
	self assert: secondShape color equals: originalSecondColor.

	highlighter replaceHighlightsDuring: [ highlighter highlightFillOfModel: secondElement color: Color yellow ].
	self assert: firstShape color equals: originalFirstColor.
	self assert: secondShape color equals: Color yellow
]

{ #category : 'tests' }
OPDiagramHighlighterTest >> testRestoreFillAndStrokeIndependentlyPreservesOtherHighlight [

	| firstController firstShape originalFill originalBorderColor originalBorderWidth |
	firstController := diagramController showInDiagramModel: firstElement.
	firstShape := firstController roassalShape.
	firstShape color: Color white.
	firstShape borderColor: Color black.
	firstShape borderWidth: 1.
	originalFill := firstShape color.
	originalBorderColor := firstShape borderColor.
	originalBorderWidth := firstShape border width.

	highlighter
		highlightStrokeOfController: firstController color: Color green darker;
		highlightStrokeOfModel: firstElement color: Color green darker width: 2;
		highlightFillOfModel: firstElement color: Color lightOrange lighter.

	highlighter restoreFillOfModel: firstElement.
	self assert: firstShape color equals: originalFill.
	self assert: firstShape borderColor equals: Color green darker.
	self assert: firstShape border width equals: 2.

	highlighter restoreStrokeOfModel: firstElement.
	self assert: firstShape borderColor equals: originalBorderColor.
	self assert: firstShape border width equals: originalBorderWidth.

	highlighter
		highlightFillOfModel: firstElement color: Color yellow;
		highlightStrokeOfModel: firstElement color: Color red width: 3.
	firstController removeRender.
	highlighter
		restoreFillOfModel: firstElement;
		restoreStrokeOfModel: firstElement.
	self
		deny: (diagramController appearanceCoordinator hasEntriesForLayerKey: highlighter layerKey)
		description: 'Restoring both fill and stroke must clear all layer entries'
]

{ #category : 'tests' }
OPDiagramHighlighterTest >> testRestoreModelValidFlashCompletionAndUnchangedShapeRestore [

	| firstController firstShape originalColor flashProcess |
	self assert: highlighter diagramController identicalTo: diagramController.
	self
		assert: (OPDiagramHighlighter on: diagramController) uiDispatcher isNotNil
		description: 'Default highlighter must initialize uiDispatcher'.

	firstController := diagramController showInDiagramModel: firstElement.
	firstShape := firstController roassalShape.
	originalColor := firstShape color.

	highlighter highlightFillOfModel: firstElement color: Color green.
	self assert: firstShape color equals: Color green.
	highlighter restoreModel: firstElement.
	self assert: firstShape color equals: originalColor.

	highlighter flashFillOfModel: firstElement color: Color yellow duration: 5 seconds.
	flashProcess := (highlighter instVarNamed: #flashProcesses) at: firstElement.
	highlighter finishFlashRestoreFor: firstElement process: flashProcess.
	self assert: firstShape color equals: originalColor.
	self assertEmpty: (highlighter instVarNamed: #flashProcesses).

	highlighter highlightFillOfModel: firstElement color: originalColor.
	highlighter restoreController: firstController.
	self assert: firstShape color equals: originalColor.

	highlighter highlightStrokeOfModel: firstElement color: Color red.
	firstController removeRender.
	highlighter restoreController: firstController.
	self
		deny: (diagramController appearanceCoordinator hasEntriesForLayerKey: highlighter layerKey)
		description: 'Restoring removed controller must clear layer entry'
]

{ #category : 'tests' }
OPDiagramHighlighterTest >> testScheduleFlashRestoreCompletesViaUiDispatcher [

	| firstController firstShape originalColor completed signaled |
	firstController := diagramController showInDiagramModel: firstElement.
	firstShape := firstController roassalShape.
	originalColor := firstShape color.
	completed := Semaphore new.
	highlighter uiDispatcher: [ :aBlock |
			aBlock value.
			completed signal ].

	highlighter flashFillOfController: firstController color: Color yellow duration: Duration zero.
	signaled := (completed waitTimeoutSeconds: 2) not.
	self assert: signaled description: 'Flash timer should invoke uiDispatcher and complete restore'.
	self assert: firstShape color equals: originalColor.
	self
		deny: (diagramController appearanceCoordinator hasEntriesForLayerKey: highlighter layerKey)
		description: 'Completed flash must remove its layer entry'.
	self assertEmpty: (highlighter instVarNamed: #flashProcesses)
]

{ #category : 'tests' }
OPDiagramHighlighterTest >> testSteadyHighlightAndRestoreFillCancelActiveFlashTimer [

	| firstController firstShape originalColor firstFlashProcess secondFlashProcess |
	firstController := diagramController showInDiagramModel: firstElement.
	firstShape := firstController roassalShape.
	originalColor := firstShape color.

	highlighter flashFillOfController: firstController color: Color yellow duration: 5 seconds.
	firstFlashProcess := (highlighter instVarNamed: #flashProcesses) at: firstElement.
	self deny: firstFlashProcess isTerminated description: 'Flash timer process must be active'.

	highlighter highlightFillOfController: firstController color: Color green.
	self assert: firstFlashProcess isTerminated description: 'Steady fill highlight must terminate an active flash timer'.
	self assert: firstShape color equals: Color green.
	self assertEmpty: (highlighter instVarNamed: #flashProcesses).

	highlighter flashFillOfController: firstController color: Color orange duration: 5 seconds.
	secondFlashProcess := (highlighter instVarNamed: #flashProcesses) at: firstElement.
	self deny: secondFlashProcess isTerminated description: 'Second flash timer process must be active'.

	highlighter restoreFillOfController: firstController.
	self assert: secondFlashProcess isTerminated description: 'Restoring fill must terminate an active flash timer'.
	self assert: firstShape color equals: originalColor.
	self assertEmpty: (highlighter instVarNamed: #flashProcesses).

	highlighter finishFlashRestoreFor: firstElement process: secondFlashProcess.
	self assert: firstShape color equals: originalColor
]

{ #category : 'tests' }
OPDiagramHighlighterTest >> testStyleEditAndUndoWhileHighlightedPreserveOverlayAndRestoreUpdatedBase [

	| boundary boundaryController shape command defaultStroke |
	boundary := OPBoundary in: diagramController diagramElement.
	boundary renderIn: diagramController canvas.
	boundaryController := OPBoundaryController new
		                      diagramController: diagramController;
		                      model: boundary;
		                      diagramElement: boundary;
		                      yourself.
	diagramController addController: boundaryController.
	shape := boundary roassalShape.
	defaultStroke := boundary renderedBorderColor.

	highlighter highlightStrokeOfModel: boundary color: Color red width: 2.
	self assert: shape borderColor equals: Color red.

	command := OPChangeDiagramElementStylePropertyCommand element: boundary property: #strokeColor value: Color purple.
	command execute.
	self assert: shape borderColor equals: Color red.

	highlighter clearAll.
	self assert: shape borderColor equals: (boundary diagramTheme adaptStrokeColor: Color purple).

	highlighter highlightStrokeOfModel: boundary color: Color red width: 2.
	command undo.
	self assert: shape borderColor equals: Color red.

	highlighter clearAll.
	self assert: shape borderColor equals: defaultStroke
]

{ #category : 'tests' }
OPDiagramHighlighterTest >> testThemeSwitchWhileBothSelectedAndHighlightedAndDynamicThemeColorBlock [

	| lightTheme darkTheme borderNode borderController shape selectable |
	lightTheme := OPDiagramTheme light.
	darkTheme := OPDiagramTheme dark.
	borderNode := OPTestBorderColoredShape in: diagramController diagramElement.
	borderNode modelElement: firstElement.
	borderController := OPTestEntityController new
		                    diagramController: diagramController;
		                    model: firstElement;
		                    diagramElement: borderNode;
		                    yourself.
	diagramController addController: borderController.
	selectable := nil.
	shape := nil.

	OPDiagramTheme use: lightTheme during: [
			borderNode renderIn: diagramController canvas.
			shape := borderNode roassalShape.
			selectable := shape propertyAt: OPRSSelectable.
			highlighter highlightStrokeOfModel: firstElement color: [ :theme | theme successColor ] width: 2.
			self assert: shape borderColor equals: lightTheme successColor.
			selectable announceHighlight: shape source: diagramController canvas.
			self assert: shape borderColor equals: lightTheme selectionColor ].

	OPDiagramTheme use: darkTheme during: [
			diagramController diagramElement updateRenderFromTheme.
			diagramController refreshHighlightersAfterThemeChange.
			self assert: shape borderColor equals: darkTheme selectionColor.

			selectable announceUnHightlight: shape source: diagramController canvas.
			self assert: shape borderColor equals: darkTheme successColor.
			self assert: shape border width equals: 2.

			highlighter clearAll.
			self assert: shape borderColor equals: darkTheme inkColor.
			self assert: shape border width equals: 1 ]
]

{ #category : 'tests' }
OPDiagramHighlighterTest >> testWithoutHighlightsDoSuspendsAndRestoresAcrossThemeOverride [

	| lightTheme darkTheme boundary boundaryController shape |
	lightTheme := OPDiagramTheme light.
	darkTheme := OPDiagramTheme dark.
	boundary := OPBoundary in: diagramController diagramElement.
	boundary fillColor: Color white.
	boundaryController := OPBoundaryController new
		                      diagramController: diagramController;
		                      model: boundary;
		                      diagramElement: boundary;
		                      yourself.
	diagramController addController: boundaryController.

	OPDiagramTheme use: darkTheme during: [
			boundary renderIn: diagramController canvas.
			shape := boundary roassalShape.
			highlighter
				highlightFillOfModel: boundary color: Color yellow;
				highlightStrokeOfModel: boundary color: [ :theme | theme errorColor ] width: 3.
			self assert: shape color equals: Color yellow.
			self assert: shape borderColor equals: darkTheme errorColor.

			diagramController withoutHighlightsDo: [
					self assert: shape color equals: darkTheme surfaceColor.
					self assert: shape borderColor equals: darkTheme mutedInkColor.
					self assert: shape border width equals: 1.
					diagramController withoutHighlightsDo: [
							diagramController diagramElement useDiagramTheme: lightTheme during: [
									diagramController diagramElement updateRenderFromTheme.
									self assert: shape color equals: lightTheme surfaceColor.
									self assert: shape borderColor equals: lightTheme mutedInkColor ] ].
					diagramController diagramElement updateRenderFromTheme.
					self assert: shape color equals: darkTheme surfaceColor ].

			self assert: shape color equals: Color yellow.
			self assert: shape borderColor equals: darkTheme errorColor.
			self assert: shape border width equals: 3 ]
]
