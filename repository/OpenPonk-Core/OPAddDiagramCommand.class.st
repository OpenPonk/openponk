"
Undoable command that adds a diagram to a project and optionally opens its editor tab, removing and closing it on undo.
"
Class {
	#name : 'OPAddDiagramCommand',
	#superclass : 'OPCommand',
	#instVars : [
		'diagram',
		'projectController',
		'openAfterAdd'
	],
	#category : 'OpenPonk-Core-UndoRedo',
	#package : 'OpenPonk-Core',
	#tag : 'UndoRedo'
}

{ #category : 'instance creation' }
OPAddDiagramCommand class >> diagram: aDiagram projectController: aProjectController [

	^ self diagram: aDiagram projectController: aProjectController openAfterAdd: true
]

{ #category : 'instance creation' }
OPAddDiagramCommand class >> diagram: aDiagram projectController: aProjectController openAfterAdd: aBoolean [

	^ self new
		  diagram: aDiagram projectController: aProjectController openAfterAdd: aBoolean;
		  yourself
]

{ #category : 'testing' }
OPAddDiagramCommand >> affectsModel [
	"Adding a diagram alters project views, not the domain model."

	^ false
]

{ #category : 'accessing' }
OPAddDiagramCommand >> diagram [

	^ diagram
]

{ #category : 'initialization' }
OPAddDiagramCommand >> diagram: aDiagram projectController: aProjectController openAfterAdd: aBoolean [

	diagram := aDiagram.
	projectController := aProjectController.
	openAfterAdd := aBoolean
]

{ #category : 'executing' }
OPAddDiagramCommand >> execute [

	projectController basicAddDiagram: diagram.
	openAfterAdd ifTrue: [ projectController openEditorOnDiagram: diagram ]
]

{ #category : 'executing' }
OPAddDiagramCommand >> redo [

	self execute
]

{ #category : 'executing' }
OPAddDiagramCommand >> undo [

	projectController closeEditorOfDiagram: diagram.
	projectController basicRemoveDiagram: diagram
]
