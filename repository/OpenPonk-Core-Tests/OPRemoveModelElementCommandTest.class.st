"
Verifies transactional commands that remove domain model elements and cleanly tear down dependent diagram shapes.
"
Class {
	#name : 'OPRemoveModelElementCommandTest',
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
OPRemoveModelElementCommandTest >> setUp [
	| diagramElement projectController |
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

	diagramElement := OPOpenPonkDiagram forModelElement: containerModel.

	undoManager := OPUndoManager new.

	projectController := OPProjectController forProject: activeProject.
	projectController instVarNamed: #undoManager put: undoManager.

	diagramController := OPTestDiagramController new.
	projectController addDiagramController: diagramController.
	diagramController model: containerModel.
	diagramController diagramElement: diagramElement.
	diagramController canvasPresenter: (OPHeadlessCanvasPresenter new canvas: RSCanvas new; yourself).

	diagramController showInDiagramModel: nodeModel1.
	diagramController showInDiagramModel: nodeModel2.
	diagramController showInDiagramModel: edgeModel
]

{ #category : 'running' }
OPRemoveModelElementCommandTest >> tearDown [
	diagramController := nil.
	undoManager := nil.
	activeProject := nil.
	containerModel := nil.
	nodeModel1 := nil.
	nodeModel2 := nil.
	edgeModel := nil.
	super tearDown
]

{ #category : 'tests' }
OPRemoveModelElementCommandTest >> testAvailableDiagramsIgnoresNoShapeDiagramController [

	| projectController unrenderedDiagramController removeCommand |
	projectController := diagramController projectController.
	unrenderedDiagramController := OPTestDiagramController new.
	projectController addDiagramController: unrenderedDiagramController.

	removeCommand := OPRemoveModelElementCommand model: nodeModel1 projectController: projectController.

	self denyCollection: removeCommand availableDiagrams includesAny: { OPNoShape instance }.
	self assertCollection: removeCommand availableDiagrams includesAll: { diagramController diagramElement }
]

{ #category : 'tests' }
OPRemoveModelElementCommandTest >> testCaptureDiagramElementsSynchronizesBoundsFromRender [

	| canvas entityModel diagram diagramElement removeCommand capturedDescriptor project projectController |
	canvas := RSCanvas new.
	containerModel := OPTestContainerModel new.
	entityModel := OPTestEntityModel new.
	containerModel add: entityModel.
	project := OPProject named: 'TestHeadless'.
	project addModel: containerModel.
	projectController := OPProjectController forProject: project.
	diagram := OPOpenPonkDiagram forModelElement: containerModel.
	project addDiagram: diagram.

	diagramElement := OPTestBoundNode new.
	diagramElement modelElement: entityModel.
	diagramElement owningElement: diagram.
	diagram ownedElements add: diagramElement.
	diagramElement renderIn: canvas.
	diagramElement roassalShape translateTo: 150 @ 250.

	removeCommand := OPRemoveModelElementCommand model: entityModel projectController: projectController.

	capturedDescriptor := removeCommand diagramElementDescriptors detect: [ :eachDescriptor |
		                      eachDescriptor diagramElement == diagramElement ].

	self deny: capturedDescriptor geometryMemento identicalTo: nil.
	self assert: capturedDescriptor geometryMemento class equals: OPNodeBounds.
	self assert: capturedDescriptor geometryMemento position equals: 150 @ 250
]

{ #category : 'tests' }
OPRemoveModelElementCommandTest >> testCascadeRemovalAndUndoRedoForEdgeOnEdgeChainAcrossOpenAndClosedDiagrams [

	| project container nodeA nodeB nodeC nodeD hostEdge childEdge grandchildEdge triangleEdge openDiagram closedDiagram manager projectController openController closedNodeA closedNodeB closedNodeC closedNodeD closedHost closedChild closedGrandchild closedTriangle reopenedClosedCanvas reopenedClosedController |
	project := OPProject new.
	container := OPTestContainerModel new.
	container instVarNamed: #uuid put: UUID new.
	nodeA := OPTestEntityModel new.
	nodeA instVarNamed: #uuid put: UUID new.
	nodeB := OPTestEntityModel new.
	nodeB instVarNamed: #uuid put: UUID new.
	nodeC := OPTestEntityModel new.
	nodeC instVarNamed: #uuid put: UUID new.
	nodeD := OPTestEntityModel new.
	nodeD instVarNamed: #uuid put: UUID new.
	hostEdge := OPTestRelationModel new
		            source: nodeA;
		            target: nodeB;
		            yourself.
	hostEdge instVarNamed: #uuid put: UUID new.
	childEdge := OPTestRelationModel new
		             source: nodeC;
		             target: hostEdge;
		             yourself.
	childEdge instVarNamed: #uuid put: UUID new.
	grandchildEdge := OPTestRelationModel new
		                  source: nodeD;
		                  target: childEdge;
		                  yourself.
	grandchildEdge instVarNamed: #uuid put: UUID new.
	triangleEdge := OPTestRelationModel new
		                source: nodeA;
		                target: hostEdge;
		                yourself.
	triangleEdge instVarNamed: #uuid put: UUID new.
	container
		add: nodeA;
		add: nodeB;
		add: nodeC;
		add: nodeD;
		add: hostEdge;
		add: childEdge;
		add: grandchildEdge;
		add: triangleEdge.
	project addModel: container.

	openDiagram := OPOpenPonkDiagram forModelElement: container.
	closedDiagram := OPOpenPonkDiagram forModelElement: container.
	project addDiagram: openDiagram.
	project addDiagram: closedDiagram.

	manager := OPUndoManager new.
	projectController := OPProjectController forProject: project.
	projectController instVarNamed: #undoManager put: manager.

	openController := OPTestDiagramController new.
	projectController addDiagramController: openController.
	openController
		model: container;
		diagramElement: openDiagram;
		canvasPresenter: (OPHeadlessCanvasPresenter new
				 canvas: RSCanvas new;
				 yourself).
	openController
		showInDiagramModel: nodeA;
		showInDiagramModel: nodeB;
		showInDiagramModel: nodeC;
		showInDiagramModel: nodeD;
		showInDiagramModel: hostEdge;
		showInDiagramModel: childEdge;
		showInDiagramModel: grandchildEdge;
		showInDiagramModel: triangleEdge.
	(openController controllerForModel: childEdge) diagramElement
		targetAnchorBalance: 0.35;
		updateRenderFromSelf.
	(openController controllerForModel: grandchildEdge) diagramElement
		targetAnchorBalance: 0.7;
		updateRenderFromSelf.
	(openController controllerForModel: triangleEdge) diagramElement
		targetAnchorBalance: 0.6;
		updateRenderFromSelf.

	closedNodeA := OPTestBoundNode in: closedDiagram forModelElement: nodeA.
	closedNodeB := OPTestBoundNode in: closedDiagram forModelElement: nodeB.
	closedNodeC := OPTestBoundNode in: closedDiagram forModelElement: nodeC.
	closedNodeD := OPTestBoundNode in: closedDiagram forModelElement: nodeD.
	closedHost := OPTestEdge new
		              modelElement: hostEdge;
		              source: closedNodeA;
		              target: closedNodeB;
		              owningElement: closedDiagram;
		              yourself.
	closedChild := OPTestEdge new
		               modelElement: childEdge;
		               source: closedNodeC;
		               target: closedHost;
		               targetAnchorBalance: 0.35;
		               owningElement: closedDiagram;
		               yourself.
	closedGrandchild := OPTestEdge new
		                    modelElement: grandchildEdge;
		                    source: closedNodeD;
		                    target: closedChild;
		                    targetAnchorBalance: 0.7;
		                    owningElement: closedDiagram;
		                    yourself.
	closedTriangle := OPTestEdge new
		                  modelElement: triangleEdge;
		                  source: closedNodeA;
		                  target: closedHost;
		                  targetAnchorBalance: 0.6;
		                  owningElement: closedDiagram;
		                  yourself.

	manager inTransaction: [ manager execute: (OPRemoveModelElementCommand model: hostEdge projectController: projectController) ].

	self assert: container entities size equals: 4.
	self assert: openController controllers size equals: 4.
	self assert: closedDiagram ownedElements size equals: 4.
	self assert: (openController canvas shapes count: [ :each | each hasProperty: OPRSEdgeEndpointAnchor ]) equals: 0.

	manager undo.

	self assert: container entities size equals: 8.
	self assert: openController controllers size equals: 8.
	self assert: closedDiagram ownedElements size equals: 8.
	self assert: (openController controllerForModel: childEdge) diagramElement targetAnchorBalance closeTo: 0.35.
	self assert: (openController controllerForModel: grandchildEdge) diagramElement targetAnchorBalance closeTo: 0.7.
	self assert: (openController controllerForModel: triangleEdge) diagramElement targetAnchorBalance closeTo: 0.6.
	self assert: closedChild target identicalTo: closedHost.
	self assert: closedGrandchild target identicalTo: closedChild.
	self assert: closedTriangle target identicalTo: closedHost.
	self assert: (openController canvas shapes count: [ :each | each hasProperty: OPRSEdgeEndpointAnchor ]) equals: 3.

	manager redo.

	self assert: container entities size equals: 4.
	self assert: openController controllers size equals: 4.
	self assert: closedDiagram ownedElements size equals: 4.
	self assert: (openController canvas shapes count: [ :each | each hasProperty: OPRSEdgeEndpointAnchor ]) equals: 0.

	manager undo.

	self assert: container entities size equals: 8.
	self assert: openController controllers size equals: 8.
	self assert: (openController canvas shapes count: [ :each | each hasProperty: OPRSEdgeEndpointAnchor ]) equals: 3.

	manager inTransaction: [ manager execute: (OPRemoveModelElementCommand model: nodeA projectController: projectController) ].

	self assert: container entities size equals: 3.
	self assert: openController controllers size equals: 3.
	self assert: closedDiagram ownedElements size equals: 3.
	self assert: (openController canvas shapes count: [ :each | each hasProperty: OPRSEdgeEndpointAnchor ]) equals: 0.

	manager undo.

	self assert: container entities size equals: 8.
	self assert: openController controllers size equals: 8.
	self assert: closedDiagram ownedElements size equals: 8.
	self assert: (openController controllerForModel: childEdge) diagramElement targetAnchorBalance closeTo: 0.35.
	self assert: (openController controllerForModel: grandchildEdge) diagramElement targetAnchorBalance closeTo: 0.7.
	self assert: (openController controllerForModel: triangleEdge) diagramElement targetAnchorBalance closeTo: 0.6.
	self assert: (openController canvas shapes count: [ :each | each hasProperty: OPRSEdgeEndpointAnchor ]) equals: 3.

	reopenedClosedCanvas := RSCanvas new.
	reopenedClosedController := OPTestDiagramController new.
	projectController addDiagramController: reopenedClosedController.
	reopenedClosedController
		model: container;
		diagramElement: closedDiagram;
		canvasPresenter: (OPHeadlessCanvasPresenter new
				 canvas: reopenedClosedCanvas;
				 yourself).
	reopenedClosedController diagramFocused.

	self assert: reopenedClosedController controllers size equals: 8.
	self assert: (reopenedClosedCanvas shapes count: [ :each | each hasProperty: OPRSEdgeEndpointAnchor ]) equals: 3
]

{ #category : 'tests' }
OPRemoveModelElementCommandTest >> testCascadeRemovalAndUndoRedoMultiDiagramWithEdgeAndWaypoints [

	| project container nodeA nodeB edge diagram1 diagram2 controller1 controller2 manager command nodeElement1 nodeElement2 edgeElement1 edgeElement2 initialWaypoints projectController |
	project := OPProject new.
	container := OPTestContainerModel new.
	container instVarNamed: #uuid put: UUID new.
	nodeA := OPTestEntityModel new.
	nodeA instVarNamed: #uuid put: UUID new.
	nodeB := OPTestEntityModel new.
	nodeB instVarNamed: #uuid put: UUID new.
	edge := OPTestRelationModel new.
	edge instVarNamed: #uuid put: UUID new.
	edge source: nodeA.
	edge target: nodeB.
	container add: nodeA.
	container add: nodeB.
	container add: edge.
	project addModel: container.

	diagram1 := OPOpenPonkDiagram forModelElement: container.
	diagram2 := OPOpenPonkDiagram forModelElement: container.
	project addDiagram: diagram1.
	project addDiagram: diagram2.

	manager := OPUndoManager new.
	projectController := OPProjectController forProject: project.
	projectController instVarNamed: #undoManager put: manager.

	controller1 := OPTestDiagramController new.
	projectController addDiagramController: controller1.
	controller1
		model: container;
		diagramElement: diagram1.
	controller1 canvasPresenter: (OPHeadlessCanvasPresenter new
			 canvas: RSCanvas new;
			 yourself).

	controller2 := OPTestDiagramController new.
	projectController addDiagramController: controller2.
	controller2
		model: container;
		diagramElement: diagram2.
	controller2 canvasPresenter: (OPHeadlessCanvasPresenter new
			 canvas: RSCanvas new;
			 yourself).

	controller1
		showInDiagramModel: nodeA;
		showInDiagramModel: nodeB;
		showInDiagramModel: edge.
	controller2
		showInDiagramModel: nodeA;
		showInDiagramModel: nodeB;
		showInDiagramModel: edge.

	nodeElement1 := (controller1 controllerForModel: nodeA) diagramElement.
	nodeElement2 := (controller2 controllerForModel: nodeA) diagramElement.
	nodeElement1 bounds: (OPNodeBounds withPosition: 100 @ 100 extent: 50 @ 50).
	nodeElement2 bounds: (OPNodeBounds withPosition: 300 @ 300 extent: 80 @ 80).

	initialWaypoints := {
		                    (10 @ 10).
		                    (50 @ 50).
		                    (100 @ 100) }.
	edgeElement1 := (controller1 controllerForModel: edge) diagramElement.
	edgeElement2 := (controller2 controllerForModel: edge) diagramElement.
	edgeElement1 waypoints: initialWaypoints copy.
	edgeElement2 waypoints: initialWaypoints copy.

	command := OPRemoveModelElementCommand model: nodeA projectController: projectController.
	manager inTransaction: [ manager execute: command ].

	self assert: controller1 controllers size equals: 1.
	self assert: controller2 controllers size equals: 1.
	self assert: container entities size equals: 1.

	manager undo.

	self assert: controller1 controllers size equals: 3.
	self assert: controller2 controllers size equals: 3.
	self assert: container entities size equals: 3.
	self assert: (controller1 controllerForModel: nodeA) diagramElement bounds position equals: 100 @ 100.
	self assert: (controller2 controllerForModel: nodeA) diagramElement bounds position equals: 300 @ 300.
	self assert: (controller1 controllerForModel: edge) diagramElement waypoints equals: initialWaypoints.
	self assert: (controller2 controllerForModel: edge) diagramElement waypoints equals: initialWaypoints.
	self assert: (controller1 controllerForModel: edge) diagramElement source equals: nodeElement1.
	self assertCollection: nodeElement1 sourceEdges includesAll: { (controller1 controllerForModel: edge) diagramElement }.

	manager redo.

	self assert: controller1 controllers size equals: 1.
	self assert: controller2 controllers size equals: 1.
	self assert: container entities size equals: 1
]

{ #category : 'tests' }
OPRemoveModelElementCommandTest >> testCascadeRemovalAndUndoRedoWithoutDiagramInProject [

	| removeCommand |
	self assert: diagramController controllers size equals: 3.
	self assert: containerModel entities size equals: 3.

	removeCommand := OPRemoveModelElementCommand model: nodeModel1 diagramController: diagramController.
	undoManager inTransaction: [ undoManager execute: removeCommand ].

	self assert: diagramController controllers size equals: 1.
	self assert: containerModel entities size equals: 1.
	self denyCollection: containerModel entities includesAny: { nodeModel1 }.
	self denyCollection: containerModel entities includesAny: { edgeModel }.

	undoManager undo.
	self assert: diagramController controllers size equals: 3.
	self assert: containerModel entities size equals: 3.
	self assertCollection: containerModel entities includesAll: { nodeModel1 }.
	self assertCollection: containerModel entities includesAll: { edgeModel }.

	undoManager redo.
	self assert: diagramController controllers size equals: 1.
	self assert: containerModel entities size equals: 1.
	self denyCollection: containerModel entities includesAny: { nodeModel1 }.
	self denyCollection: containerModel entities includesAny: { edgeModel }
]

{ #category : 'tests' }
OPRemoveModelElementCommandTest >> testExecuteRunsAuxiliaryRemovalCommandsInTransactionAndUndoesThem [

	| projectController viewModel auxiliaryTarget auxiliaryCommand removeCommand |
	projectController := diagramController projectController.
	viewModel := projectController viewModelRegistry viewModelFor: nodeModel1.
	auxiliaryTarget := OPUndoTestViewModel new.
	auxiliaryTarget name: 'BeforeRemoval'.
	auxiliaryCommand := OPPropertyChangeCommand
		                    viewModel: auxiliaryTarget
		                    selector: #name
		                    oldValue: 'BeforeRemoval'
		                    newValue: 'ClearedByRemoval'.
	(viewModel stub auxiliaryRemovalCommandsIn: projectController) willReturn: { auxiliaryCommand }.

	removeCommand := OPRemoveModelElementCommand model: nodeModel1 projectController: projectController.
	undoManager inTransaction: [ undoManager execute: removeCommand ].

	self assert: auxiliaryTarget name equals: 'ClearedByRemoval'.

	undoManager undo.
	self assert: auxiliaryTarget name equals: 'BeforeRemoval'.

	undoManager redo.
	self assert: auxiliaryTarget name equals: 'ClearedByRemoval'
]

{ #category : 'tests' }
OPRemoveModelElementCommandTest >> testRemoveDependentModelsDeduplicatesAndRemovesInReverseDeclaredOrder [

	| extraEdges selfLoopEdge expectedOrder removedOrder node1ViewModel containerViewModel |
	extraEdges := (1 to: 5) collect: [ :eachIndex |
			              | relation |
			              relation := OPTestRelationModel new
				                          name: 'depEdge' , eachIndex asString;
				                          source: nodeModel1;
				                          target: nodeModel2;
				                          yourself.
			              relation instVarNamed: #uuid put: UUID new.
			              containerModel add: relation.
			              relation ].
	selfLoopEdge := OPTestRelationModel new
		                name: 'selfLoop';
		                source: nodeModel1;
		                target: nodeModel1;
		                yourself.
	selfLoopEdge instVarNamed: #uuid put: UUID new.
	containerModel add: selfLoopEdge.
	expectedOrder := { edgeModel } , extraEdges , { selfLoopEdge }.

	node1ViewModel := diagramController viewModelRegistry viewModelFor: nodeModel1.
	self assert: node1ViewModel dependentElements isSequenceable description: 'dependentElements must be sequenceable'.
	self assert: node1ViewModel dependentElements asArray equals: expectedOrder.

	removedOrder := OrderedCollection new.
	expectedOrder do: [ :eachEdge |
			| eachViewModel |
			eachViewModel := diagramController viewModelRegistry viewModelFor: eachEdge.
			eachViewModel announcer when: OPModelRemoved do: [ :event | removedOrder add: event model ] for: self ].

	node1ViewModel removeDependentModels.

	self assert: removedOrder asArray equals: expectedOrder reversed.

	containerViewModel := diagramController viewModelRegistry viewModelFor: containerModel.
	containerViewModel stub childrenModels willReturn: {
			nodeModel1.
			nodeModel2.
			nodeModel1.
			edgeModel }.
	self assert: containerViewModel dependentElements isSequenceable description: 'dependentElements must be sequenceable'.
	self assert: containerViewModel dependentElements asArray equals: {
			nodeModel1.
			nodeModel2.
			edgeModel }
]

{ #category : 'tests' }
OPRemoveModelElementCommandTest >> testRemoveElementCascadesToUncachedDependentAndUndoRestoresIt [

	| uncachedRelation viewModelRegistry |
	uncachedRelation := OPTestRelationModel new
		                    source: nodeModel1;
		                    target: nodeModel2;
		                    yourself.
	uncachedRelation instVarNamed: #uuid put: UUID new.
	containerModel add: uncachedRelation.
	viewModelRegistry := diagramController projectController viewModelRegistry.

	self
		deny: (viewModelRegistry hasViewModelFor: uncachedRelation)
		description: 'Dependent relation must not be in ViewModel cache before removal'.

	undoManager inTransaction: [
		undoManager execute: (OPRemoveModelElementCommand model: nodeModel1 diagramController: diagramController) ].

	self denyCollection: containerModel entities includesAny: {
			nodeModel1.
			uncachedRelation }.

	undoManager undo.

	self assertCollection: containerModel entities includesAll: {
			nodeModel1.
			uncachedRelation }.
	self assert: uncachedRelation source identicalTo: nodeModel1.
	self assert: uncachedRelation target identicalTo: nodeModel2.

	undoManager redo.

	self denyCollection: containerModel entities includesAny: {
			nodeModel1.
			uncachedRelation }
]

{ #category : 'tests' }
OPRemoveModelElementCommandTest >> testRemoveNodePreservesOrderedDependentEdgesOnUndo [

	| extraEdges expectedEdgeOrder restoredEdges projectController |
	projectController := diagramController projectController.
	extraEdges := (1 to: 5) collect: [ :eachIndex |
			              | relation |
			              relation := OPTestRelationModel new
				                          name: 'edge' , eachIndex asString;
				                          source: nodeModel1;
				                          target: nodeModel2;
				                          yourself.
			              relation instVarNamed: #uuid put: UUID new.
			              containerModel add: relation.
			              diagramController showInDiagramModel: relation.
			              relation ].
	expectedEdgeOrder := { edgeModel } , extraEdges.

	undoManager inTransaction: [
		undoManager execute: (OPRemoveModelElementCommand model: nodeModel1 projectController: projectController) ].

	self assert: containerModel entities asArray equals: { nodeModel2 }.

	undoManager undo.
	restoredEdges := containerModel entities select: [ :eachElement | eachElement isKindOf: OPTestRelationModel ].
	self assert: restoredEdges asArray equals: expectedEdgeOrder.

	undoManager redo.
	self assert: containerModel entities asArray equals: { nodeModel2 }.

	undoManager undo.
	restoredEdges := containerModel entities select: [ :eachElement | eachElement isKindOf: OPTestRelationModel ].
	self assert: restoredEdges asArray equals: expectedEdgeOrder
]

{ #category : 'tests' }
OPRemoveModelElementCommandTest >> testRemoveRootModelWithoutOwnerSucceedsAndRestoresOnUndo [

	| rootModel project projectController removeCommand |
	project := OPProject named: 'RootModelTest'.
	rootModel := OPTestContainerModel new.
	rootModel name: 'RootContainer'.
	project addModel: rootModel.
	projectController := OPProjectController forProject: project.

	self assertCollection: project models hasSameElements: { rootModel }.

	removeCommand := OPRemoveModelElementCommand model: rootModel projectController: projectController.

	projectController undoManager execute: removeCommand.
	self assertEmpty: project models.

	projectController undoManager undo.
	self assertCollection: project models hasSameElements: { rootModel }.

	projectController undoManager redo.
	self assertEmpty: project models
]
