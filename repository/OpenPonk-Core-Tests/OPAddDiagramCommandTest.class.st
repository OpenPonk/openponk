"
Verifies transactional undo and redo support for adding and copying project diagrams.
"
Class {
	#name : 'OPAddDiagramCommandTest',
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
OPAddDiagramCommandTest >> setUp [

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
OPAddDiagramCommandTest >> testAddDiagramUndoRedoAndWorkbenchNotifications [

	| diagram workbenchStub addedDiagrams removedDiagrams command |
	diagram := (OPOpenPonkDiagram forModelElement: model)
		           name: 'Added Diagram';
		           yourself.
	workbenchStub := Mock new.
	workbenchStub stub openEditorOnDiagram: Any.
	workbenchStub stub closeEditorOfDiagram: Any.
	projectController workbench: workbenchStub.

	addedDiagrams := OrderedCollection new.
	removedDiagrams := OrderedCollection new.
	project announcer when: OPDiagramAdded do: [ :announcement | addedDiagrams add: announcement diagram ] for: self.
	project announcer when: OPDiagramRemoved do: [ :announcement | removedDiagrams add: announcement diagram ] for: self.
	[
		command := OPAddDiagramCommand diagram: diagram projectController: projectController.
		self assert: command diagram identicalTo: diagram.
		self deny: command affectsModel description: 'Adding a diagram must not affect domain model'.

		undoManager execute: command.
		self assertCollection: project diagrams hasSameElements: { diagram }.
		self assertCollection: addedDiagrams hasSameElements: { diagram }.
		workbenchStub should receive openEditorOnDiagram: diagram.

		undoManager undo.
		self assertEmpty: project diagrams.
		self assertCollection: removedDiagrams hasSameElements: { diagram }.
		workbenchStub should receive closeEditorOfDiagram: diagram.

		undoManager redo.
		self assertCollection: project diagrams hasSameElements: { diagram }.
		self assert: addedDiagrams size equals: 2 ] ensure: [ project announcer unsubscribe: self ]
]

{ #category : 'tests' }
OPAddDiagramCommandTest >> testAddDiagramWithOpenAfterAddFalseDoesNotOpenEditor [

	| diagram workbenchStub command |
	diagram := (OPOpenPonkDiagram forModelElement: model)
		           name: 'Silent Diagram';
		           yourself.
	workbenchStub := Mock new.
	workbenchStub stub openEditorOnDiagram: Any.
	workbenchStub stub closeEditorOfDiagram: Any.
	projectController workbench: workbenchStub.

	command := OPAddDiagramCommand diagram: diagram projectController: projectController openAfterAdd: false.
	undoManager execute: command.
	self assertCollection: project diagrams hasSameElements: { diagram }.
	workbenchStub should not receive openEditorOnDiagram: diagram.

	undoManager undo.
	self assertEmpty: project diagrams.
	workbenchStub should receive closeEditorOfDiagram: diagram
]

{ #category : 'tests' }
OPAddDiagramCommandTest >> testProjectControllerAddAndCopyDiagramAreUndoable [

	| originalDiagram copiedDiagram |
	originalDiagram := (OPOpenPonkDiagram forModelElement: model)
		                   name: 'Original';
		                   yourself.
	projectController addDiagram: originalDiagram.
	self assertCollection: project diagrams hasSameElements: { originalDiagram }.

	copiedDiagram := projectController copyDiagram: originalDiagram named: 'Copied'.
	self assert: copiedDiagram name equals: 'Copied'.
	self assert: project diagrams size equals: 2.
	self assert: undoManager undoStack last description equals: 'Copy Diagram'.

	undoManager undo.
	self assertCollection: project diagrams hasSameElements: { originalDiagram }.

	undoManager undo.
	self assertEmpty: project diagrams.

	undoManager redo.
	undoManager redo.
	self assert: project diagrams size equals: 2
]
