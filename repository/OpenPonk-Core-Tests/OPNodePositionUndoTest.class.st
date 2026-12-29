"
I verify that element bounds are faithfully restored on undo without being overridden by canvas click position.
"
Class {
	#name : 'OPNodePositionUndoTest',
	#superclass : 'TestCase',
	#category : 'OpenPonk-Core-Tests-UndoRedo',
	#package : 'OpenPonk-Core-Tests',
	#tag : 'UndoRedo'
}

{ #category : 'tests' }
OPNodePositionUndoTest >> testClosedTabUndoOfCreateNodeEdgeAndNoteDetachesDiagramElementsAndReloadsCleanly [

	| project containerModel testCanvas diagram undoManager projectController diagramController firstNodeCommand secondNodeCommand edgeCommand noteCommand zipFile warnings reopenedCanvas reopenedController |
	OPPluginRegistry setDefault: (OPPluginRegistry new
			 add: OPTestPlugin new;
			 yourself).
	[
		project := OPProject named: 'Closed Tab Undo'.
		containerModel := OPTestContainerModel new
			                  name: 'Container';
			                  yourself.
		containerModel instVarNamed: #uuid put: UUID new.
		project addModel: containerModel.

		testCanvas := RSCanvas new.
		diagram := OPOpenPonkDiagram forModelElement: containerModel.
		diagram canvas: testCanvas.
		project addDiagram: diagram.

		projectController := OPProjectController forProject: project.
		undoManager := projectController undoManager.

		diagramController := OPTestDiagramController new.
		projectController addDiagramController: diagramController.
		diagramController
			model: containerModel;
			diagramElement: diagram;
			canvasPresenter: (OPHeadlessCanvasPresenter new
					 canvas: testCanvas;
					 yourself).

		firstNodeCommand := OPCreateNodeCommand
			                    controllerClass: OPTestEntityController
			                    parentModel: containerModel
			                    diagramController: diagramController
			                    position: 50 @ 50.
		secondNodeCommand := OPCreateNodeCommand
			                     controllerClass: OPTestEntityController
			                     parentModel: containerModel
			                     diagramController: diagramController
			                     position: 200 @ 50.
		undoManager execute: firstNodeCommand.
		undoManager execute: secondNodeCommand.
		firstNodeCommand model instVarNamed: #uuid put: UUID new.
		secondNodeCommand model instVarNamed: #uuid put: UUID new.

		edgeCommand := OPCreateEdgeCommand
			               controllerClass: OPTestRelationController
			               source: (diagramController controllerForModel: firstNodeCommand model)
			               target: (diagramController controllerForModel: secondNodeCommand model)
			               parentModel: containerModel
			               diagramController: diagramController.
		undoManager execute: edgeCommand.
		edgeCommand model instVarNamed: #uuid put: UUID new.

		noteCommand := OPCreateNodeCommand
			               controllerClass: OPNoteController
			               parentModel: containerModel
			               diagramController: diagramController
			               position: 100 @ 150.
		undoManager execute: noteCommand.
		self assert: diagram ownedElements size equals: 4.

		projectController removeDiagramController: diagramController.
		diagramController removeAllControllers.
		diagramController removeController.

		undoManager undo.
		self assert: diagram ownedElements size equals: 3.
		undoManager undo.
		self assert: diagram ownedElements size equals: 2.
		undoManager undo.
		self assert: diagram ownedElements size equals: 1.

		zipFile := FileSystem memory root / 'closed-tab-undo.opp'.
		projectController saveProjectTo: zipFile.
		warnings := OrderedCollection new.
		[ OPProjectController fromFile: zipFile ]
			on: OPDiagramInvalid
			do: [ :warning |
					warnings add: warning messageText.
					warning resume ].
		self assertEmpty: warnings.

		undoManager redo.
		undoManager redo.
		undoManager redo.
		self assert: diagram ownedElements size equals: 4.
		self assert: edgeCommand diagramElement source identicalTo: firstNodeCommand diagramElement.
		self assert: edgeCommand diagramElement target identicalTo: secondNodeCommand diagramElement.

		reopenedCanvas := RSCanvas new.
		diagram canvas: reopenedCanvas.
		reopenedController := OPTestDiagramController new.
		projectController addDiagramController: reopenedController.
		reopenedController
			model: containerModel;
			diagramElement: diagram;
			canvasPresenter: (OPHeadlessCanvasPresenter new
					 canvas: reopenedCanvas;
					 yourself).
		reopenedController showDiagramElement: diagram.
		self assert: reopenedController controllers size equals: 4 ] ensure: [ OPPluginRegistry resetDefault ]
]

{ #category : 'tests' }
OPNodePositionUndoTest >> testUndoRestoresOriginalBoundsEvenIfCanvasClicked [
	| project containerModel testCanvas diagramElement undoManager projectController diagramController initialBounds removeCommand createCommand |
	project := OPProject new.
	containerModel := OPTestContainerModel new.
	containerModel instVarNamed: #uuid put: UUID new.
	project addModel: containerModel.

	testCanvas := RSCanvas new.
	diagramElement := OPOpenPonkDiagram forModelElement: containerModel.
	diagramElement canvas: testCanvas.

	undoManager := OPUndoManager new.
	projectController := OPProjectController forProject: project.
	projectController instVarNamed: #undoManager put: undoManager.

	diagramController := OPTestDiagramController new.
	projectController addDiagramController: diagramController.
	diagramController model: containerModel.
	diagramController diagramElement: diagramElement.
	diagramController canvasPresenter: (OPHeadlessCanvasPresenter new canvas: testCanvas; yourself).

	createCommand := OPCreateNodeCommand
		controllerClass: OPTestEntityController
		parentModel: containerModel
		diagramController: diagramController
		position: 100 @ 100.
	undoManager inTransaction: [ undoManager execute: createCommand ].

	initialBounds := (diagramController controllerForModel: createCommand model) diagramElement bounds copy.
	self assert: initialBounds position equals: 100 @ 100.

	removeCommand := OPRemoveModelElementCommand
		model: createCommand model
		projectController: projectController.
	undoManager execute: removeCommand.

	diagramController canvasPresenter selectedShapes: #() onPosition: 300 @ 300.

	undoManager undo.

	self
		assert: (diagramController controllerForModel: createCommand model) diagramElement bounds position
		equals: 100 @ 100
]
