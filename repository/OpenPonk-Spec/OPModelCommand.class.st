"
An abstract root command for model-level operations executed within an OpenPonk editor under the Commander 1 architecture. Provides unified extraction of the active OPEditor from Commander tool contexts.

Commands are hidden by default: every concrete subclass must override the class-side canBeExecutedInEditor: to declare the editors (plugin or profile) it applies to, so that it never leaks into Model menus of unrelated notations.
"
Class {
	#name : 'OPModelCommand',
	#superclass : 'CmdCommand',
	#instVars : [
		'editor'
	],
	#category : 'OpenPonk-Spec-Commands-Workbench',
	#package : 'OpenPonk-Spec',
	#tag : 'Commands-Workbench'
}

{ #category : 'testing' }
OPModelCommand class >> canBeExecutedInContext: aToolContext [
	"Answers true if the command can be executed in the active tool context."
	| activeEditor |
	self isAbstract ifTrue: [ ^ false ].
	activeEditor := self editorFromContext: aToolContext.
	activeEditor ifNil: [ ^ false ].
	^ self canBeExecutedInEditor: activeEditor
]

{ #category : 'testing' }
OPModelCommand class >> canBeExecutedInEditor: anEditor [
	"Subclasses must override this hook to declare the editors (plugin or profile) they apply to. Answers false so that a command without an explicit scope is never offered in the Model menu of unrelated notations."

	^ false
]

{ #category : 'accessing' }
OPModelCommand class >> editorFromContext: aToolContextOrEditor [
	"Answers the active OPEditor extracted from a tool context or returns the editor directly."
	(aToolContextOrEditor isKindOf: CmdToolContext)
		ifTrue: [ ^ aToolContextOrEditor tool ].
	^ aToolContextOrEditor
]

{ #category : 'testing' }
OPModelCommand class >> isAbstract [
	"Answers true if this class is the abstract root of model commands."
	^ self = OPModelCommand
]

{ #category : 'accessing' }
OPModelCommand >> diagramController [
	"Answers the diagram controller of the active editor."
	^ self editor diagramController
]

{ #category : 'accessing' }
OPModelCommand >> editor [
	"Answers the focused editor instance."
	^ editor
]

{ #category : 'accessing' }
OPModelCommand >> model [
	"Answers the domain model of the active diagram controller."
	^ self diagramController model
]

{ #category : 'execution' }
OPModelCommand >> prepareFullExecutionInContext: aToolContext [
	"Initializes the command with the concrete editor unwrapped from the tool context."
	super prepareFullExecutionInContext: aToolContext.
	editor := self class editorFromContext: aToolContext
]

{ #category : 'accessing' }
OPModelCommand >> projectController [
	"Answers the project controller managing the active project."
	^ self workbench projectController
]

{ #category : 'accessing' }
OPModelCommand >> workbench [
	"Answers the parent workbench instance from the active editor."
	^ self editor workbench
]
