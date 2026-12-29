"
Undoable command that closes and removes a diagram from a project, restoring the diagram and reopening its editor tab on undo only if it was open before removal.
"
Class {
	#name : 'OPRemoveDiagramCommand',
	#superclass : 'OPCommand',
	#instVars : [
		'diagram',
		'projectController',
		'wasOpen'
	],
	#category : 'OpenPonk-Core-UndoRedo',
	#package : 'OpenPonk-Core',
	#tag : 'UndoRedo'
}

{ #category : 'instance creation' }
OPRemoveDiagramCommand class >> diagram: aDiagram projectController: aProjectController [

	^ self new
		  diagram: aDiagram projectController: aProjectController;
		  yourself
]

{ #category : 'testing' }
OPRemoveDiagramCommand >> affectsModel [
	"Removing a diagram alters project views, not the domain model."

	^ false
]

{ #category : 'accessing' }
OPRemoveDiagramCommand >> diagram [

	^ diagram
]

{ #category : 'initialization' }
OPRemoveDiagramCommand >> diagram: aDiagram projectController: aProjectController [

	diagram := aDiagram.
	projectController := aProjectController.
	wasOpen := false
]

{ #category : 'executing' }
OPRemoveDiagramCommand >> execute [

	wasOpen := projectController hasDiagram: diagram.
	projectController closeEditorOfDiagram: diagram.
	projectController basicRemoveDiagram: diagram
]

{ #category : 'executing' }
OPRemoveDiagramCommand >> redo [

	self execute
]

{ #category : 'executing' }
OPRemoveDiagramCommand >> undo [

	projectController basicAddDiagram: diagram.
	wasOpen ifTrue: [ projectController openEditorOnDiagram: diagram ]
]
