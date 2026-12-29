"
I represent an undoable command that hides a visual element and its connected edges from a diagram while preserving the underlying domain model.
"
Class {
	#name : 'OPHideDiagramElementCommand',
	#superclass : 'OPDiagramElementVisibilityCommand',
	#category : 'OpenPonk-Core-UndoRedo',
	#package : 'OpenPonk-Core',
	#tag : 'UndoRedo'
}

{ #category : 'execution' }
OPHideDiagramElementCommand >> captureStateWith: aDiagramController [

	| targetController controllersWithShape controllersByElement sortedControllers registry |
	targetController := aDiagramController controllerForModel: model ifNone: [ ^ self ].
	targetController diagramElement ifNotExists: [ ^ self ].

	controllersWithShape := (self collectAffectedControllersFrom: targetController in: aDiagramController) select: [ :eachController |
		                        eachController diagramElement exists ].
	controllersByElement := IdentityDictionary new.
	controllersWithShape do: [ :eachController | controllersByElement at: eachController diagramElement put: eachController ].
	registry := aDiagramController viewModelRegistry.
	sortedControllers := OPDependencyTopologicalSorter
		                     sort: controllersWithShape
		                     byDependencies: [ :eachController | self controllerDependenciesOf: eachController in: controllersByElement ]
		                     tieBreaker: [ :eachController | (registry viewModelFor: eachController model) creationPriority ].
	descriptors addAll: (sortedControllers collect: [ :eachController | self createDescriptorFor: eachController diagramElement ])
]

{ #category : 'private' }
OPHideDiagramElementCommand >> collectAffectedControllersFrom: aTargetController in: aDiagramController [

	| affectedControllers seenControllers queue visitedDiagramElements |
	affectedControllers := OrderedCollection with: aTargetController.
	seenControllers := IdentitySet with: aTargetController.
	queue := OrderedCollection with: aTargetController.
	visitedDiagramElements := IdentitySet new.
	[ queue isNotEmpty ] whileTrue: [
			| currentController |
			currentController := queue removeFirst.
			currentController dependentControllers do: [ :eachDependentController |
					(seenControllers includes: eachDependentController) ifFalse: [
							seenControllers add: eachDependentController.
							affectedControllers add: eachDependentController.
							queue add: eachDependentController ] ].
			currentController diagramElement ifExists: [ :currentDiagramElement |
					self
						collectVisualDependentControllersOf: currentDiagramElement
						in: aDiagramController
						visited: visitedDiagramElements
						do: [ :eachDependentController |
								(seenControllers includes: eachDependentController) ifFalse: [
										seenControllers add: eachDependentController.
										affectedControllers add: eachDependentController.
										queue add: eachDependentController ] ] ] ].
	^ affectedControllers
]

{ #category : 'private' }
OPHideDiagramElementCommand >> collectVisualDependentControllersOf: aDiagramElement in: aDiagramController visited: aVisitedSet do: aBlock [

	| elementQueue |
	aVisitedSet add: aDiagramElement.
	elementQueue := OrderedCollection new.
	elementQueue
		addAll: aDiagramElement sourceEdges;
		addAll: aDiagramElement targetEdges;
		addAll: aDiagramElement ownedElements.
	[ elementQueue isNotEmpty ] whileTrue: [
			| eachVisualElement |
			eachVisualElement := elementQueue removeFirst.
			(aVisitedSet includes: eachVisualElement) ifFalse: [
					eachVisualElement shouldHaveController
						ifTrue: [ aDiagramController controllerForModel: eachVisualElement ownModelElement ifFound: aBlock ]
						ifFalse: [
								aVisitedSet add: eachVisualElement.
								elementQueue
									addAll: eachVisualElement sourceEdges;
									addAll: eachVisualElement targetEdges;
									addAll: eachVisualElement ownedElements ] ] ]
]

{ #category : 'private' }
OPHideDiagramElementCommand >> controllerDependenciesOf: aController in: aControllersByElement [

	^ aController diagramElement directDependencyElements
		  collect: [ :eachDependency | aControllersByElement at: eachDependency nearestControllerBearingElement ifAbsent: [ nil ] ]
		  thenSelect: #isNotNil
]

{ #category : 'executing' }
OPHideDiagramElementCommand >> execute [

	self openDiagramController
		ifNotNil: [ :openDiagramController |
				self sortedDescriptors reverseDo: [ :eachDescriptor |
						openDiagramController
							controllerForModel: eachDescriptor diagramElement ownModelElement
							ifFound: [ :controller | controller removeControllerAndDiagramElement ] ].
				openDiagramController updateCanvas ]
		ifNil: [ self sortedDescriptors reverseDo: [ :eachDescriptor | eachDescriptor diagramElement remove ] ]
]

{ #category : 'initialization' }
OPHideDiagramElementCommand >> setModel: aModel diagramController: aDiagramController [
	super setModel: aModel diagramController: aDiagramController.
	self captureStateWith: aDiagramController
]

{ #category : 'executing' }
OPHideDiagramElementCommand >> undo [
	self restoreDiagramElements.
	self reRenderInDiagram
]
