"
Abstract base controller for directional relationship elements. 
Manages the visual connection (edge) between a source and a target, coordinating with the respective view models and the underlying path routing.
"
Class {
	#name : 'OPDirectionalRelationshipController',
	#superclass : 'OPElementController',
	#instVars : [
		'source',
		'target',
		'sourceAnchorBalance',
		'targetAnchorBalance'
	],
	#category : 'OpenPonk-Core-Controllers',
	#package : 'OpenPonk-Core',
	#tag : 'Controllers'
}

{ #category : 'construction' }
OPDirectionalRelationshipController >> createDiagramElement [

	| sourceElement targetElement |
	super createDiagramElement.
	self ensureSourceIn: diagramController.
	self ensureTargetIn: diagramController.
	sourceElement := self source ensureDiagramElement.
	targetElement := self target ensureDiagramElement.
	self diagramElement
		source: sourceElement;
		target: targetElement.
	sourceElement isEdge ifTrue: [ self diagramElement sourceAnchorBalance: sourceAnchorBalance ].
	targetElement isEdge ifTrue: [ self diagramElement targetAnchorBalance: targetAnchorBalance ].
	^ self diagramElement
]

{ #category : 'construction' }
OPDirectionalRelationshipController >> createModelIn: aParentModel [

	self viewModel: (self viewModelRegistry
			 registerNewViewModelOfClass: self class viewModelClass
			 createdBy: [ :newViewModel |
					 newViewModel
						 createModelFrom: self source viewModel
						 to: self target viewModel
						 in: aParentModel ]).
	^ self model
]

{ #category : 'creation' }
OPDirectionalRelationshipController >> creationCommandIn: aParentModel andShowInDiagram: aDiagramController [

	^ (OPCreateEdgeCommand
		   controller: self
		   source: self source
		   target: self target
		   parentModel: aParentModel
		   diagramController: aDiagramController)
		  sourceAnchorBalance: sourceAnchorBalance;
		  targetAnchorBalance: targetAnchorBalance;
		  yourself
]

{ #category : 'creation' }
OPDirectionalRelationshipController >> creationCommandIn: aParentModel andShowInDiagram: aDiagramController onPosition: aPoint [

	(aPoint isNotNil and: [ self target diagramElement isEdge ]) ifTrue: [
		self targetAnchorBalance: (OPRSEdgeEndpointAnchor balanceForPoint: aPoint on: self target roassalShape) ].
	^ self creationCommandIn: aParentModel andShowInDiagram: aDiagramController
]

{ #category : 'construction' }
OPDirectionalRelationshipController >> ensureShownDependenciesInDiagram: aDiagramController [

	self ensureSourceIn: aDiagramController.
	self ensureTargetIn: aDiagramController.
	^ super ensureShownDependenciesInDiagram: aDiagramController
]

{ #category : 'accessing' }
OPDirectionalRelationshipController >> ensureSourceIn: aDiagramController [

	^ source ifNil: [
			  self source:
				  (aDiagramController showWithoutDependentInDiagramModel:
					   self viewModel modelSource) ]
]

{ #category : 'accessing' }
OPDirectionalRelationshipController >> ensureTargetIn: aDiagramController [

	^ target ifNil: [
			  self target:
				  (aDiagramController showWithoutDependentInDiagramModel:
					   self viewModel modelTarget) ]
]

{ #category : 'testing' }
OPDirectionalRelationshipController >> isTargetUsedAsContainer [

	^ false
]

{ #category : 'rendering' }
OPDirectionalRelationshipController >> renderSimplified [

	self diagramElement:
		(self diagramElementClass renderSimplifiedForController: self)
]

{ #category : 'accessing' }
OPDirectionalRelationshipController >> source [

	^ source
]

{ #category : 'accessing' }
OPDirectionalRelationshipController >> source: aSourceController [

	^ source := aSourceController
]

{ #category : 'accessing' }
OPDirectionalRelationshipController >> sourceAnchorBalance [

	^ sourceAnchorBalance
]

{ #category : 'accessing' }
OPDirectionalRelationshipController >> sourceAnchorBalance: aNumberOrNil [

	sourceAnchorBalance := aNumberOrNil
]

{ #category : 'accessing' }
OPDirectionalRelationshipController >> target [

	^ target
]

{ #category : 'accessing' }
OPDirectionalRelationshipController >> target: aTargetController [

	^ target := aTargetController
]

{ #category : 'accessing' }
OPDirectionalRelationshipController >> targetAnchorBalance: aNumberOrNil [

	targetAnchorBalance := aNumberOrNil
]
