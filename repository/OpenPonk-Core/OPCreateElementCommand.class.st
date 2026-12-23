"
I am an abstract base command for creating diagram elements (nodes, edges). I release ephemeral controller references after execution to prevent memory leaks in undo history.
"
Class {
	#name : 'OPCreateElementCommand',
	#superclass : 'OPDiagramCommand',
	#instVars : [
		'controller',
		'diagramController',
		'diagramElement',
		'geometryMemento',
		'parentModel',
		'viewModel',
		'viewModelRegistry',
		'owningDiagramElement'
	],
	#category : 'OpenPonk-Core-UndoRedo',
	#package : 'OpenPonk-Core',
	#tag : 'UndoRedo'
}

{ #category : 'testing' }
OPCreateElementCommand >> affectsModel [
	"Answer whether creating this element modifies the domain model (false for diagram-only elements)."

	diagramElement ifNotNil: [ :element | ^ element isDiagramOnly not ].
	controller ifNotNil: [ :activeController | ^ activeController isDiagramOnly not ].
	^ super affectsModel
]

{ #category : 'testing' }
OPCreateElementCommand >> affectsRootModel: aRootModel [
	"Answer whether this element creation modifies aRootModel."

	self affectsModel ifFalse: [ ^ false ].
	diagram ifNotNil: [ :targetDiagram |
		targetDiagram modelElement ifNotNil: [ :diagramRootModel | ^ diagramRootModel == aRootModel ] ].
	^ true
]

{ #category : 'executing' }
OPCreateElementCommand >> basicFirstExecution [
	"Execute initial creation and release both ephemeral controller references to prevent history memory leaks."
	diagramController ifNotNil: [
		controller diagramController: diagramController.
		self prepareControllerBeforeCreation.
		controller createModelIn: parentModel andShowInDiagram: diagramController.
		diagramElement := controller diagramElement.
		model := controller model.
		viewModel := controller viewModel.
		owningDiagramElement := (diagramElement owningElement isNotNil and: [ diagramElement owningElement isNoShape not ])
			ifTrue: [ diagramElement owningElement ]
			ifFalse: [ diagram ].
		self completeFirstExecution.
		controller := nil.
		diagramController := nil ]
]

{ #category : 'executing' }
OPCreateElementCommand >> basicRedo [
	self redoDomainModel.
	self redoDiagramElement
]

{ #category : 'executing' }
OPCreateElementCommand >> completeFirstExecution [
	"Hook for subclasses to complete spatial setup after first creation."

	^ self subclassResponsibility
]

{ #category : 'accessing' }
OPCreateElementCommand >> controller [
	^ controller
]

{ #category : 'accessing' }
OPCreateElementCommand >> controller: aController [
	controller := aController
]

{ #category : 'accessing' }
OPCreateElementCommand >> diagramController [
	^ diagramController
]

{ #category : 'accessing' }
OPCreateElementCommand >> diagramController: aDiagramController [
	diagramController := aDiagramController.
	aDiagramController ifNotNil: [
		diagram := aDiagramController diagramElement.
		viewModelRegistry := aDiagramController viewModelRegistry.
		projectController := aDiagramController projectController ]
]

{ #category : 'accessing' }
OPCreateElementCommand >> diagramElement [
	^ diagramElement
]

{ #category : 'executing' }
OPCreateElementCommand >> execute [
	model ifNil: [ self basicFirstExecution ] ifNotNil: [ self basicRedo ]
]

{ #category : 'accessing' }
OPCreateElementCommand >> parentModel [
	^ parentModel
]

{ #category : 'accessing' }
OPCreateElementCommand >> parentModel: aParentModel [
	parentModel := aParentModel
]

{ #category : 'executing' }
OPCreateElementCommand >> prepareControllerBeforeCreation [
	"Hook for subclasses to configure controller before model creation."
]

{ #category : 'executing' }
OPCreateElementCommand >> redoDiagramElement [

	diagram ifNotNil: [
			diagramElement ifNotNil: [
					geometryMemento ifNotNil: [ :savedMemento | diagramElement restoreGeometryFromMemento: savedMemento ].
					diagramElement owningElement: ((owningDiagramElement isNotNil and: [ owningDiagramElement isNoShape not ])
							 ifTrue: [ owningDiagramElement ]
							 ifFalse: [ diagram ]).
					self openDiagramController ifNotNil: [ :openController |
							openController showDiagramElement: diagramElement.
							openController updateCanvas ] ] ]
]

{ #category : 'executing' }
OPCreateElementCommand >> redoDomainModel [
	viewModel ifNotNil: [
		self viewModelRegistry ifNotNil: [ :registry |
			registry registerViewModel: viewModel for: model.
			viewModel subscribeToModel ] ].
	parentModel ifNotNil: [
		viewModel registerModelIn: parentModel ]
]

{ #category : 'executing' }
OPCreateElementCommand >> undo [
	diagramElement ifNotNil: [
		self undoDiagramElement ].
	self undoDomainModel
]

{ #category : 'executing' }
OPCreateElementCommand >> undoDiagramElement [
	geometryMemento := diagramElement captureGeometryMemento.
	diagramElement isRendered ifTrue: [ diagramElement removeRender ].
	"Do not nullify owningElement to preserve container/edge hierarchy for redo"
]

{ #category : 'executing' }
OPCreateElementCommand >> undoDomainModel [
	viewModel ifNotNil: [
		self viewModelRegistry ifNotNil: [ :registry |
			registry removeViewModelFor: model ] ].
	viewModel basicRemoveModel.
	viewModel unsubscribeFromModel.
	viewModel announceRemoval
]

{ #category : 'accessing' }
OPCreateElementCommand >> viewModel [
	^ viewModel
]

{ #category : 'accessing' }
OPCreateElementCommand >> viewModelRegistry [

	^ viewModelRegistry
]
