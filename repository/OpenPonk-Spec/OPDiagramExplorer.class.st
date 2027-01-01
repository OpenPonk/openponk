"
Provides an interface to navigate, discover, and toggle the visibility of diagram elements. 
Coordinates with the OPViewModelRegistry and OPDiagramController to hide or show dependencies and connected elements.
"
Class {
	#name : 'OPDiagramExplorer',
	#superclass : 'Object',
	#instVars : [
		'diagramController',
		'viewModelRegistry'
	],
	#category : 'OpenPonk-Spec-Dialogs',
	#package : 'OpenPonk-Spec',
	#tag : 'Dialogs'
}

{ #category : 'instance creation' }
OPDiagramExplorer class >> on: aDiagramController [
	^ self new
		setDiagramController: aDiagramController;
		yourself
]

{ #category : 'private' }
OPDiagramExplorer >> collectTransitiveDependenciesOf: aCollectionOfModelObjects [

	| allModels queue |
	allModels := Set new.
	queue := OrderedCollection withAll: aCollectionOfModelObjects.
	[ queue isNotEmpty ] whileTrue: [
			| currentModel |
			currentModel := queue removeFirst.
			(allModels includes: currentModel) ifFalse: [
					allModels add: currentModel.
					currentModel = diagramController model ifFalse: [
							queue addAll: ((self viewModelRegistry viewModelFor: currentModel) dependingOnElements select: [ :eachDependency |
									 eachDependency isNotNil and: [ (allModels includes: eachDependency) not ] ]) ] ] ].
	^ allModels
]

{ #category : 'accessing' }
OPDiagramExplorer >> dependentFor: aModelObject [

	^ self viewModelRegistry dependentFor: aModelObject
]

{ #category : 'accessing' }
OPDiagramExplorer >> diagramController [
	^ diagramController
]

{ #category : 'actions' }
OPDiagramExplorer >> hideAllElements [

	self hideElements: (diagramController controllers reject: #isDiagramOnly thenCollect: #model)
]

{ #category : 'actions' }
OPDiagramExplorer >> hideDependentFor: aDataElement [
	self hideElements: (self dependentFor: aDataElement)
]

{ #category : 'actions' }
OPDiagramExplorer >> hideElement: element [
	element = diagramController model
		ifTrue: [ ^ self hideAllElements ].
	self hideElements: { element }
]

{ #category : 'actions' }
OPDiagramExplorer >> hideElements: aCollectionOfModelObjects [

	| toHide transactionLabel |
	aCollectionOfModelObjects ifEmpty: [ ^ self ].
	toHide := aCollectionOfModelObjects select: [ :eachModelObject |
		          diagramController
			          controllerForModel: eachModelObject
			          ifFound: [ :controller | controller isHideable ]
			          ifNone: [ false ] ].
	toHide ifEmpty: [ ^ self ].

	transactionLabel := toHide size > 1
		                    ifTrue: [ 'Hide Elements' ]
		                    ifFalse: [ 'Hide Element' ].
	self undoManager inTransactionLabeled: transactionLabel do: [
			toHide do: [ :eachModelObject |
					(diagramController hasControllerForModel: eachModelObject) ifTrue: [
						self undoManager execute: (OPHideDiagramElementCommand model: eachModelObject diagramController: diagramController) ] ] ].

	diagramController canvas signalUpdate
]

{ #category : 'initialization' }
OPDiagramExplorer >> setDiagramController: aDiagramController [

	diagramController := aDiagramController
]

{ #category : 'actions' }
OPDiagramExplorer >> showAllElements [
	self showElements: (diagramController allModelElementsWithPossibleController copyWithout: diagramController model)
]

{ #category : 'actions' }
OPDiagramExplorer >> showDependentFor: aModelObject [

	self showElements: (self dependentFor: aModelObject)
]

{ #category : 'actions' }
OPDiagramExplorer >> showElement: aModelObject [
	aModelObject = diagramController model
		ifTrue: [ ^ self showAllElements ].
	self showElements: { aModelObject }
]

{ #category : 'operations' }
OPDiagramExplorer >> showElements: aCollectionOfModelObjects [

	| validModels requestedModels toShow sortedElements transactionLabel |
	aCollectionOfModelObjects ifEmpty: [ ^ self ].

	validModels := diagramController allModelElementsWithPossibleController asSet.
	requestedModels := aCollectionOfModelObjects select: [ :eachModelObject | validModels includes: eachModelObject ].
	requestedModels ifEmpty: [ ^ self ].

	toShow := (self collectTransitiveDependenciesOf: requestedModels) reject: [ :eachModelObject |
		          eachModelObject = diagramController model or: [ diagramController hasControllerForModel: eachModelObject ] ].
	toShow ifEmpty: [
			requestedModels do: [ :eachModelObject |
				diagramController controllerForModel: eachModelObject ifFound: [ :elementController | elementController modelChanged ] ].
			^ self ].

	sortedElements := OPDependencyTopologicalSorter
		                  sort: toShow
		                  byDependencies: [ :eachModel | (self viewModelRegistry viewModelFor: eachModel) dependingOnElements ]
		                  tieBreaker: [ :eachModel | (self viewModelRegistry viewModelFor: eachModel) creationPriority ].

	transactionLabel := sortedElements size > 1
		                    ifTrue: [ 'Show Elements' ]
		                    ifFalse: [ 'Show Element' ].
	self undoManager inTransactionLabeled: transactionLabel do: [
			sortedElements do: [ :eachModelObject |
				self undoManager execute: (OPShowDiagramElementCommand model: eachModelObject diagramController: diagramController) ] ]
]

{ #category : 'accessing' }
OPDiagramExplorer >> undoManager [
	^ diagramController undoManager
]

{ #category : 'accessing' }
OPDiagramExplorer >> viewModelRegistry [

	^ viewModelRegistry ifNil: [
		  viewModelRegistry := diagramController viewModel registry ]
]
