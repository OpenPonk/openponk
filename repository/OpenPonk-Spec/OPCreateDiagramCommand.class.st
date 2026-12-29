"
A project tree command that prompts for a name and creates a new empty diagram for the selected root domain model.
"
Class {
	#name : 'OPCreateDiagramCommand',
	#superclass : 'OPProjectTreeCommand',
	#category : 'OpenPonk-Spec-Commands-ProjectTree',
	#package : 'OpenPonk-Spec',
	#tag : 'Commands-ProjectTree'
}

{ #category : 'testing' }
OPCreateDiagramCommand >> canBeExecuted [

	^ self selectedViewModel isNotNil and: [ self selectedViewModel isForRootModel ]
]

{ #category : 'executing' }
OPCreateDiagramCommand >> execute [

	| viewModel model diagramName diagram |
	viewModel := self selectedViewModel.
	model := viewModel model.
	diagramName := nil.
	[ diagramName := UIManager default request: 'Diagram name: ' initialAnswer: model name title: 'Create new' ] doWhileTrue: [
		diagramName isNotNil and: [ diagramName trimBoth isEmpty ] ].
	diagramName ifNil: [ ^ self ].
	diagram := OPOpenPonkDiagram forModelElement: model.
	diagram name: diagramName trimBoth.
	self projectController addDiagram: diagram
]

{ #category : 'accessing' }
OPCreateDiagramCommand >> iconName [

	^ #glamorousAdd
]

{ #category : 'initialization' }
OPCreateDiagramCommand >> initialize [

	super initialize.
	self name: 'Create empty diagram'
]
