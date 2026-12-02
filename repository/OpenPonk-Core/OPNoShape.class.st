"
Implements the Null Object pattern for Roassal shapes or diagram elements. 
Provides a safe, no-operation interface for scenarios where an element temporarily or permanently lacks a visual representation.
"
Class {
	#name : 'OPNoShape',
	#superclass : 'UndefinedObject',
	#classInstVars : [
		'instance'
	],
	#category : 'OpenPonk-Core-DiagramElements',
	#package : 'OpenPonk-Core',
	#tag : 'DiagramElements'
}

{ #category : 'accessing' }
OPNoShape class >> instance [

	^ instance ifNil: [ instance := self basicNew ]
]

{ #category : 'instance creation' }
OPNoShape class >> new [

	^ self instance
]

{ #category : 'class initialization' }
OPNoShape class >> reset [

	<script>
	instance := nil
]

{ #category : 'testing' }
OPNoShape >> dependsOnDiagramElement: aDiagramElement [

	^ false
]

{ #category : 'testing' }
OPNoShape >> dependsOnDiagramElement: aDiagramElement visited: aVisitedSet [

	^ false
]

{ #category : 'testing' }
OPNoShape >> doesNotExist [

	^ true
]

{ #category : 'conditions' }
OPNoShape >> exists [

	^ false
]

{ #category : 'conditions' }
OPNoShape >> ifExists: aFullBlockClosure [

	^ nil
]

{ #category : 'existence' }
OPNoShape >> ifExists: aFullBlockClosure else: aFullBlockClosure2 [

	^ aFullBlockClosure2 value
]

{ #category : 'conditions' }
OPNoShape >> ifNotExists: aFullBlockClosure [

	^ aFullBlockClosure value
]

{ #category : 'testing' }
OPNoShape >> isEdge [
	^ false
]

{ #category : 'testing' }
OPNoShape >> isNoShape [
	^ true
]

{ #category : 'testing' }
OPNoShape >> isNode [
	^ false
]

{ #category : 'testing' }
OPNoShape >> isRendered [

	^ false
]

{ #category : 'initialization' }
OPNoShape >> modelChanged [

	"do nothing"
]

{ #category : 'accessing' }
OPNoShape >> modelElement [

	^ nil
]

{ #category : 'accessing' }
OPNoShape >> orOwningElementWithPossibleController [

	^ self
]

{ #category : 'initialization' }
OPNoShape >> ownedElement: aDiagramElement renderedIn: aRSCanvas [
	"do nothing"

	
]

{ #category : 'initialization' }
OPNoShape >> ownedElement: aDiagramElement willRenderIn: aRSCanvas [
	"do nothing"

	
]

{ #category : 'rendering' }
OPNoShape >> ownedElementRemovedRender: aDiagramElement [
	"hook - do nothing by default"

	
]

{ #category : 'accessing' }
OPNoShape >> ownedElements [

	^ OrderedCollection empty
]

{ #category : 'accessing' }
OPNoShape >> owningElementWithPossibleController [

	^ self
]

{ #category : 'introspection' }
OPNoShape >> readSlotNamed: aName [

	<reflection: 'Object Inspection - State inspection'>
	^ nil
]

{ #category : 'initialization' }
OPNoShape >> recursivelyOwnedElement: aShape renderedIn: aCanvas [
	"do nothing"

	
]

{ #category : 'rendering' }
OPNoShape >> remove [
	"Null object pattern - do nothing"
]

{ #category : 'rendering' }
OPNoShape >> removeRender [
	"Null object pattern - do nothing"
]

{ #category : 'accessing' }
OPNoShape >> roassalShape [

	^ nil
]

{ #category : 'rendering' }
OPNoShape >> roassalShapeUnsubscribe: aSubscriber [
	"do nothing"

	
]

{ #category : 'accessing' }
OPNoShape >> sharedStyle [

	^ nil
]

{ #category : 'accessing' }
OPNoShape >> sourceEdges [

	^ OrderedCollection empty
]

{ #category : 'accessing' }
OPNoShape >> targetEdges [

	^ OrderedCollection empty
]

{ #category : 'subscription' }
OPNoShape >> unsubscribe: aReceiver [
	"do nothing"

	
]

{ #category : 'introspection' }
OPNoShape >> writeSlotNamed: aName value: anObject [

	<reflection: 'Class structural modification - Slot modification'>
	^ nil
]
