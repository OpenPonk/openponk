"
Integration and unit tests verifying core edge-to-edge endpoint anchoring, cycle detection, geometry mementos, rendering updates, and render cleanup in headless diagram environments.
"
Class {
	#name : 'OPEdgeEndpointAnchorIntegrationTest',
	#superclass : 'TestCase',
	#instVars : [
		'canvas',
		'project',
		'projectController',
		'diagramController'
	],
	#category : 'OpenPonk-Core-Tests-DiagramElements',
	#package : 'OpenPonk-Core-Tests',
	#tag : 'DiagramElements'
}

{ #category : 'helpers' }
OPEdgeEndpointAnchorIntegrationTest >> addEntityNamed: aName at: aPosition [

	| entityModel entityController |
	entityModel := OPTestEntityModel new.
	entityModel instVarNamed: #uuid put: UUID new.
	entityModel name: aName.
	diagramController model add: entityModel.
	entityController := diagramController showWithoutDependentInDiagramModel: entityModel.
	entityController diagramElement
		bounds: (OPNodeBounds withPosition: aPosition extent: 50 @ 50);
		updateRenderFromSelf.
	^ entityController
]

{ #category : 'helpers' }
OPEdgeEndpointAnchorIntegrationTest >> addRelationFrom: aSourceModel to: aTargetModel [

	| relationModel |
	relationModel := OPTestRelationModel new.
	relationModel instVarNamed: #uuid put: UUID new.
	relationModel source: aSourceModel.
	relationModel target: aTargetModel.
	diagramController model add: relationModel.
	^ diagramController showWithoutDependentInDiagramModel: relationModel
]

{ #category : 'helpers' }
OPEdgeEndpointAnchorIntegrationTest >> anchorShapesOnCanvas [

	^ canvas shapes select: [ :each | each hasProperty: OPRSEdgeEndpointAnchor ]
]

{ #category : 'running' }
OPEdgeEndpointAnchorIntegrationTest >> setUp [

	| containerModel diagram |
	super setUp.
	OPPluginRegistry setDefault: (OPPluginRegistry new
			 add: OPTestPlugin new;
			 yourself).
	canvas := RSCanvas new.
	containerModel := OPTestContainerModel new.
	containerModel instVarNamed: #uuid put: UUID new.
	project := OPProject named: 'Edge Anchor Test'.
	project addModel: containerModel.
	diagram := OPOpenPonkDiagram forModelElement: containerModel.
	project addDiagram: diagram.
	projectController := OPProjectController forProject: project.
	diagramController := OPTestDiagramController new.
	projectController addDiagramController: diagramController.
	diagramController model: containerModel.
	diagramController diagramElement: diagram.
	diagramController canvasPresenter: (OPHeadlessCanvasPresenter new
			 canvas: canvas;
			 yourself).
	diagramController diagramFocused
]

{ #category : 'running' }
OPEdgeEndpointAnchorIntegrationTest >> tearDown [

	OPPluginRegistry resetDefault.
	super tearDown
]

{ #category : 'tests' }
OPEdgeEndpointAnchorIntegrationTest >> testClickPositionCreationSetsInitialBalancesAndPreservesAcrossUndoRedo [

	| nodeA nodeB nodeC hostController newController createdEdge secondController secondEdge undoManager |
	nodeA := self addEntityNamed: 'A' at: 0 @ 0.
	nodeB := self addEntityNamed: 'B' at: 200 @ 0.
	nodeC := self addEntityNamed: 'C' at: 100 @ 120.
	hostController := self addRelationFrom: nodeA model to: nodeB model.
	"Host edge runs from 25@0 to 175@0 (length 150); x = 62.5 is balance 0.25, x = 137.5 is balance 0.75"
	undoManager := projectController undoManager.

	"Node -> Edge created with click position on host edge"
	newController := OPTestRelationController new.
	nodeC addAsSourceFor: newController onPosition: 100 @ 120.
	hostController addAsTargetFor: newController onPosition: 62.5 @ 0.
	createdEdge := newController diagramElement.
	self assert: createdEdge sourceAnchorBalance identicalTo: nil.
	self assert: createdEdge targetAnchorBalance closeTo: 0.25.
	self assert: createdEdge targetEndpointAnchor balance closeTo: 0.25.

	undoManager undo.
	self deny: createdEdge isRendered description: 'Undoing creation must remove edge render'.
	undoManager redo.
	self assert: createdEdge isRendered description: 'Redoing creation must re-render edge'.
	self assert: createdEdge targetAnchorBalance closeTo: 0.25.
	self assert: createdEdge targetEndpointAnchor balance closeTo: 0.25.

	"Edge -> Edge created with click positions on both host edges"
	secondController := OPTestRelationController new.
	hostController addAsSourceFor: secondController onPosition: 137.5 @ 0.
	createdEdge roassalShape update.
	(diagramController controllerForModel: createdEdge modelElement)
		addAsTargetFor: secondController
		onPosition: createdEdge roassalShape controlPoints first.
	secondEdge := secondController diagramElement.
	self assert: secondEdge sourceAnchorBalance closeTo: 0.75.
	self assert: secondEdge sourceEndpointAnchor balance closeTo: 0.75.
	self assert: secondEdge targetAnchorBalance closeTo: 0.0.
	self assert: secondEdge targetEndpointAnchor balance closeTo: 0.0
]

{ #category : 'tests' }
OPEdgeEndpointAnchorIntegrationTest >> testCycleDetectionAndSourceTargetAndRenderGuards [

	| nodeA nodeB childNode grandchildNode edgeOne edgeTwo edgeThree edgeLabel unrenderedHost unrenderedChild corruptedEdgeA corruptedEdgeB |
	nodeA := OPTestBoundNode new.
	nodeB := OPTestBoundNode new.
	childNode := OPTestBoundNode in: nodeA.
	grandchildNode := OPTestBoundNode in: childNode.
	edgeOne := OPTestEdge new.
	edgeTwo := OPTestEdge new.
	edgeThree := OPTestEdge new.

	self assert: (childNode dependsOnDiagramElement: nodeA) description: 'Owned child node must depend on its owning element'.
	self
		assert: (grandchildNode dependsOnDiagramElement: nodeA)
		description: 'Grandchild node must transitively depend on ancestor owning element'.
	self deny: (nodeA dependsOnDiagramElement: childNode) description: 'Owning element must not depend on its child'.
	self deny: (nodeA dependsOnDiagramElement: edgeOne) description: 'Unrelated node must not depend on an edge'.
	self deny: (OPNoShape instance dependsOnDiagramElement: edgeOne) description: 'OPNoShape never depends on any diagram element'.
	self deny: (edgeOne dependsOnDiagramElement: nil) description: 'Nil is never a dependency'.
	self deny: (edgeOne dependsOnDiagramElement: OPNoShape instance) description: 'OPNoShape is never a dependency'.
	self deny: (edgeOne wouldCreateEdgeCycleWith: nil) description: 'Nil endpoint never creates a cycle'.
	self deny: (edgeOne wouldCreateEdgeCycleWith: OPNoShape instance) description: 'OPNoShape endpoint never creates a cycle'.

	edgeOne
		source: nodeA;
		target: nodeA.
	self assert: edgeOne source identicalTo: nodeA.
	self assert: edgeOne target identicalTo: nodeA.

	edgeOne target: nodeB.
	edgeLabel := OPTestEdgeLabel in: edgeOne.
	self assert: (edgeLabel dependsOnDiagramElement: edgeOne) description: 'Edge label must depend on its owning edge'.
	self assert: (edgeLabel dependsOnDiagramElement: nodeA) description: 'Edge label must transitively depend on its edge endpoints'.
	self
		assert: (edgeOne wouldCreateEdgeCycleWith: edgeLabel)
		description: 'Attaching an edge to its own owned label must be detected as a cycle'.
	self should: [ edgeOne target: edgeLabel ] raise: AssertionFailure.

	edgeTwo
		source: edgeOne;
		target: edgeOne.
	self assert: edgeTwo source identicalTo: edgeOne.
	self assert: edgeTwo target identicalTo: edgeOne.
	self assert: (edgeTwo dependsOnDiagramElement: edgeOne) description: 'Child edge must depend on its host edge'.
	self assert: (edgeTwo dependsOnDiagramElement: nodeA) description: 'Child edge must transitively depend on host edge endpoints'.
	self deny: (edgeOne dependsOnDiagramElement: edgeTwo) description: 'Host edge must not depend on child edge'.

	edgeThree
		source: nodeA;
		target: edgeTwo.
	self assert: (edgeThree dependsOnDiagramElement: edgeOne) description: 'Three-hop child must depend on root host edge'.
	self assert: (edgeOne wouldCreateEdgeCycleWith: edgeOne) description: 'Self-attached edge is a cycle'.
	self assert: (edgeOne wouldCreateEdgeCycleWith: edgeTwo) description: 'Two-hop cycle must be detected'.
	self assert: (edgeOne wouldCreateEdgeCycleWith: edgeThree) description: 'Three-hop cycle must be detected'.

	self should: [ edgeOne source: edgeOne ] raise: AssertionFailure.
	self should: [ edgeOne target: edgeTwo ] raise: AssertionFailure.
	self should: [ edgeOne source: edgeThree ] raise: AssertionFailure.

	unrenderedHost := OPTestEdge new
		                  source: nodeA;
		                  target: nodeB;
		                  yourself.
	unrenderedChild := OPTestEdge new
		                   source: nodeA;
		                   target: unrenderedHost;
		                   yourself.
	self should: [ unrenderedChild targetRoassalShape ] raise: AssertionFailure.

	corruptedEdgeA := OPTestEdge new.
	corruptedEdgeB := OPTestEdge new.
	corruptedEdgeA instVarNamed: #source put: corruptedEdgeB.
	corruptedEdgeB instVarNamed: #source put: corruptedEdgeA.
	self
		assert: (corruptedEdgeA dependsOnDiagramElement: corruptedEdgeB)
		description: 'Cycle traversal must terminate and find cyclic peer'.
	self
		assert: (corruptedEdgeA dependsOnDiagramElement: corruptedEdgeA)
		description: 'Cycle traversal must detect self-reachability in a cycle'.
	self deny: (corruptedEdgeA dependsOnDiagramElement: nodeA) description: 'Cycle traversal must terminate on missing element'.
	self should: [ corruptedEdgeA sourceRoassalShape ] raise: AssertionFailure
]

{ #category : 'tests' }
OPEdgeEndpointAnchorIntegrationTest >> testDiagramControllerHandlesEdgeAnchorChangedEventWithUndoRedoAndGuards [

	| nodeA nodeB nodeC hostController childController childEdge undoManager unregisteredLine modelClearedLine |
	nodeA := self addEntityNamed: 'A' at: 0 @ 0.
	nodeB := self addEntityNamed: 'B' at: 200 @ 0.
	nodeC := self addEntityNamed: 'C' at: 100 @ 120.
	hostController := self addRelationFrom: nodeA model to: nodeB model.
	childController := self addRelationFrom: nodeC model to: hostController model.
	childEdge := childController diagramElement.
	undoManager := projectController undoManager.

	"Guards: nil line, unregistered line, non-edge shape, and unchanged balance are ignored"
	unregisteredLine := RSLine new.
	canvas announce: (OPRSEdgeAnchorChangedEvent new
			 line: nil;
			 endpoint: #target;
			 oldBalance: 0.5;
			 newBalance: 0.25;
			 yourself).
	canvas announce: (OPRSEdgeAnchorChangedEvent new
			 line: unregisteredLine;
			 endpoint: #target;
			 oldBalance: 0.5;
			 newBalance: 0.25;
			 yourself).
	canvas announce: (OPRSEdgeAnchorChangedEvent new
			 line: nodeA roassalShape;
			 endpoint: #target;
			 oldBalance: 0.5;
			 newBalance: 0.25;
			 yourself).
	canvas announce: (OPRSEdgeAnchorChangedEvent new
			 line: childEdge roassalShape;
			 endpoint: #target;
			 oldBalance: 0.5;
			 newBalance: 0.5;
			 yourself).
	self deny: undoManager canUndo description: 'Guarded anchor change events must not record undo commands'.

	"Valid anchor change via line model and via controllerForRoassalShape fallback"
	canvas announce: (OPRSEdgeAnchorChangedEvent new
			 line: childEdge roassalShape;
			 endpoint: #target;
			 oldBalance: 0.5;
			 newBalance: 0.25;
			 yourself).
	self assert: childEdge targetAnchorBalance closeTo: 0.25.
	self assert: childEdge targetEndpointAnchor balance closeTo: 0.25.
	self assert: undoManager canUndo description: 'Anchor change event must record an undoable command'.

	modelClearedLine := childEdge roassalShape.
	modelClearedLine model: nil.
	[
		canvas announce: (OPRSEdgeAnchorChangedEvent new
				 line: modelClearedLine;
				 endpoint: #target;
				 oldBalance: 0.25;
				 newBalance: 0.75;
				 yourself) ] ensure: [ modelClearedLine model: childEdge ].
	self assert: childEdge targetAnchorBalance closeTo: 0.75.

	"Undo/Redo reentrancy guard ignores events while undo/redo is executing"
	undoManager instVarNamed: #isExecutingUndoRedo put: true.
	[
		canvas announce: (OPRSEdgeAnchorChangedEvent new
				 line: childEdge roassalShape;
				 endpoint: #target;
				 oldBalance: 0.75;
				 newBalance: 0.1;
				 yourself) ] ensure: [ undoManager instVarNamed: #isExecutingUndoRedo put: false ].
	self assert: childEdge targetAnchorBalance closeTo: 0.75.

	undoManager undo.
	self assert: childEdge targetAnchorBalance closeTo: 0.25.
	undoManager undo.
	self assert: childEdge targetAnchorBalance closeTo: 0.5.
	self assert: childEdge targetEndpointAnchor balance closeTo: 0.5.

	undoManager redo.
	self assert: childEdge targetAnchorBalance closeTo: 0.25.
	self assert: childEdge targetEndpointAnchor balance closeTo: 0.25
]

{ #category : 'tests' }
OPEdgeEndpointAnchorIntegrationTest >> testDiagramFocusedLiftsNestedContainerDependenciesBeforeSiblingEdges [

	| containerNode innerNodeA innerNodeB outerNode hostEdge childEdge diagram containerShape innerShapeA innerShapeB outerShape hostShape childShape reopenedCanvas reopenedController renderedOrder |
	containerNode := OPTestEntityModel new.
	containerNode instVarNamed: #uuid put: UUID new.
	innerNodeA := OPTestEntityModel new.
	innerNodeA instVarNamed: #uuid put: UUID new.
	innerNodeB := OPTestEntityModel new.
	innerNodeB instVarNamed: #uuid put: UUID new.
	outerNode := OPTestEntityModel new.
	outerNode instVarNamed: #uuid put: UUID new.
	hostEdge := OPTestRelationModel new
		            source: innerNodeA;
		            target: innerNodeB;
		            yourself.
	hostEdge instVarNamed: #uuid put: UUID new.
	childEdge := OPTestRelationModel new
		             source: outerNode;
		             target: hostEdge;
		             yourself.
	childEdge instVarNamed: #uuid put: UUID new.
	diagramController model
		add: containerNode;
		add: innerNodeA;
		add: innerNodeB;
		add: outerNode;
		add: hostEdge;
		add: childEdge.

	diagram := OPOpenPonkDiagram forModelElement: diagramController model.
	project addDiagram: diagram.
	containerShape := OPTestBoundNode in: diagram forModelElement: containerNode.
	innerShapeA := OPTestBoundNode in: containerShape forModelElement: innerNodeA.
	innerShapeB := OPTestBoundNode in: containerShape forModelElement: innerNodeB.
	outerShape := OPTestBoundNode in: diagram forModelElement: outerNode.
	hostShape := OPTestEdge new
		             modelElement: hostEdge;
		             source: innerShapeA;
		             target: innerShapeB;
		             owningElement: diagram;
		             yourself.
	childShape := OPTestEdge new
		              modelElement: childEdge;
		              source: outerShape;
		              target: hostShape;
		              targetAnchorBalance: 0.4;
		              owningElement: diagram;
		              yourself.

	diagram ownedElements removeAll.
	{
		childShape.
		hostShape.
		outerShape.
		containerShape } do: [ :each | diagram ownedElements uncheckedAdd: each ].

	renderedOrder := OrderedCollection new.
	{
		containerShape.
		innerShapeA.
		innerShapeB.
		outerShape.
		hostShape.
		childShape } do: [ :eachShape |
			eachShape announcer
				when: OPDiagramElementRenderedAnnouncement
				do: [ :announcement | renderedOrder add: announcement diagramElement ]
				for: self ].

	reopenedCanvas := RSCanvas new.
	reopenedController := OPTestDiagramController new.
	projectController addDiagramController: reopenedController.
	reopenedController
		model: diagramController model;
		diagramElement: diagram;
		canvasPresenter: (OPHeadlessCanvasPresenter new
				 canvas: reopenedCanvas;
				 yourself).

	[ reopenedController diagramFocused ] ensure: [
			{
				containerShape.
				innerShapeA.
				innerShapeB.
				outerShape.
				hostShape.
				childShape } do: [ :eachShape | eachShape announcer unsubscribe: self ] ].

	self
		assert: (renderedOrder indexOf: containerShape) < (renderedOrder indexOf: hostShape)
		description: 'Sibling container owning edge endpoints must be rendered before the edge'.
	self
		assert: (renderedOrder indexOf: hostShape) < (renderedOrder indexOf: childShape)
		description: 'Host edge must be rendered before child edge attached to it'.
	self assert: childShape targetAnchorBalance closeTo: 0.4.
	self assert: childShape targetEndpointAnchor class identicalTo: OPRSEdgeEndpointAnchor
]

{ #category : 'tests' }
OPEdgeEndpointAnchorIntegrationTest >> testDiagramFocusedRendersReversedEdgeOnEdgeChainAndPriorityInTopologicalOrder [

	| nodeA nodeB nodeC nodeD hostEdge childEdge grandchildEdge boundaryElement noteElement controllerlessElement diagram reopenedCanvas reopenedController allShapes renderedOrder |
	nodeA := self addEntityNamed: 'A' at: 0 @ 0.
	nodeB := self addEntityNamed: 'B' at: 200 @ 0.
	nodeC := self addEntityNamed: 'C' at: 100 @ 120.
	nodeD := self addEntityNamed: 'D' at: 220 @ 160.
	hostEdge := (self addRelationFrom: nodeA model to: nodeB model) diagramElement.
	childEdge := (self addRelationFrom: nodeC model to: hostEdge modelElement) diagramElement.
	childEdge
		targetAnchorBalance: 0.3;
		updateRenderFromSelf.
	grandchildEdge := (self addRelationFrom: nodeD model to: childEdge modelElement) diagramElement.
	grandchildEdge
		targetAnchorBalance: 0.7;
		updateRenderFromSelf.

	diagram := diagramController diagramElement.
	boundaryElement := OPBoundary in: diagram.
	noteElement := OPNote in: diagram.
	controllerlessElement := OPTestPlainDiagramElement in: diagram.
	diagramController showDiagramElement: boundaryElement.
	diagramController showDiagramElement: noteElement.

	projectController removeDiagramController: diagramController.
	diagramController removeAllControllers.
	diagramController removeRender.

	allShapes := {
		             grandchildEdge.
		             childEdge.
		             hostEdge.
		             controllerlessElement.
		             noteElement.
		             boundaryElement.
		             nodeD diagramElement.
		             nodeC diagramElement.
		             nodeB diagramElement.
		             nodeA diagramElement }.
	diagram ownedElements removeAll.
	allShapes do: [ :each | diagram ownedElements uncheckedAdd: each ].

	renderedOrder := OrderedCollection new.
	allShapes do: [ :eachShape |
			eachShape announcer
				when: OPDiagramElementRenderedAnnouncement
				do: [ :announcement | renderedOrder add: announcement diagramElement ]
				for: self ].

	reopenedCanvas := RSCanvas new.
	reopenedController := OPTestDiagramController new.
	projectController addDiagramController: reopenedController.
	reopenedController
		model: diagramController model;
		diagramElement: diagram;
		canvasPresenter: (OPHeadlessCanvasPresenter new
				 canvas: reopenedCanvas;
				 yourself).

	[ reopenedController diagramFocused ] ensure: [ allShapes do: [ :eachShape | eachShape announcer unsubscribe: self ] ].

	self assert: reopenedController controllers size equals: 9.
	self
		assert: (renderedOrder indexOf: boundaryElement) < (renderedOrder indexOf: noteElement)
		description: 'Boundary (priority 5) must be rendered before Note (priority 10)'.
	self
		assert: (renderedOrder indexOf: nodeA diagramElement) < (renderedOrder indexOf: hostEdge)
		description: 'Endpoint nodes must be rendered before host edge'.
	self
		assert: (renderedOrder indexOf: hostEdge) < (renderedOrder indexOf: childEdge)
		description: 'Host edge must be rendered before child edge'.
	self
		assert: (renderedOrder indexOf: childEdge) < (renderedOrder indexOf: grandchildEdge)
		description: 'Child edge must be rendered before grandchild edge'.
	self assert: childEdge targetAnchorBalance closeTo: 0.3.
	self assert: grandchildEdge targetAnchorBalance closeTo: 0.7.
	self assert: (reopenedCanvas shapes count: [ :each | each hasProperty: OPRSEdgeEndpointAnchor ]) equals: 2
]

{ #category : 'tests' }
OPEdgeEndpointAnchorIntegrationTest >> testEdgeToEdgeAndThreeHopPropagationOnHostMoveAndWaypoints [

	| nodeA nodeB nodeC nodeD nodeE hostOne hostTwo bridgeEdge thirdHopEdge |
	nodeA := self addEntityNamed: 'A' at: 0 @ 0.
	nodeB := self addEntityNamed: 'B' at: 200 @ 0.
	nodeC := self addEntityNamed: 'C' at: 0 @ 200.
	nodeD := self addEntityNamed: 'D' at: 200 @ 200.
	nodeE := self addEntityNamed: 'E' at: 300 @ 100.

	hostOne := self addRelationFrom: nodeA model to: nodeB model.
	hostTwo := self addRelationFrom: nodeC model to: nodeD model.
	bridgeEdge := (self addRelationFrom: hostOne model to: hostTwo model) diagramElement.
	thirdHopEdge := (self addRelationFrom: bridgeEdge modelElement to: nodeE model) diagramElement.

	self assert: bridgeEdge sourceEndpointAnchor class identicalTo: OPRSEdgeEndpointAnchor.
	self assert: bridgeEdge targetEndpointAnchor class identicalTo: OPRSEdgeEndpointAnchor.
	self assert: thirdHopEdge sourceEndpointAnchor class identicalTo: OPRSEdgeEndpointAnchor.
	self assert: bridgeEdge roassalShape controlPoints first y closeTo: 0.
	self assert: bridgeEdge roassalShape controlPoints last y closeTo: 200.
	self assert: thirdHopEdge roassalShape controlPoints first y closeTo: 100.

	nodeA diagramElement
		bounds: (OPNodeBounds withPosition: 0 @ 40 extent: 40 @ 40);
		updateRenderFromSelf.
	nodeB diagramElement
		bounds: (OPNodeBounds withPosition: 200 @ 40 extent: 40 @ 40);
		updateRenderFromSelf.
	self assert: bridgeEdge roassalShape controlPoints first y closeTo: 40.
	self assert: thirdHopEdge roassalShape controlPoints first y closeTo: 120.

	hostOne diagramElement
		waypoints: {
				(20 @ 40).
				(100 @ 80).
				(180 @ 40) };
		updateRenderFromSelf.
	self assert: bridgeEdge sourceEndpointAnchor anchorShape position y closeTo: 80.
	self assert: thirdHopEdge sourceEndpointAnchor anchorShape position y closeTo: 140
]

{ #category : 'tests' }
OPEdgeEndpointAnchorIntegrationTest >> testGeometryMementoAndUpdateFromRenderAndReattachCleanup [

	| nodeA nodeB nodeC nodeD hostEdge sourceChildEdge targetChildEdge memento sourceAnchorBefore targetAnchorBefore |
	nodeA := self addEntityNamed: 'A' at: 0 @ 0.
	nodeB := self addEntityNamed: 'B' at: 200 @ 0.
	nodeC := self addEntityNamed: 'C' at: 100 @ 120.
	nodeD := self addEntityNamed: 'D' at: 100 @ -120.
	hostEdge := (self addRelationFrom: nodeA model to: nodeB model) diagramElement.
	sourceChildEdge := (self addRelationFrom: hostEdge modelElement to: nodeC model) diagramElement.
	sourceChildEdge
		sourceAnchorBalance: 0.3;
		updateRenderFromSelf.
	targetChildEdge := (self addRelationFrom: nodeD model to: hostEdge modelElement) diagramElement.
	targetChildEdge
		targetAnchorBalance: 0.4;
		updateRenderFromSelf.

	hostEdge updateFromRender.
	self assert: hostEdge sourceAnchorBalance identicalTo: nil.
	self assert: hostEdge targetAnchorBalance identicalTo: nil.

	sourceChildEdge sourceEndpointAnchor balance: 0.7.
	sourceChildEdge updateFromRender.
	self assert: sourceChildEdge sourceAnchorBalance equals: 0.7.
	self assert: sourceChildEdge targetAnchorBalance identicalTo: nil.

	targetChildEdge targetEndpointAnchor balance: 0.8.
	targetChildEdge updateFromRender.
	self assert: targetChildEdge sourceAnchorBalance identicalTo: nil.
	self assert: targetChildEdge targetAnchorBalance equals: 0.8.

	memento := sourceChildEdge captureGeometryMemento.
	sourceChildEdge
		sourceAnchorBalance: 0.1;
		targetAnchorBalance: 0.9.
	sourceChildEdge restoreGeometryFromMemento: memento.
	self assert: sourceChildEdge sourceAnchorBalance equals: 0.7.
	self assert: sourceChildEdge targetAnchorBalance identicalTo: nil.

	sourceAnchorBefore := sourceChildEdge sourceEndpointAnchor.
	sourceChildEdge sourceRoassalShape.
	self deny: sourceChildEdge sourceEndpointAnchor identicalTo: sourceAnchorBefore.

	targetAnchorBefore := targetChildEdge targetEndpointAnchor.
	targetChildEdge targetRoassalShape.
	self deny: targetChildEdge targetEndpointAnchor identicalTo: targetAnchorBefore.
	self assert: self anchorShapesOnCanvas size equals: 2
]

{ #category : 'tests' }
OPEdgeEndpointAnchorIntegrationTest >> testNodeToEdgeAndEdgeToNodeRenderingAndBalanceClamping [

	| nodeAController nodeBController nodeCController nodeDController hostController nodeToEdgeController edgeToNodeController nodeToEdge edgeToNode |
	nodeAController := self addEntityNamed: 'A' at: 0 @ 0.
	nodeBController := self addEntityNamed: 'B' at: 200 @ 0.
	nodeCController := self addEntityNamed: 'C' at: 100 @ 120.
	nodeDController := self addEntityNamed: 'D' at: 100 @ -120.
	hostController := self addRelationFrom: nodeAController model to: nodeBController model.

	nodeToEdgeController := self addRelationFrom: nodeCController model to: hostController model.
	nodeToEdge := nodeToEdgeController diagramElement.
	self assert: nodeToEdge sourceEndpointAnchor identicalTo: nil.
	self assert: nodeToEdge targetEndpointAnchor class identicalTo: OPRSEdgeEndpointAnchor.
	self assert: nodeToEdge targetEndpointAnchor balance equals: 0.5.
	self assert: nodeToEdge targetEndpointAnchor anchorShape position x closeTo: 100.
	self assert: nodeToEdge targetEndpointAnchor anchorShape position y closeTo: 0.
	self assert: nodeToEdge isAttachedToEdge description: 'Node-to-edge connection must report isAttachedToEdge = true'.
	self deny: hostController diagramElement isAttachedToEdge description: 'Node-to-node edge must report isAttachedToEdge = false'.

	nodeToEdge targetAnchorBalance: 1.5.
	self assert: nodeToEdge targetAnchorBalance equals: 1.
	nodeToEdge targetAnchorBalance: -0.25.
	self assert: nodeToEdge targetAnchorBalance equals: 0.
	nodeToEdge targetAnchorBalance: 0.25.
	nodeToEdge updateRenderFromSelf.
	self assert: nodeToEdge targetEndpointAnchor balance equals: 0.25.
	self assert: nodeToEdge targetEndpointAnchor anchorShape position x closeTo: 62.5.
	self assert: nodeToEdge roassalShape controlPoints last x closeTo: 62.5.

	edgeToNodeController := self addRelationFrom: hostController model to: nodeDController model.
	edgeToNode := edgeToNodeController diagramElement.
	self assert: edgeToNode sourceEndpointAnchor class identicalTo: OPRSEdgeEndpointAnchor.
	self assert: edgeToNode targetEndpointAnchor identicalTo: nil.
	edgeToNode sourceAnchorBalance: 0.75.
	edgeToNode updateRenderFromSelf.
	self assert: edgeToNode sourceEndpointAnchor balance equals: 0.75.
	self assert: edgeToNode sourceEndpointAnchor anchorShape position x closeTo: 137.5.
	self assert: edgeToNode roassalShape controlPoints first x closeTo: 137.5.

	edgeToNode sourceAnchorBalance: nil.
	self assert: edgeToNode sourceAnchorBalance identicalTo: nil.
	edgeToNode updateRenderFromSelf.
	self assert: edgeToNode sourceEndpointAnchor balance equals: 0.5
]

{ #category : 'tests' }
OPEdgeEndpointAnchorIntegrationTest >> testRemoveRenderCleanupChildFirstAndHostFirstPreservesBalances [

	| nodeA nodeB nodeC nodeD hostEdge targetChildEdge sourceChildEdge hostLine childLine reopenCanvas |
	nodeA := self addEntityNamed: 'A' at: 0 @ 0.
	nodeB := self addEntityNamed: 'B' at: 200 @ 0.
	nodeC := self addEntityNamed: 'C' at: 100 @ 120.
	nodeD := self addEntityNamed: 'D' at: 100 @ -120.
	hostEdge := (self addRelationFrom: nodeA model to: nodeB model) diagramElement.
	targetChildEdge := (self addRelationFrom: nodeC model to: hostEdge modelElement) diagramElement.
	targetChildEdge
		targetAnchorBalance: 0.25;
		updateRenderFromSelf.
	sourceChildEdge := (self addRelationFrom: hostEdge modelElement to: nodeD model) diagramElement.
	sourceChildEdge
		sourceAnchorBalance: 0.75;
		updateRenderFromSelf.
	hostLine := hostEdge roassalShape.

	self assert: self anchorShapesOnCanvas size equals: 2.

	targetChildEdge removeRender.
	sourceChildEdge removeRender.
	self assert: targetChildEdge targetEndpointAnchor identicalTo: nil.
	self assert: targetChildEdge targetAnchorBalance equals: 0.25.
	self assert: sourceChildEdge sourceEndpointAnchor identicalTo: nil.
	self assert: sourceChildEdge sourceAnchorBalance equals: 0.75.
	self assertEmpty: self anchorShapesOnCanvas.
	self deny: (hostLine announcer hasSubscriber: targetChildEdge) description: 'Removed child edge must leave no host subscriptions'.

	targetChildEdge renderIn: canvas.
	self assert: targetChildEdge targetEndpointAnchor balance equals: 0.25.
	self assert: self anchorShapesOnCanvas size equals: 1.

	childLine := targetChildEdge roassalShape.
	diagramController diagramElement removeRender.
	self assert: targetChildEdge targetEndpointAnchor identicalTo: nil.
	self assert: targetChildEdge targetAnchorBalance equals: 0.25.
	self assertEmpty: self anchorShapesOnCanvas.
	self deny: childLine isInACanvas description: 'Diagram removeRender must remove child line from canvas'.

	reopenCanvas := RSCanvas new.
	nodeA diagramElement renderIn: reopenCanvas.
	nodeB diagramElement renderIn: reopenCanvas.
	nodeC diagramElement renderIn: reopenCanvas.
	hostEdge renderIn: reopenCanvas.
	targetChildEdge renderIn: reopenCanvas.
	self assert: targetChildEdge targetEndpointAnchor balance equals: 0.25.
	self assert: targetChildEdge targetEndpointAnchor anchorShape position x closeTo: 62.5
]
