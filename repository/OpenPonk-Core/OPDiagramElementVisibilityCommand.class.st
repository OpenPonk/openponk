"
I am an abstract command managing the visual visibility (show/hide) of domain models in a diagram without modifying domain semantics.
"
Class {
	#name : 'OPDiagramElementVisibilityCommand',
	#superclass : 'OPDiagramCommand',
	#instVars : [
		'descriptors'
	],
	#category : 'OpenPonk-Core-UndoRedo',
	#package : 'OpenPonk-Core',
	#tag : 'UndoRedo'
}

{ #category : 'instance creation' }
OPDiagramElementVisibilityCommand class >> model: aModel diagramController: aDiagramController [
	^ self new
		setModel: aModel diagramController: aDiagramController;
		yourself
]

{ #category : 'testing' }
OPDiagramElementVisibilityCommand >> affectsDiagramVisibilityFor: aDiagram [
	"Answer whether this visibility command targets aDiagram."

	^ diagram == aDiagram
]

{ #category : 'testing' }
OPDiagramElementVisibilityCommand >> affectsModel [
	"Showing or hiding diagram elements only alters canvas visibility, not the domain model."
	^ false
]

{ #category : 'factory' }
OPDiagramElementVisibilityCommand >> createDescriptorFor: aDiagramElement [

	^ OPDiagramElementRemovalDescriptor new
		captureFrom: aDiagramElement;
		yourself
]

{ #category : 'accessing' }
OPDiagramElementVisibilityCommand >> diagramController [
	"Answer the currently active diagram controller dynamically to prevent memory leaks in history."
	^ self openDiagramController
]

{ #category : 'execution' }
OPDiagramElementVisibilityCommand >> reRenderInDiagram [

	self openDiagramController ifNotNil: [ :openDiagramController |
			self sortedDescriptors do: [ :eachDescriptor | openDiagramController showDiagramElement: eachDescriptor diagramElement ].
			openDiagramController updateCanvas ]
]

{ #category : 'executing' }
OPDiagramElementVisibilityCommand >> redo [
	self execute
]

{ #category : 'executing' }
OPDiagramElementVisibilityCommand >> restoreDiagramElement: aDescriptor [
	aDescriptor restoreDiagramElement
]

{ #category : 'executing' }
OPDiagramElementVisibilityCommand >> restoreDiagramElements [

	self sortedDescriptors do: [ :eachDescriptor | self restoreDiagramElement: eachDescriptor ]
]

{ #category : 'initialization' }
OPDiagramElementVisibilityCommand >> setModel: aModel diagramController: aDiagramController [
	model := aModel.
	diagram := aDiagramController diagramElement.
	projectController := aDiagramController projectController.
	descriptors := OrderedCollection new
]

{ #category : 'private' }
OPDiagramElementVisibilityCommand >> sortedDescriptors [

	| descriptorsByElement registry |
	descriptors size <= 1 ifTrue: [ ^ descriptors asArray ].
	descriptorsByElement := IdentityDictionary new.
	descriptors do: [ :eachDescriptor | descriptorsByElement at: eachDescriptor diagramElement put: eachDescriptor ].
	registry := projectController viewModelRegistry.
	^ OPDependencyTopologicalSorter
		  sort: descriptors
		  byDependencies: [ :eachDescriptor |
				  eachDescriptor dependencyElements
					  collect: [ :eachDependencyElement | descriptorsByElement at: eachDependencyElement ifAbsent: [ nil ] ]
					  thenSelect: #isNotNil ]
		  tieBreaker: [ :eachDescriptor | (registry viewModelFor: eachDescriptor diagramElement ownModelElement) creationPriority ]
]
