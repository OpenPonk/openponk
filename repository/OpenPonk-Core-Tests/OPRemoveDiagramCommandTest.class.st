"
Verifies transactional undo and redo support for removing project diagrams and restoring open-tab state.
"
Class {
	#name : 'OPRemoveDiagramCommandTest',
	#superclass : 'TestCase',
	#instVars : [
		'project',
		'model',
		'projectController',
		'undoManager'
	],
	#category : 'OpenPonk-Core-Tests-UndoRedo',
	#package : 'OpenPonk-Core-Tests',
	#tag : 'UndoRedo'
}

{ #category : 'running' }
OPRemoveDiagramCommandTest >> setUp [

	super setUp.
	project := OPProject named: 'Test Project'.
	model := OPTestContainerModel new
		         name: 'Root';
		         yourself.
	project addModel: model.
	projectController := OPProjectController forProject: project.
	undoManager := projectController undoManager
]

{ #category : 'tests' }
OPRemoveDiagramCommandTest >> testRemoveClosedDiagramUndoDoesNotOpenEditor [

	| diagram workbenchStub removedDiagrams addedDiagrams command |
	diagram := (OPOpenPonkDiagram forModelElement: model)
		           name: 'Closed Diagram';
		           yourself.
	project addDiagram: diagram.
	workbenchStub := Mock new.
	workbenchStub stub openEditorOnDiagram: Any.
	workbenchStub stub closeEditorOfDiagram: Any.
	projectController workbench: workbenchStub.

	addedDiagrams := OrderedCollection new.
	removedDiagrams := OrderedCollection new.
	project announcer when: OPDiagramAdded do: [ :announcement | addedDiagrams add: announcement diagram ] for: self.
	project announcer when: OPDiagramRemoved do: [ :announcement | removedDiagrams add: announcement diagram ] for: self.
	[
		command := OPRemoveDiagramCommand diagram: diagram projectController: projectController.
		self assert: command diagram identicalTo: diagram.
		self deny: command affectsModel description: 'Removing a diagram must not affect domain model'.

		undoManager execute: command.
		self assertEmpty: project diagrams.
		self assertCollection: removedDiagrams hasSameElements: { diagram }.
		workbenchStub should receive closeEditorOfDiagram: diagram.

		project removeDiagram: diagram.
		self assertEmpty: project diagrams.

		undoManager undo.
		self assertCollection: project diagrams hasSameElements: { diagram }.
		self assertCollection: addedDiagrams hasSameElements: { diagram }.
		workbenchStub should not receive openEditorOnDiagram: diagram.

		undoManager redo.
		self assertEmpty: project diagrams.
		self assert: removedDiagrams size equals: 2 ] ensure: [ project announcer unsubscribe: self ]
]

{ #category : 'tests' }
OPRemoveDiagramCommandTest >> testRemoveOpenDiagramUndoReopensEditor [

	| diagram openController workbenchStub |
	diagram := (OPOpenPonkDiagram forModelElement: model)
		           name: 'Open Diagram';
		           yourself.
	project addDiagram: diagram.
	openController := OPTestDiagramController new.
	projectController addDiagramController: openController.
	openController
		model: model;
		diagramElement: diagram.

	workbenchStub := Mock new.
	workbenchStub stub openEditorOnDiagram: Any.
	workbenchStub stub closeEditorOfDiagram: Any.
	projectController workbench: workbenchStub.

	projectController removeDiagram: diagram.
	self assertEmpty: project diagrams.
	self assert: openController projectController identicalTo: nil.
	workbenchStub should receive closeEditorOfDiagram: diagram.

	projectController undo.
	self assertCollection: project diagrams hasSameElements: { diagram }.
	workbenchStub should receive openEditorOnDiagram: diagram.

	projectController redo.
	self assertEmpty: project diagrams
]
