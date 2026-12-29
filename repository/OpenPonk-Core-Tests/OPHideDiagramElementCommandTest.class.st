"
Tests transactional commands that hide diagram elements while preserving their underlying domain model entities.
"
Class {
	#name : 'OPHideDiagramElementCommandTest',
	#superclass : 'TestCase',
	#instVars : [
		'activeProject',
		'containerModel',
		'nodeModel1',
		'nodeModel2',
		'edgeModel',
		'diagramController',
		'undoManager'
	],
	#category : 'OpenPonk-Core-Tests-UndoRedo',
	#package : 'OpenPonk-Core-Tests',
	#tag : 'UndoRedo'
}

{ #category : 'running' }
OPHideDiagramElementCommandTest >> setUp [
	| diagramElement projectController testCanvas |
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
	projectController := OPProjectController forProject: activeProject.
	projectController instVarNamed: #undoManager put: undoManager.

	diagramController := OPTestDiagramController new.
	projectController addDiagramController: diagramController.
	diagramController model: containerModel.
	diagramController diagramElement: diagramElement.
	diagramController canvasPresenter: (OPHeadlessCanvasPresenter new canvas: testCanvas; yourself).

	diagramController showInDiagramModel: nodeModel1.
	diagramController showInDiagramModel: nodeModel2.
	diagramController showInDiagramModel: edgeModel
]

{ #category : 'tests' }
OPHideDiagramElementCommandTest >> testCaptureStateIgnoresNoShapeDiagramElement [

	| targetController command |
	targetController := diagramController controllerForModel: nodeModel1.
	targetController diagramElement: OPNoShape instance.

	command := OPHideDiagramElementCommand model: nodeModel1 diagramController: diagramController.

	self assert: command model identicalTo: nodeModel1.
	self assert: command diagram identicalTo: diagramController diagramElement.
	self assert: command projectController identicalTo: diagramController projectController.
	self assert: command diagramController identicalTo: diagramController
]

{ #category : 'tests' }
OPHideDiagramElementCommandTest >> testHideHostEdgeCascadesToChildAndGrandchildEdgesAndUndoRedoRestoresInOrder [

	| nodeModel3 nodeModel4 childEdgeModel grandchildEdgeModel hostEdgeElement childEdgeElement grandchildEdgeElement hideCommand capturedElements |
	nodeModel3 := OPTestEntityModel new.
	nodeModel3 instVarNamed: #uuid put: UUID new.
	nodeModel4 := OPTestEntityModel new.
	nodeModel4 instVarNamed: #uuid put: UUID new.
	childEdgeModel := OPTestRelationModel new
		                  source: nodeModel3;
		                  target: edgeModel;
		                  yourself.
	childEdgeModel instVarNamed: #uuid put: UUID new.
	grandchildEdgeModel := OPTestRelationModel new
		                       source: nodeModel4;
		                       target: childEdgeModel;
		                       yourself.
	grandchildEdgeModel instVarNamed: #uuid put: UUID new.
	containerModel
		add: nodeModel3;
		add: nodeModel4;
		add: childEdgeModel;
		add: grandchildEdgeModel.

	diagramController
		showInDiagramModel: nodeModel3;
		showInDiagramModel: nodeModel4;
		showInDiagramModel: childEdgeModel;
		showInDiagramModel: grandchildEdgeModel.

	hostEdgeElement := (diagramController controllerForModel: edgeModel) diagramElement.
	childEdgeElement := (diagramController controllerForModel: childEdgeModel) diagramElement.
	grandchildEdgeElement := (diagramController controllerForModel: grandchildEdgeModel) diagramElement.
	childEdgeElement
		targetAnchorBalance: 0.3;
		updateRenderFromSelf.
	grandchildEdgeElement
		targetAnchorBalance: 0.7;
		updateRenderFromSelf.

	hideCommand := OPHideDiagramElementCommand model: edgeModel diagramController: diagramController.
	capturedElements := (hideCommand instVarNamed: #descriptors) collect: #diagramElement.
	self assert: capturedElements asArray equals: {
			hostEdgeElement.
			childEdgeElement.
			grandchildEdgeElement }.

	undoManager inTransaction: [ undoManager execute: hideCommand ].

	self assert: diagramController controllers size equals: 4.
	self deny: (diagramController hasControllerForModel: edgeModel) description: 'Host edge must be hidden'.
	self
		deny: (diagramController hasControllerForModel: childEdgeModel)
		description: 'Child edge attached to host edge must be hidden'.
	self
		deny: (diagramController hasControllerForModel: grandchildEdgeModel)
		description: 'Grandchild edge attached to child edge must be hidden'.
	self assert: (diagramController canvas shapes count: [ :each | each hasProperty: OPRSEdgeEndpointAnchor ]) equals: 0.

	undoManager undo.

	self assert: diagramController controllers size equals: 7.
	self assert: (diagramController hasControllerForModel: edgeModel) description: 'Undo must restore host edge'.
	self assert: (diagramController hasControllerForModel: childEdgeModel) description: 'Undo must restore child edge'.
	self assert: (diagramController hasControllerForModel: grandchildEdgeModel) description: 'Undo must restore grandchild edge'.
	self assert: (diagramController controllerForModel: childEdgeModel) diagramElement targetAnchorBalance closeTo: 0.3.
	self assert: (diagramController controllerForModel: grandchildEdgeModel) diagramElement targetAnchorBalance closeTo: 0.7.
	self assert: (diagramController canvas shapes count: [ :each | each hasProperty: OPRSEdgeEndpointAnchor ]) equals: 2.

	undoManager redo.

	self assert: diagramController controllers size equals: 4.
	self deny: (diagramController hasControllerForModel: edgeModel) description: 'Redo must hide host edge again'.
	self deny: (diagramController hasControllerForModel: childEdgeModel) description: 'Redo must hide child edge again'.
	self deny: (diagramController hasControllerForModel: grandchildEdgeModel) description: 'Redo must hide grandchild edge again'.
	self assert: (diagramController canvas shapes count: [ :each | each hasProperty: OPRSEdgeEndpointAnchor ]) equals: 0
]

{ #category : 'tests' }
OPHideDiagramElementCommandTest >> testHideModelNotInDiagramIsNoOp [

	| missingModel command |
	missingModel := OPTestEntityModel new.
	missingModel instVarNamed: #uuid put: UUID new.
	command := OPHideDiagramElementCommand model: missingModel diagramController: diagramController.

	undoManager execute: command.
	self assert: diagramController controllers size equals: 3.

	undoManager undo.
	self assert: diagramController controllers size equals: 3
]

{ #category : 'tests' }
OPHideDiagramElementCommandTest >> testHideNodeAndUndoRedo [

	| command node1Element initialBounds |
	node1Element := (diagramController controllerForModel: nodeModel1) diagramElement.
	initialBounds := OPNodeBounds withPosition: 40 @ 40 extent: 60 @ 60.
	node1Element bounds: initialBounds.

	command := OPHideDiagramElementCommand model: nodeModel1 diagramController: diagramController.

	undoManager inTransaction: [ undoManager execute: command ].

	self assert: diagramController controllers size equals: 1.
	self assert: (diagramController hasControllerForModel: nodeModel2) description: 'Unrelated node2 must remain visible in diagram'.
	self
		deny: (diagramController hasControllerForModel: nodeModel1)
		description: 'Hidden node1 must no longer have a controller in diagram'.
	self
		deny: (diagramController hasControllerForModel: edgeModel)
		description: 'Dependent edge connected to hidden node1 must also be hidden'.

	self assert: containerModel entities size equals: 3.
	self assertCollection: containerModel entities includesAll: { nodeModel1 }.
	self assertCollection: containerModel entities includesAll: { edgeModel }.

	undoManager undo.

	self assert: diagramController controllers size equals: 3.
	self
		assert: (diagramController hasControllerForModel: nodeModel1)
		description: 'Undoing hide command must restore controller for node1'.
	self
		assert: (diagramController hasControllerForModel: edgeModel)
		description: 'Undoing hide command must restore controller for dependent edge'.
	self assert: (diagramController controllerForModel: nodeModel1) diagramElement bounds position equals: 40 @ 40.
	self
		assert: (diagramController controllerForModel: edgeModel) diagramElement source
		equals: (diagramController controllerForModel: nodeModel1) diagramElement.

	undoManager redo.
	self assert: diagramController controllers size equals: 1.
	self deny: (diagramController hasControllerForModel: nodeModel1) description: 'Redoing hide command must hide node1 again'.
	self
		deny: (diagramController hasControllerForModel: edgeModel)
		description: 'Redoing hide command must hide dependent edge again'.
	self assert: containerModel entities size equals: 3
]

{ #category : 'tests' }
OPHideDiagramElementCommandTest >> testHideNodeCapturesConnectedEdgeOutsideDependentControllers [

	| node1ViewModel command |
	node1ViewModel := diagramController viewModelRegistry viewModelFor: nodeModel1.
	node1ViewModel stub dependentElements willReturn: #(  ).

	command := OPHideDiagramElementCommand model: nodeModel1 diagramController: diagramController.
	undoManager inTransaction: [ undoManager execute: command ].

	self deny: (diagramController hasControllerForModel: nodeModel1) description: 'Executing hide must remove node1 controller'.
	self
		deny: (diagramController hasControllerForModel: edgeModel)
		description: 'Executing hide must also remove visually attached edge controller outside dependentControllers'.

	undoManager undo.

	self assert: (diagramController hasControllerForModel: nodeModel1) description: 'Undoing hide must restore node1'.
	self
		assert: (diagramController hasControllerForModel: edgeModel)
		description: 'Undoing hide must restore connected visual edge discovered outside dependentControllers'
]

{ #category : 'tests' }
OPHideDiagramElementCommandTest >> testHideNodeTraversesControllerlessWrapperToOwnedChildController [

	| childModel node1Element wrapperElement childElement childController hideCommand |
	childModel := OPTestEntityModel new.
	childModel instVarNamed: #uuid put: UUID new.
	containerModel add: childModel.
	childController := diagramController showInDiagramModel: childModel.

	node1Element := (diagramController controllerForModel: nodeModel1) diagramElement.
	wrapperElement := OPTestPlainDiagramElement in: node1Element.
	childElement := childController diagramElement.
	childElement owningElement: wrapperElement.

	hideCommand := OPHideDiagramElementCommand model: nodeModel1 diagramController: diagramController.
	self assert: ((hideCommand instVarNamed: #descriptors) collect: #diagramElement as: Array) equals: {
			node1Element.
			childElement.
			(diagramController controllerForModel: edgeModel) diagramElement }.

	undoManager inTransaction: [ undoManager execute: hideCommand ].

	self deny: (diagramController hasControllerForModel: nodeModel1) description: 'Parent node must be hidden'.
	self
		deny: (diagramController hasControllerForModel: childModel)
		description: 'Child inside controllerless wrapper must be hidden'.

	undoManager undo.

	self assert: (diagramController hasControllerForModel: nodeModel1) description: 'Undo must restore parent node'.
	self
		assert: (diagramController hasControllerForModel: childModel)
		description: 'Undo must restore child inside controllerless wrapper'.
	self assert: childElement owningElement identicalTo: wrapperElement
]

{ #category : 'tests' }
OPHideDiagramElementCommandTest >> testHidePreservesDeclaredOrderOfDependentControllers [

	| extraEdges expectedEdgeModels expectedControllers expectedElements node1Controller hideCommand capturedElements |
	extraEdges := (1 to: 5) collect: [ :eachIndex |
			              | relation |
			              relation := OPTestRelationModel new
				                          name: 'hideEdge' , eachIndex asString;
				                          source: nodeModel1;
				                          target: nodeModel2;
				                          yourself.
			              relation instVarNamed: #uuid put: UUID new.
			              containerModel add: relation.
			              diagramController showInDiagramModel: relation.
			              relation ].
	expectedEdgeModels := { edgeModel } , extraEdges.
	node1Controller := diagramController controllerForModel: nodeModel1.
	expectedControllers := expectedEdgeModels collect: [ :eachEdge | diagramController controllerForModel: eachEdge ].
	self assert: node1Controller dependentControllers asArray equals: expectedControllers.

	expectedElements := { node1Controller diagramElement } , (expectedControllers collect: #diagramElement).
	hideCommand := OPHideDiagramElementCommand model: nodeModel1 diagramController: diagramController.
	capturedElements := (hideCommand instVarNamed: #descriptors) collect: #diagramElement as: Array.
	self assert: capturedElements equals: expectedElements.

	undoManager inTransaction: [ undoManager execute: hideCommand ].
	self assert: diagramController controllers size equals: 1.

	undoManager undo.
	self assert: diagramController controllers size equals: 8.
	expectedEdgeModels do: [ :eachEdge |
			self
				assert: (diagramController hasControllerForModel: eachEdge)
				description: 'Undoing hide must restore every dependent edge controller' ]
]

{ #category : 'tests' }
OPHideDiagramElementCommandTest >> testOpenDiagramControllerReturnsNilWhenClosedOrDetached [

	| projectController command |
	projectController := diagramController projectController.
	command := OPHideDiagramElementCommand model: nodeModel1 diagramController: diagramController.
	self assert: command openDiagramController identicalTo: diagramController.

	projectController removeDiagramController: diagramController.
	self assert: command openDiagramController identicalTo: nil.
	self assert: command diagramController identicalTo: nil.

	projectController addDiagramController: diagramController.
	diagramController diagramElement removeRender.
	self assert: command openDiagramController identicalTo: nil
]

{ #category : 'tests' }
OPHideDiagramElementCommandTest >> testRedoHideWhileDiagramClosedDetachesElementsFromDiagram [

	| command projectController diagram |
	command := OPHideDiagramElementCommand model: nodeModel1 diagramController: diagramController.
	undoManager inTransaction: [ undoManager execute: command ].

	projectController := diagramController projectController.
	diagram := diagramController diagramElement.
	self assert: diagram ownedElements size equals: 1.

	projectController removeDiagramController: diagramController.
	diagramController removeAllControllers.
	diagramController removeController.

	undoManager undo.
	self assert: diagram ownedElements size equals: 3.

	undoManager redo.
	self assert: diagram ownedElements size equals: 1.
	self assert: diagram ownedElements anyOne modelElement identicalTo: nodeModel2.

	undoManager undo.
	self assert: diagram ownedElements size equals: 3
]

{ #category : 'tests' }
OPHideDiagramElementCommandTest >> testUndoRedoWorksAfterClosingAndReopeningDiagramWithNewController [

	| command node1Element projectController diagram reopenedCanvas reopenedDiagramController |
	node1Element := (diagramController controllerForModel: nodeModel1) diagramElement.
	node1Element bounds: (OPNodeBounds withPosition: 40 @ 40 extent: 60 @ 60).

	command := OPHideDiagramElementCommand model: nodeModel1 diagramController: diagramController.
	undoManager inTransaction: [ undoManager execute: command ].

	projectController := diagramController projectController.
	diagram := diagramController diagramElement.
	projectController removeDiagramController: diagramController.
	diagramController removeAllControllers.
	diagramController removeRender.

	reopenedCanvas := RSCanvas new.
	diagram canvas: reopenedCanvas.
	reopenedDiagramController := OPTestDiagramController new.
	projectController addDiagramController: reopenedDiagramController.
	reopenedDiagramController model: containerModel.
	reopenedDiagramController diagramElement: diagram.
	reopenedDiagramController canvasPresenter: (OPHeadlessCanvasPresenter new
			 canvas: reopenedCanvas;
			 yourself).
	reopenedDiagramController showDiagramElement: diagram.

	self assert: command openDiagramController identicalTo: reopenedDiagramController.
	self assert: reopenedDiagramController controllers size equals: 1.
	self assertEmpty: diagramController controllers.

	undoManager undo.
	self assert: reopenedDiagramController controllers size equals: 3.
	self
		assert: (reopenedDiagramController hasControllerForModel: nodeModel1)
		description: 'Undoing hide after reopen must restore node1 on the new diagram controller'.
	self
		assert: (reopenedDiagramController hasControllerForModel: edgeModel)
		description: 'Undoing hide after reopen must restore connected edge on the new diagram controller'.
	self assert: (reopenedDiagramController controllerForModel: nodeModel1) diagramElement bounds position equals: 40 @ 40.
	self assertEmpty: diagramController controllers.

	undoManager redo.
	self assert: reopenedDiagramController controllers size equals: 1.
	self
		deny: (reopenedDiagramController hasControllerForModel: nodeModel1)
		description: 'Redoing hide after reopen must hide node1 on the new diagram controller'.
	self
		deny: (reopenedDiagramController hasControllerForModel: edgeModel)
		description: 'Redoing hide after reopen must hide connected edge on the new diagram controller'.
	self
		assert: (reopenedDiagramController hasControllerForModel: nodeModel2)
		description: 'Unrelated node2 must remain visible on the new diagram controller'.
	self assertEmpty: diagramController controllers
]
