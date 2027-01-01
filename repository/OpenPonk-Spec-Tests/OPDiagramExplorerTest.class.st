"
Tests diagram element exploration, tree navigation, and visibility toggle operations in the diagram explorer.
"
Class {
	#name : 'OPDiagramExplorerTest',
	#superclass : 'TestCase',
	#instVars : [
		'containerModel',
		'nodeModel1',
		'nodeModel2',
		'edgeModel',
		'diagramController',
		'undoManager',
		'explorer',
		'projectController'
	],
	#category : 'OpenPonk-Spec-Tests-Dialogs',
	#package : 'OpenPonk-Spec-Tests',
	#tag : 'Dialogs'
}

{ #category : 'accessing' }
OPDiagramExplorerTest >> explorer [ ^ explorer
]

{ #category : 'running' }
OPDiagramExplorerTest >> setUp [

	| activeProject diagramElement testCanvas |
	super setUp.
	activeProject := OPProject new.
	containerModel := OPTestContainerModel new.
	containerModel instVarNamed: #uuid put: UUID new.
	nodeModel1 := OPTestEntityModel new.
	nodeModel1 instVarNamed: #uuid put: UUID new.
	nodeModel2 := OPTestEntityModel new.
	nodeModel2 instVarNamed: #uuid put: UUID new.
	edgeModel := OPTestRelationModel new.
	edgeModel instVarNamed: #uuid put: UUID new.
	edgeModel source: nodeModel1.
	edgeModel target: nodeModel2.
	containerModel add: nodeModel1.
	containerModel add: nodeModel2.
	containerModel add: edgeModel.
	activeProject addModel: containerModel.

	testCanvas := RSCanvas new.
	diagramElement := OPOpenPonkDiagram forModelElement: containerModel.
	diagramElement canvas: testCanvas.

	undoManager := OPUndoManager new.
	projectController := OPProjectController new.
	projectController project: activeProject.
	projectController instVarNamed: #undoManager put: undoManager.

	diagramController := OPTestDiagramController new.
	projectController addDiagramController: diagramController.
	diagramController model: containerModel.
	diagramController diagramElement: diagramElement.
	diagramController canvasPresenter: (OPCanvasPresenter new
			 canvas: testCanvas;
			 yourself).

	diagramController showInDiagramModel: nodeModel1.
	diagramController showInDiagramModel: nodeModel2.
	diagramController showInDiagramModel: edgeModel.

	explorer := OPDiagramExplorer on: diagramController
]

{ #category : 'tests' }
OPDiagramExplorerTest >> testDiagramOnlyElementsCreationPriority [
	self assert: OPBoundaryViewModel new creationPriority equals: 5.
	self assert: OPNoteViewModel new creationPriority equals: 10
]

{ #category : 'tests' }
OPDiagramExplorerTest >> testExplorerFailsFastWithoutUndoManager [
	diagramController projectController: nil.

	self
		should: [ explorer hideElement: nodeModel1 ]
		raise: MessageNotUnderstood
]

{ #category : 'tests - undo/redo' }
OPDiagramExplorerTest >> testHideAllElementsExecutesInUndoTransaction [

	| initialCommandsCount |
	initialCommandsCount := diagramController undoManager undoStack size.
	explorer hideAllElements.
	self assert: diagramController undoManager undoStack size equals: initialCommandsCount + 1
]

{ #category : 'tests' }
OPDiagramExplorerTest >> testHideAllElementsPreservesNotesAndBoundaries [

	| note boundary |
	note := OPNote new
		        text: 'Keep me';
		        yourself.
	boundary := OPBoundary new
		            name: 'Keep boundary';
		            yourself.
	diagramController showWithoutDependentInDiagramModel: note.
	diagramController showWithoutDependentInDiagramModel: boundary.
	self assert: diagramController controllers size equals: 5.

	explorer hideAllElements.

	self deny: (diagramController hasControllerForModel: nodeModel1) description: 'Domain node1 must be hidden'.
	self deny: (diagramController hasControllerForModel: nodeModel2) description: 'Domain node2 must be hidden'.
	self deny: (diagramController hasControllerForModel: edgeModel) description: 'Domain edge must be hidden'.
	self assert: (diagramController hasControllerForModel: note) description: 'OPNote must not be deleted by hideAllElements'.
	self assert: (diagramController hasControllerForModel: boundary) description: 'OPBoundary must not be deleted by hideAllElements'.
	self assert: diagramController controllers size equals: 2
]

{ #category : 'tests' }
OPDiagramExplorerTest >> testHideAndShowElementsNoOpOnEmptyOrHiddenCollections [

	| initialUndoCount hiddenNode |
	initialUndoCount := undoManager undoStack size.
	hiddenNode := OPTestEntityModel new.
	hiddenNode instVarNamed: #uuid put: UUID new.
	containerModel add: hiddenNode.

	explorer hideElements: #(  ).
	explorer hideElements: { hiddenNode }.
	explorer showElements: #(  ).

	self assert: undoManager undoStack size equals: initialUndoCount.
	self assert: diagramController controllers size equals: 3
]

{ #category : 'tests' }
OPDiagramExplorerTest >> testHideElementAndUndo [

	| restoredNodeController restoredEdgeController |
	self assert: diagramController controllers size equals: 3.
	explorer hideElement: nodeModel1.
	self assert: diagramController controllers size equals: 1.
	self assert: (diagramController controllerForModel: nodeModel1 ifNone: [ nil ]) identicalTo: nil.
	undoManager undo.
	self assert: diagramController controllers size equals: 3.
	restoredNodeController := diagramController controllerForModel: nodeModel1 ifNone: [ nil ].
	restoredEdgeController := diagramController controllerForModel: edgeModel ifNone: [ nil ].
	self assert: restoredNodeController class identicalTo: OPTestEntityController.
	self assert: restoredNodeController model identicalTo: nodeModel1.
	self assert: restoredEdgeController class identicalTo: OPTestRelationController.
	self assert: restoredEdgeController model identicalTo: edgeModel
]

{ #category : 'tests' }
OPDiagramExplorerTest >> testHideElementsIgnoresNonHideableDiagramOnlyAndRootElements [

	| noteController boundaryController note boundary initialUndoCount |
	noteController := OPNoteController new.
	boundaryController := OPBoundaryController new.
	diagramController addAsTargetFor: noteController.
	diagramController addAsTargetFor: boundaryController.
	note := noteController model.
	boundary := boundaryController model.
	initialUndoCount := undoManager undoStack size.

	explorer hideElements: {
			boundary.
			note.
			containerModel }.

	self
		assert: (diagramController hasControllerForModel: boundary)
		description: 'Boundary must remain visible because it is not hideable'.
	self assert: (diagramController hasControllerForModel: note) description: 'Note must remain visible because it is not hideable'.
	self assert: diagramController controllers size equals: 5.
	self assert: undoManager undoStack size equals: initialUndoCount.

	explorer hideElement: note.

	self assert: (diagramController hasControllerForModel: note) description: 'Single hideElement: must ignore non-hideable note'.
	self assert: undoManager undoStack size equals: initialUndoCount.

	explorer hideElements: {
			boundary.
			nodeModel1.
			note }.

	self
		deny: (diagramController hasControllerForModel: nodeModel1)
		description: 'Hideable domain node in mixed collection must be hidden'.
	self
		deny: (diagramController hasControllerForModel: edgeModel)
		description: 'Edge connected to hidden domain node must be hidden'.
	self assert: (diagramController hasControllerForModel: boundary) description: 'Boundary in mixed collection must remain visible'.
	self assert: (diagramController hasControllerForModel: note) description: 'Note in mixed collection must remain visible'.
	self assert: diagramController controllers size equals: 3.
	self assert: undoManager undoStack size equals: initialUndoCount + 1
]

{ #category : 'tests' }
OPDiagramExplorerTest >> testHideMultipleElementsInSingleTransaction [

	| restoredNode1 restoredNode2 restoredEdge |
	self assert: diagramController controllers size equals: 3.
	explorer hideElements: {
			nodeModel1.
			nodeModel2 }.
	self assertEmpty: diagramController controllers.
	undoManager undo.
	self assert: diagramController controllers size equals: 3.
	restoredNode1 := diagramController controllerForModel: nodeModel1 ifNone: [ nil ].
	restoredNode2 := diagramController controllerForModel: nodeModel2 ifNone: [ nil ].
	restoredEdge := diagramController controllerForModel: edgeModel ifNone: [ nil ].
	self assert: restoredNode1 class identicalTo: OPTestEntityController.
	self assert: restoredNode1 model identicalTo: nodeModel1.
	self assert: restoredNode2 class identicalTo: OPTestEntityController.
	self assert: restoredNode2 model identicalTo: nodeModel2.
	self assert: restoredEdge class identicalTo: OPTestRelationController.
	self assert: restoredEdge model identicalTo: edgeModel.
	undoManager redo.
	self assertEmpty: diagramController controllers
]

{ #category : 'tests' }
OPDiagramExplorerTest >> testShowAndHideRootModelAndDependentsAndIdempotentShow [
	self assert: explorer diagramController identicalTo: diagramController.
	self denyEmpty: (explorer dependentFor: containerModel).

	explorer showElements: { nodeModel1 }.
	self assert: diagramController controllers size equals: 3.

	explorer hideElement: containerModel.
	self assertEmpty: diagramController controllers.

	explorer showElement: containerModel.
	self assert: diagramController controllers size equals: 3.

	explorer hideDependentFor: containerModel.
	self assertEmpty: diagramController controllers.

	explorer showDependentFor: containerModel.
	self assert: diagramController controllers size equals: 3
]

{ #category : 'tests' }
OPDiagramExplorerTest >> testShowChildEdgeWithUncachedViewModelsTransitivelyShowsHostChainAndUndoesRedoesCleanly [

	| extraNodeA extraNodeB extraNodeC hostEdgeModel childEdgeModel grandchildEdgeModel recordedCommands showOrder |
	extraNodeA := OPTestEntityModel new.
	extraNodeA instVarNamed: #uuid put: UUID new.
	extraNodeB := OPTestEntityModel new.
	extraNodeB instVarNamed: #uuid put: UUID new.
	extraNodeC := OPTestEntityModel new.
	extraNodeC instVarNamed: #uuid put: UUID new.
	hostEdgeModel := OPTestRelationModel new
		                 source: extraNodeA;
		                 target: extraNodeB;
		                 yourself.
	hostEdgeModel instVarNamed: #uuid put: UUID new.
	childEdgeModel := OPTestRelationModel new
		                  source: extraNodeC;
		                  target: hostEdgeModel;
		                  yourself.
	childEdgeModel instVarNamed: #uuid put: UUID new.
	grandchildEdgeModel := OPTestRelationModel new
		                       source: extraNodeA;
		                       target: childEdgeModel;
		                       yourself.
	grandchildEdgeModel instVarNamed: #uuid put: UUID new.
	containerModel
		add: extraNodeA;
		add: extraNodeB;
		add: extraNodeC;
		add: hostEdgeModel;
		add: childEdgeModel;
		add: grandchildEdgeModel.

	self
		deny: (projectController viewModelRegistry hasViewModelFor: grandchildEdgeModel)
		description: 'Grandchild edge ViewModel must start uncached before showElements:'.

	explorer showElements: { grandchildEdgeModel }.

	self assert: diagramController controllers size equals: 9.
	recordedCommands := undoManager undoStack last commands.
	showOrder := recordedCommands collect: #model.
	self assert: showOrder size equals: 6.
	self
		assert: (showOrder indexOf: extraNodeA) < (showOrder indexOf: hostEdgeModel)
		description: 'Host edge endpoint A must be shown before host edge'.
	self
		assert: (showOrder indexOf: extraNodeB) < (showOrder indexOf: hostEdgeModel)
		description: 'Host edge endpoint B must be shown before host edge'.
	self
		assert: (showOrder indexOf: hostEdgeModel) < (showOrder indexOf: childEdgeModel)
		description: 'Host edge must be shown before child edge'.
	self
		assert: (showOrder indexOf: childEdgeModel) < (showOrder indexOf: grandchildEdgeModel)
		description: 'Child edge must be shown before grandchild edge'.

	undoManager undo.

	self assert: diagramController controllers size equals: 3.
	self deny: (diagramController hasControllerForModel: extraNodeA) description: 'Undo must not leave endpoint A orphaned'.
	self deny: (diagramController hasControllerForModel: hostEdgeModel) description: 'Undo must hide host edge'.
	self deny: (diagramController hasControllerForModel: childEdgeModel) description: 'Undo must hide child edge'.
	self deny: (diagramController hasControllerForModel: grandchildEdgeModel) description: 'Undo must hide grandchild edge'.

	undoManager redo.

	self assert: diagramController controllers size equals: 9.
	self
		assert: (diagramController controllerForModel: childEdgeModel) diagramElement targetEndpointAnchor class
		identicalTo: OPRSEdgeEndpointAnchor.
	self
		assert: (diagramController controllerForModel: grandchildEdgeModel) diagramElement targetEndpointAnchor class
		identicalTo: OPRSEdgeEndpointAnchor
]

{ #category : 'tests' }
OPDiagramExplorerTest >> testShowElementAndUndo [

	| hiddenNode shownController |
	hiddenNode := OPTestEntityModel new.
	hiddenNode instVarNamed: #uuid put: UUID new.
	containerModel add: hiddenNode.
	self assert: (diagramController controllerForModel: hiddenNode ifNone: [ nil ]) identicalTo: nil.
	explorer showElement: hiddenNode.
	shownController := diagramController controllerForModel: hiddenNode ifNone: [ nil ].
	self assert: shownController class identicalTo: OPTestEntityController.
	self assert: shownController model identicalTo: hiddenNode.
	undoManager undo.
	self assert: (diagramController controllerForModel: hiddenNode ifNone: [ nil ]) identicalTo: nil
]

{ #category : 'tests' }
OPDiagramExplorerTest >> testShowElementsIgnoresDiagramOnlyElements [

	| detachedBoundary detachedNote boundaryController noteController deletedBoundary deletedNote initialUndoCount |
	detachedBoundary := OPBoundary new.
	detachedNote := OPNote new.
	boundaryController := OPBoundaryController new.
	noteController := OPNoteController new.
	diagramController addAsTargetFor: boundaryController.
	diagramController addAsTargetFor: noteController.
	deletedBoundary := boundaryController model.
	deletedNote := noteController model.
	diagramController removeModelElement: deletedBoundary.
	diagramController removeModelElement: deletedNote.
	initialUndoCount := undoManager undoStack size.

	explorer showElements: {
			detachedBoundary.
			detachedNote.
			deletedBoundary.
			deletedNote }.
	explorer showElement: deletedBoundary.

	self
		deny: (diagramController hasControllerForModel: detachedBoundary)
		description: 'Showing a detached boundary must not create a controller'.
	self
		deny: (diagramController hasControllerForModel: detachedNote)
		description: 'Showing a detached note must not create a controller'.
	self
		deny: (diagramController hasControllerForModel: deletedBoundary)
		description: 'Showing a deleted boundary must not resurrect a ghost controller'.
	self
		deny: (diagramController hasControllerForModel: deletedNote)
		description: 'Showing a deleted note must not resurrect a ghost controller'.
	self assert: diagramController controllers size equals: 3.
	self assert: undoManager undoStack size equals: initialUndoCount
]

{ #category : 'tests' }
OPDiagramExplorerTest >> testShowElementsIgnoresRemovedModelElement [

	undoManager
		inTransactionLabeled: 'Delete'
		do: [ undoManager execute: (OPRemoveModelElementCommand model: nodeModel1 diagramController: diagramController) ].
	self deny: (diagramController hasControllerForModel: nodeModel1) description: 'Deleted model element should have no controller'.

	explorer showElement: nodeModel1.

	self
		deny: (diagramController hasControllerForModel: nodeModel1)
		description: 'Showing a deleted model element must not create a ghost controller'
]

{ #category : 'accessing' }
OPDiagramExplorerTest >> undoManager [ ^ undoManager
]
