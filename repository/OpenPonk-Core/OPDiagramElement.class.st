"
Base class for visual diagram elements.
Holds visual properties (styles, bounds, Roassal shapes) and references the underlying model elements. For diagram-only elements, serves directly as the primary model.
"
Class {
	#name : 'OPDiagramElement',
	#superclass : 'Object',
	#instVars : [
		'modelElements',
		'owningElement',
		'targetEdges',
		'sourceEdges',
		'sharedStyle',
		'localStyle',
		'ownedElements',
		'roassalShape',
		'announcer'
	],
	#category : 'OpenPonk-Core-DiagramElements',
	#package : 'OpenPonk-Core',
	#tag : 'DiagramElements'
}

{ #category : 'rendering' }
OPDiagramElement class >> forModelElement: anObject [

	^ self new
		  modelElement: anObject;
		  yourself
]

{ #category : 'evaluating' }
OPDiagramElement class >> in: anOwner [

	^ self new
		  owningElement: anOwner;
		  yourself
]

{ #category : 'rendering' }
OPDiagramElement class >> in: anOwner forModelElement: anObject [

	^ self new
		  modelElement: anObject;
		  owningElement: anOwner;
		  yourself
]

{ #category : 'testing' }
OPDiagramElement class >> isAbstract [
	^ self = OPDiagramElement
]

{ #category : 'testing' }
OPDiagramElement class >> isEdge [
	^ false
]

{ #category : 'testing' }
OPDiagramElement class >> isNode [
	^ false
]

{ #category : 'rendering' }
OPDiagramElement class >> renderSimplifiedForController: aController [

	^ self new
		  renderBasicShapeIn: aController diagramController canvas;
		  yourself
]

{ #category : 'ston-core' }
OPDiagramElement class >> stonAllInstVarNames [

	"Override to encode my instances using a custom set of instance variables or to define their order."

	^ #( #modelElements #owningElement #targetEdges #sourceEdges
	     #sharedStyle #localStyle #ownedElements )
]

{ #category : 'layout' }
OPDiagramElement >> adaptBoundsToInnerBounds: anInnerRectangle [
	"Adapts this element bounds and position to encompass the given inner rectangle."
	self isContainer ifFalse: [ self error: self printString , ' is not a container.' ]
]

{ #category : 'interactions' }
OPDiagramElement >> addDraggableInteraction [
	roassalShape @ OPRSDraggable
]

{ #category : 'interactions' }
OPDiagramElement >> addEventForwardingFrom: anOriginalRoassalShape to: aTargetRoassalShape [

	| forward |
	self addPointerEventForwardingFrom: anOriginalRoassalShape to: aTargetRoassalShape.
	forward := [ :event |
		           aTargetRoassalShape announce: (event copy
				            shape: aTargetRoassalShape;
				            yourself) ].
	anOriginalRoassalShape
		when: RSMouseDragStart do: forward for: self;
		when: RSMouseDragEnd do: forward for: self;
		when: RSMouseDragging do: forward for: self
]

{ #category : 'interactions' }
OPDiagramElement >> addEventForwardingToOwner [

	| ownerRoassalShape |
	ownerRoassalShape := self owningElement
		                     ifExists: [ :owner |
		                     owner roassalShape ifNil: [ ^ self ] ]
		                     else: [ ^ self ].
	self addEventForwardingFrom: roassalShape to: ownerRoassalShape
]

{ #category : 'interactions' }
OPDiagramElement >> addInteractions [

	self shouldBeResizableByUser ifTrue: [ self addResizableInteraction ].

	self shouldBeSelectable ifTrue: [
			self addSelectableInteraction.
			self shouldBePositionableByUser ifTrue: [ self addSelectionDraggableInteraction ].
			^ self ].

	self shouldBePositionableByUser ifTrue: [
			self addDraggableInteraction.
			self addPointerEventForwardingToOwner.
			^ self ].

	self addEventForwardingToOwner
]

{ #category : 'interactions' }
OPDiagramElement >> addPointerEventForwardingFrom: anOriginalRoassalShape to: aTargetRoassalShape [

	| forward |
	forward := [ :event |
		           aTargetRoassalShape announce: (event copy
				            shape: aTargetRoassalShape;
				            yourself) ].
	anOriginalRoassalShape
		when: RSMouseEnter do: forward for: self;
		when: RSMouseLeave do: forward for: self;
		when: RSMouseClick do: forward for: self;
		when: RSMouseDoubleClick do: forward for: self
]

{ #category : 'interactions' }
OPDiagramElement >> addPointerEventForwardingToOwner [

	self owningElement ifExists: [ :owner | self addPointerEventForwardingFrom: roassalShape to: owner roassalShape ]
]

{ #category : 'interactions' }
OPDiagramElement >> addResizableInteraction [

	self resizableInteractionTarget @ OPRSResizable
]

{ #category : 'interactions' }
OPDiagramElement >> addSelectableInteraction [

	roassalShape @ self selectableInteraction
]

{ #category : 'interactions' }
OPDiagramElement >> addSelectionDraggableInteraction [

	roassalShape @ OPRSSelectionDraggable
]

{ #category : 'enumerating' }
OPDiagramElement >> allOwnedElements [

	^ (self ownedElements flatCollectAsSet: [ :each |
		   each allOwnedElements ]) , self ownedElements
]

{ #category : 'enumerating' }
OPDiagramElement >> allOwnedShapesPositionableByUser [

	self isRendered ifFalse: [ ^ #(  ) ].
	^ self ownedElements flatCollect: #allOwnedShapesPositionableByUser
]

{ #category : 'enumerating' }
OPDiagramElement >> allShapesPositionableByUser [

	^ self topMostOwningElement allOwnedShapesPositionableByUser
]

{ #category : 'announcing' }
OPDiagramElement >> announceRenderRemoved: aRoassalShape [

	self announcer announce: (OPDiagramElementRenderRemovedAnnouncement
			 forDiagramElement: self
			 roassalShape: aRoassalShape)
]

{ #category : 'announcing' }
OPDiagramElement >> announceRendered [

	self announcer announce:
		(OPDiagramElementRenderedAnnouncement forDiagramElement: self)
]

{ #category : 'accessing' }
OPDiagramElement >> announcer [

	^ announcer ifNil: [ announcer := Announcer new ]
]

{ #category : 'accessing' }
OPDiagramElement >> attachedShapes [

	^ #(  )
]

{ #category : 'actions' }
OPDiagramElement >> attachedShapesDo: aBlock [

	^ self attachedShapes
		  select: [ :each | each isNotNil and: [ each isInACanvas ] ]
		  thenDo: aBlock
]

{ #category : 'accessing' }
OPDiagramElement >> bounds [
	^ nil
]

{ #category : 'accessing' }
OPDiagramElement >> bounds: aNodeBounds [
	"Subclasses with spatial bounds override this method."
]

{ #category : 'accessing' }
OPDiagramElement >> canHaveController [

	^ true
]

{ #category : 'accessing' }
OPDiagramElement >> canvas [

	^ roassalShape canvas
]

{ #category : 'memento' }
OPDiagramElement >> captureGeometryMemento [
	^ nil
]

{ #category : 'initialization' }
OPDiagramElement >> createOwnedElementsWithoutController [

	"Might be overriden to add owned diagram elements that have no controller that would create them, for example labels. Make sure these do not exist yet (that could produce them multiple times)"

	
]

{ #category : 'testing' }
OPDiagramElement >> dependsOnDiagramElement: aDiagramElement [

	(aDiagramElement isNil or: [ aDiagramElement exists not ]) ifTrue: [ ^ false ].
	^ self dependsOnDiagramElement: aDiagramElement visited: IdentitySet new
]

{ #category : 'testing' }
OPDiagramElement >> dependsOnDiagramElement: aDiagramElement visited: aVisitedSet [

	(aVisitedSet includes: self) ifTrue: [ ^ false ].
	aVisitedSet add: self.
	^ self hasDependencyOn: aDiagramElement visited: aVisitedSet
]

{ #category : 'accessing' }
OPDiagramElement >> diagramElementOfType: aType withModelElement: anElement ifFound: aFoundBlock [

	((self isKindOf: aType) and: [ modelElements includes: anElement ])
		ifTrue: [ ^ aFoundBlock cull: self ].
	ownedElements do: [ :each |
		each
			diagramElementOfType: aType
			withModelElement: anElement
			ifFound: [ :found | ^ aFoundBlock cull: found ] ]
]

{ #category : 'accessing' }
OPDiagramElement >> diagramTheme [

	^ self owningElement ifExists: [ :owner | owner diagramTheme ] else: [ OPDiagramTheme current ]
]

{ #category : 'accessing' }
OPDiagramElement >> directDependencyElements [
	"Answer diagram elements that must exist and be rendered before the receiver."

	^ self owningElement exists
		  ifTrue: [ { self owningElement } ]
		  ifFalse: [ #(  ) ]
]

{ #category : 'accessing' }
OPDiagramElement >> directNodeRoassalShapes [
	"Answers roassal shapes of direct positionable node children, used for hierarchical layout calculations."
	^ (self ownedElements
		select: [ :eachChild | eachChild isPositionableByUser and: [ eachChild isRendered ] ]
		thenCollect: [ :eachChild | eachChild roassalShape ]) asGroup
]

{ #category : 'testing' }
OPDiagramElement >> exists [

	^ true
]

{ #category : 'ston-core' }
OPDiagramElement >> fromSton: aStonReader [
	aStonReader parseMapDo: [ :instVarName :value |
		instVarName = #modelElements
			ifTrue: [
				self modelElements: (value collect: [ :each |
					OPModelObjectReference withUUID: ([ UUID fromString: each ]
						on: Error
						do: [ each ]) ]) ]
			ifFalse: [
				self instVarNamed: (self stonInstVarNameFor: instVarName) asString put: value ] ]
]

{ #category : 'testing' }
OPDiagramElement >> hasDependencyOn: aDiagramElement visited: aVisitedSet [

	^ self owningElement == aDiagramElement or: [ self owningElement dependsOnDiagramElement: aDiagramElement visited: aVisitedSet ]
]

{ #category : 'conditions' }
OPDiagramElement >> ifExists: aFullBlockClosure [

	^ aFullBlockClosure cull: self
]

{ #category : 'existence' }
OPDiagramElement >> ifExists: aFullBlockClosure else: aFullBlockClosure2 [

	^ aFullBlockClosure cull: self
]

{ #category : 'conditions' }
OPDiagramElement >> ifNotExists: aFullBlockClosure [

	^ self
]

{ #category : 'initialization' }
OPDiagramElement >> initialize [

	super initialize.
	modelElements := #(  ).
	ownedElements := SRToManyLink
		                 on: self
		                 slot: #ownedElements
		                 oppositeSlot: #owningElement.
	sourceEdges := SRToManyLink
		               on: self
		               slot: #sourceEdges
		               oppositeSlot: #source.
	targetEdges := SRToManyLink
		               on: self
		               slot: #targetEdges
		               oppositeSlot: #target
]

{ #category : 'accessing' }
OPDiagramElement >> innerDraggableRoassalShapes [
	"Answers roassal shapes of all transitive positionable descendants that must move with this container during drag gestures."
	^ (self allOwnedElements
		select: [ :eachDescendant | eachDescendant isPositionableByUser and: [ eachDescendant isRendered ] ]
		thenCollect: [ :eachDescendant | eachDescendant roassalShape ]) asGroup
]

{ #category : 'accessing' }
OPDiagramElement >> innerNodeElements [
	"Answers direct positionable semantic node elements contained in this element."
	^ self ownedElements select: [ :eachChild | eachChild isPositionableByUser ]
]

{ #category : 'accessing' }
OPDiagramElement >> innerNodeRoassalShapes [
	"Answers rendered roassal shapes of direct semantic node elements."
	^ (self innerNodeElements
		select: [ :eachChild | eachChild isRendered ]
		thenCollect: [ :eachChild | eachChild roassalShape ]) asGroup
]

{ #category : 'testing' }
OPDiagramElement >> isBoundNode [

	^ false
]

{ #category : 'testing' }
OPDiagramElement >> isContainer [
	"Answers whether this diagram element can act as a hierarchical spatial container for other elements."
	^ false
]

{ #category : 'testing' }
OPDiagramElement >> isDiagramElement [
	^ true
]

{ #category : 'testing' }
OPDiagramElement >> isDiagramOnly [

	^ false
]

{ #category : 'testing' }
OPDiagramElement >> isEdge [
	^ self class isEdge
]

{ #category : 'testing' }
OPDiagramElement >> isNoShape [
	^ false
]

{ #category : 'testing' }
OPDiagramElement >> isNode [
	^ self class isNode
]

{ #category : 'testing' }
OPDiagramElement >> isPositionableByUser [

	^ self isRendered and: [ self shouldBePositionableByUser ]
]

{ #category : 'testing' }
OPDiagramElement >> isRendered [

	^ roassalShape isNotNil and: [ roassalShape isInACanvas ]
]

{ #category : 'conditions' }
OPDiagramElement >> isRenderedWithOwnedElements [

	^ self isRendered and: [ 
		  self ownedElements allSatisfy: [ :each | 
			  each isRenderedWithOwnedElements ] ]
]

{ #category : 'testing' }
OPDiagramElement >> isResizableByUser [

	^ self isRendered and: [ self shouldBeResizableByUser ]
]

{ #category : 'testing' }
OPDiagramElement >> isSelectable [

	^ roassalShape isSelectable
]

{ #category : 'testing' }
OPDiagramElement >> isTransient [
	"Answers whether this element is only a temporary visual scaffolding
	 that should not be serialized."
	
	^ false
]

{ #category : 'accessing' }
OPDiagramElement >> localStyle [
	^ localStyle
]

{ #category : 'accessing' }
OPDiagramElement >> localStyle: aStyle [

	localStyle ifNotNil: [ localStyle removedFromStyledElement: self ].
	(localStyle := aStyle) addedAsLocalToStyledElement: self.
	self styleChanged.
]

{ #category : 'accessing' }
OPDiagramElement >> minimumExportVersion [

	^ 2
]

{ #category : 'initialization' }
OPDiagramElement >> modelChanged [

	self isRendered ifTrue: [ self updateRenderFromModel ]
]

{ #category : 'accessing' }
OPDiagramElement >> modelElement [

	^ self ownModelElement ifNil: [ self owningElement ifExists: #modelElement ]
		  
]

{ #category : 'accessing' }
OPDiagramElement >> modelElement: anObject [

	anObject ifNil: [ ^ self modelElements: #(  ) ].
	(self modelElements size = 1 and: [
		 self modelElements first == anObject ]) ifTrue: [ ^ self ].
	self modelElements: { anObject }
]

{ #category : 'accessing' }
OPDiagramElement >> modelElements [

	^ modelElements
]

{ #category : 'accessing' }
OPDiagramElement >> modelElements: aCollection [

	self owningElement ifExists: [
		(aCollection includes: self owningElement modelElement) ifTrue: [
			aCollection size > 1 ifTrue: [
				self error: 'Cannot have same modelElement as owningElement has' ].
			^ self modelElement: nil ] ].

	modelElements := aCollection
]

{ #category : 'testing' }
OPDiagramElement >> movesWithOtherShape [

	^ false
]

{ #category : 'accessing' }
OPDiagramElement >> nearestControllerBearingElement [

	| cursor |
	cursor := self.
	[ cursor exists and: [ cursor shouldHaveController not ] ] whileTrue: [ cursor := cursor owningElement ].
	^ cursor
]

{ #category : 'accessing' }
OPDiagramElement >> orOwningElementWithPossibleController [

	self canHaveController ifTrue: [ ^ self ].
	^ owningElement orOwningElementWithPossibleController
]

{ #category : 'accessing' }
OPDiagramElement >> ownModelElement [

	^ self modelElements ifEmpty: [ nil ] ifNotEmpty: #first
]

{ #category : 'rendering' }
OPDiagramElement >> ownedElement: aShape renderedIn: aCanvas [

	self recursivelyOwnedElement: aShape renderedIn: aCanvas
]

{ #category : 'rendering' }
OPDiagramElement >> ownedElement: aShape willRenderIn: aCanvas [

	self isRendered ifTrue: [
		^ self
			  assert: roassalShape canvas = aCanvas
			  description:
			  'Reusing same diagram element for 2 canvases not allowed' ].
	self renderIn: aCanvas
]

{ #category : 'rendering' }
OPDiagramElement >> ownedElementRemovedRender: aDiagramElement [

	"hook - do nothing by default"
	
]

{ #category : 'accessing' }
OPDiagramElement >> ownedElements [

	^ ownedElements
]

{ #category : 'accessing' }
OPDiagramElement >> ownedElements: aCollection [

	ownedElements
		removeAll;
		addAll: aCollection
]

{ #category : 'accessing' }
OPDiagramElement >> owningElement [

	^ owningElement ifNil: [ OPNoShape instance ]
]

{ #category : 'accessing' }
OPDiagramElement >> owningElement: aDiagramElement [

	aDiagramElement ifNotNil: [
		(self modelElements includes: aDiagramElement modelElement) ifTrue: [
			self modelElements size > 1 ifTrue: [
				self error: 'Cannot have same modelElement as owningElement has' ].
			self modelElement: nil ] ].
	owningElement := SRToOneLink
		                 on: self
		                 slot: #owningElement
		                 oppositeSlot: #ownedElements
		                 updateFrom: owningElement
		                 to: aDiagramElement
]

{ #category : 'accessing' }
OPDiagramElement >> owningElementWithPossibleController [

	^ self owningElement orOwningElementWithPossibleController
]

{ #category : 'actions' }
OPDiagramElement >> pushBack [

	roassalShape ifNil: [ ^ self ].
	self attachedShapesDo: [ :each | each pushBack ].
	roassalShape pushBack
]

{ #category : 'actions' }
OPDiagramElement >> pushFront [

	roassalShape ifNil: [ ^ self ].
	roassalShape pushFront.
	self attachedShapesDo: [ :each | each pushFront ]
]

{ #category : 'initialization' }
OPDiagramElement >> recursivelyOwnedElement: aShape renderedIn: aCanvas [

	self owningElement recursivelyOwnedElement: aShape renderedIn: aCanvas
]

{ #category : 'removing' }
OPDiagramElement >> remove [

	[ self ownedElements isNotEmpty ] whileTrue: [
		self ownedElements anyOne remove ].
	self removeRender.
	self owningElement: nil
]

{ #category : 'accessing' }
OPDiagramElement >> removeLocalStylePropertyNamed: aName [

	self localStyle ifNotNil: [ :style |
		style removeKeyIfPresent: aName asSymbol ]
]

{ #category : 'removing' }
OPDiagramElement >> removeRender [

	| oldRoassalShape |
	self ownedElements do: [ :each | each removeRender ].
	roassalShape ifNil: [ ^ self ].
	self attachedShapesDo: [ :each | each remove ].
	roassalShape announcer unsubscribe: self.
	roassalShape remove.
	oldRoassalShape := roassalShape.
	roassalShape := nil.
	self owningElement ownedElementRemovedRender: self.
	self announceRenderRemoved: oldRoassalShape
]

{ #category : 'rendering' }
OPDiagramElement >> renderBasicShape [

	"should render a simple shape without using any modelElement info and any advanced shape complexity"

	^ self subclassResponsibility
]

{ #category : 'rendering' }
OPDiagramElement >> renderBasicShapeIn: aCanvas [

	self isRendered ifTrue: [ 
		roassalShape canvas = aCanvas ifFalse: [ 
			self error:
				'Reusing same diagram element for 2 canvases not allowed' ].
		^ self ].
	roassalShape := self renderBasicShape.
	roassalShape model: self.
	aCanvas add: roassalShape.
	^ roassalShape
]

{ #category : 'rendering' }
OPDiagramElement >> renderIn: aCanvas [

	self isRendered ifTrue: [ ^ self ].
	self owningElement ownedElement: self willRenderIn: aCanvas.
	self renderBasicShapeIn: aCanvas.
	self renderShapeDetails.
	self addInteractions.
	self createOwnedElementsWithoutController.
	self renderOwnedElementsWithoutController.
	self updateRenderFromModel.
	self updateRenderFromStyles.
	self updateRenderFromSelf.
	self owningElement ownedElement: self renderedIn: aCanvas.
	self announceRendered.
	^ roassalShape
]

{ #category : 'rendering' }
OPDiagramElement >> renderOwnedElementsWithoutController [

	self ownedElements
		reject: [ :each | each shouldHaveController ]
		thenDo: [ :each | each renderIn: self canvas ]
]

{ #category : 'rendering' }
OPDiagramElement >> renderShapeDetails [

	"Should render details of a shape created by renderBasicShape. This method is there to add interactivity and complexity like adding labels, actions on click etc. that have no own diagram elements (that labels usually have!)."

	"do nothing by default"

	
]

{ #category : 'interactions' }
OPDiagramElement >> resizableInteractionTarget [

	^ roassalShape
]

{ #category : 'serialization' }
OPDiagramElement >> resolveAllModelElements: aCollection [

	| success |
	success := self resolveModelElements: aCollection.
	self ownedElements removeAll: (self ownedElements reject: [ :each |
			 each resolveAllModelElements: aCollection ]).
	^ success
]

{ #category : 'serialization' }
OPDiagramElement >> resolveModelElements: aCollection [

	self modelElements: (self modelElements collect: [ :each |
			 [ each modelObjectFrom: aCollection ]
				 on: NotFound
				 do: [ :e |
					 OPDiagramInvalid signal:
						 'Diagram references non-existent model element. Try using Proceed to remove it'.
					 ^ false ] ]).
	^ true
]

{ #category : 'memento' }
OPDiagramElement >> restoreGeometryFromMemento: aGeometryMemento [
	"Subclasses override to restore their specific layout geometry."
]

{ #category : 'rendering' }
OPDiagramElement >> roassalShape [

	^ roassalShape
]

{ #category : 'rendering' }
OPDiagramElement >> roassalShapeUnsubscribe: aSubscriber [

	roassalShape ifNil: [ ^ self ].
	roassalShape announcer unsubscribe: aSubscriber
]

{ #category : 'rendering' }
OPDiagramElement >> roassalShapeWhen: anAnnouncementClass send: aSelector to: aReceiver [

	| subscription |
	self isRendered ifTrue: [
			self
				roassalShapeWithoutCheckWhen: anAnnouncementClass
				send: aSelector
				to: aReceiver ].
	subscription := nil.
	subscription := self announcer
		                when: OPDiagramElementRenderedAnnouncement
		                do: [
				                self
					                roassalShapeWithoutCheckWhen: anAnnouncementClass
					                send: aSelector
					                to: aReceiver.
				                subscription ifNotNil: [
					                self announcer removeSubscription: subscription ] ]
		                for: aReceiver
]

{ #category : 'rendering' }
OPDiagramElement >> roassalShapeWithoutCheckWhen: anAnnouncementClass send: aSelector to: aReceiver [

	self roassalShape
		when: anAnnouncementClass
		send: aSelector
		to: aReceiver
]

{ #category : 'serialization' }
OPDiagramElement >> roundPositionsAndExtents [
	"hook - do nothing by default"

	self ownedElements do: [ :each | each roundPositionsAndExtents ]
]

{ #category : 'interactions' }
OPDiagramElement >> selectableInteraction [

	^ OPRSNoInteraction
]

{ #category : 'accessing' }
OPDiagramElement >> sharedStyle [
	^ sharedStyle ifNil: [ self owningElement ifExists: #sharedStyle ]
]

{ #category : 'accessing' }
OPDiagramElement >> sharedStyle: aStyle [

	sharedStyle ifNotNil: [ sharedStyle removedFromStyledElement: self ].
	(sharedStyle := aStyle) addedAsSharedToStyledElement: self.
	self styleChanged.
]

{ #category : 'interactions' }
OPDiagramElement >> shouldBePositionableByUser [

	^ false
]

{ #category : 'interactions' }
OPDiagramElement >> shouldBeResizableByUser [

	^ false
]

{ #category : 'interactions' }
OPDiagramElement >> shouldBeSelectable [

	^ self selectableInteraction ~= OPRSNoInteraction and: [
		  self selectableInteraction class ~= OPRSNoInteraction ]
]

{ #category : 'accessing' }
OPDiagramElement >> shouldHaveController [

	^ self canHaveController and: [ self ownModelElement isNotNil ]
]

{ #category : 'accessing' }
OPDiagramElement >> sourceEdges [
	^ sourceEdges
]

{ #category : 'ston-core' }
OPDiagramElement >> stonInstVarNameFor: anInstVarName [
	^ anInstVarName
]

{ #category : 'ston persistence' }
OPDiagramElement >> stonOn: stonWriter [

	stonWriter writeObject: self streamMap: [ :dictionary |
			self class stonAllInstVarNames do: [ :instVarName |
				self stonVariable: instVarName to: dictionary ] ]
]

{ #category : 'initialization' }
OPDiagramElement >> stonPostReferenceResolution [
	"Hook that is called when references were resolved processing this object or one of its sub objects.
	Initialize synchronized links using unchecked additions to avoid modifying unresolved STONReference proxies."
	| rawOwnedElements rawSourceEdges rawTargetEdges |
	rawOwnedElements := ownedElements.
	rawSourceEdges := sourceEdges.
	rawTargetEdges := targetEdges.
	ownedElements := SRToManyLink
		                 on: self
		                 slot: #ownedElements
		                 oppositeSlot: #owningElement.
	rawOwnedElements ifNotNil: [ :elementsCollection |
		elementsCollection do: [ :eachElement | ownedElements uncheckedAdd: eachElement ] ].
	sourceEdges := SRToManyLink
		               on: self
		               slot: #sourceEdges
		               oppositeSlot: #source.
	rawSourceEdges ifNotNil: [ :edgesCollection |
		edgesCollection do: [ :eachEdge | sourceEdges uncheckedAdd: eachEdge ] ].
	targetEdges := SRToManyLink
		               on: self
		               slot: #targetEdges
		               oppositeSlot: #target.
	rawTargetEdges ifNotNil: [ :edgesCollection |
		edgesCollection do: [ :eachEdge | targetEdges uncheckedAdd: eachEdge ] ]
]

{ #category : 'instance creation' }
OPDiagramElement >> stonProcessSubObjects: block [

	"Execute block to (potentially) change each of my subObjects.
	In general, all instance and indexable variables are processed.
	Overwrite when necessary. Not used when #stonContainSubObjects returns false."

	self class stonAllInstVarNames do: [ :each | 
		self
			instVarNamed: each
			put: (block value: (self instVarNamed: each)) ]
]

{ #category : 'ston persistence' }
OPDiagramElement >> stonVariable: instVarName to: aDictionary [

	| value |
	value := self instVarNamed: instVarName.

	value ifNil: [ ^ self ].

	instVarName = #modelElements ifTrue: [
			value := value collect: [ :eachModelElement |
				         eachModelElement uuid asString ] ].

	(value isKindOf: SRToManyLink) ifTrue: [
		value := Array withAll: value ].

	(instVarName = #ownedElements and: [ value isNotNil ]) ifTrue: [
		value := value reject: [ :eachElement | eachElement isTransient ] ].

	aDictionary at: instVarName asSymbol put: value
]

{ #category : 'initialization' }
OPDiagramElement >> styleChanged [

	self isRendered ifTrue: [ self updateRenderFromStyles ]
]

{ #category : 'accessing' }
OPDiagramElement >> stylePropertyNamed: aName ifAbsent: aBlock [
	| nameSymbol |
	nameSymbol := aName asSymbol.
	self localStyle ifNotNil: [ :style |
		style at: nameSymbol ifPresent: [ :value | ^ value ] ].
	self styleSheet ifNotNil: [ :sheet |
		sheet
			propertyNamed: nameSymbol
			forElement: self
			ifPresent: [ :value | ^ value ] ].
	self sharedStyle ifNotNil: [ :style |
		style at: nameSymbol ifPresent: [ :value | ^ value ] ].
	self owningElement ifExists: [ :owner |
		^ owner stylePropertyNamed: nameSymbol ifAbsent: aBlock ].
	^ aBlock value
]

{ #category : 'accessing' }
OPDiagramElement >> stylePropertyNamed: aName put: aValue [

	self localStyle ifNil: [ self localStyle: OPOpenPonkShapeStyle new ].
	self localStyle at: aName asSymbol put: aValue
]

{ #category : 'accessing' }
OPDiagramElement >> styleSheet [
	^ self owningElement ifExists: [ :owner | owner styleSheet ]
]

{ #category : 'accessing' }
OPDiagramElement >> styleTypeNames [
	| names model |
	names := OrderedCollection new.
	model := self ownModelElement ifNil: [ self modelElement ].
	model ifNotNil: [
		names addIfNotPresent: model className asString ].
	names addIfNotPresent: self className asString.
	^ names
]

{ #category : 'initialization' }
OPDiagramElement >> supportsColorChange [

	^ (self supportsColorChangeOfType: #fillColor) or: [
		  (self supportsColorChangeOfType: #strokeColor) or: [
			  self supportsColorChangeOfType: #fontColor ] ]
]

{ #category : 'initialization' }
OPDiagramElement >> supportsColorChangeOfType: aSymbol [

	^ (self respondsTo: aSymbol asSymbol) and: [
		  self respondsTo: aSymbol asMutator ]
]

{ #category : 'accessing' }
OPDiagramElement >> targetEdges [
	^ targetEdges
]

{ #category : 'initialization' }
OPDiagramElement >> topMostOwningElement [

	^ self owningElement
		  ifExists: [ :owner | owner topMostOwningElement ]
		  else: [ self ]
]

{ #category : 'subscription' }
OPDiagramElement >> unsubscribe: aReceiver [

	^ self announcer unsubscribe: aReceiver
]

{ #category : 'rendering' }
OPDiagramElement >> updateFromRender [
	"Do nothing - hook for subclasses."
]

{ #category : 'rendering' }
OPDiagramElement >> updateOwnRenderFromStyles [
	"Subclasses and traits update this element's own Roassal shapes from styles without recursing to owned elements."

	
]

{ #category : 'rendering' }
OPDiagramElement >> updateOwnRenderFromTheme [

	self updateOwnRenderFromStyles
]

{ #category : 'rendering' }
OPDiagramElement >> updateRenderFromModel [

	self ownedElements select: #isRendered thenDo: #updateRenderFromModel
]

{ #category : 'rendering' }
OPDiagramElement >> updateRenderFromSelf [

	self isRendered ifFalse: [ ^ self ].
	self ownedElements do: #updateRenderFromSelf.
	roassalShape signalUpdate
]

{ #category : 'initialization' }
OPDiagramElement >> updateRenderFromStyles [

	self isRendered ifFalse: [ ^ self ].
	self withBaseAppearanceUpdateDo: [ self updateOwnRenderFromStyles ].
	self ownedElements select: #isRendered thenDo: #updateRenderFromStyles
]

{ #category : 'rendering' }
OPDiagramElement >> updateRenderFromTheme [

	self isRendered ifFalse: [ ^ self ].
	OPRSTheme use: self diagramTheme during: [
			self withBaseAppearanceUpdateDo: [
					self updateOwnRenderFromTheme.
					roassalShape propertyAt: OPRSAnchorConstraint ifPresent: [ :constraint | constraint updateGuideLineColor ].
					roassalShape propertyAt: OPRSResizable ifPresent: [ :resizable | resizable updateColorsFromTheme ].
					roassalShape propertyAt: OPRSDraggableControlPoints ifPresent: [ :controlPoints | controlPoints updateColorsFromTheme ].
					roassalShape propertyAt: OPRSSelectable ifPresent: [ :selectable | selectable updateColorsFromTheme ] ] ].
	roassalShape signalUpdate.
	self ownedElements select: #isRendered thenDo: #updateRenderFromTheme
]

{ #category : 'announcing' }
OPDiagramElement >> when: anAnnouncementClass send: aSelector to: aReceiver [

	^ self announcer
		  when: anAnnouncementClass
		  send: aSelector
		  to: aReceiver
]

{ #category : 'rendering' }
OPDiagramElement >> withBaseAppearanceUpdateDo: aBlock [

	roassalShape ifNil: [ ^ aBlock value ].
	^ roassalShape
		  propertyAt: OPRSAppearanceState
		  ifPresent: [ :state | OPRSTheme use: self diagramTheme during: [ state withBaseAppearanceUpdateDo: aBlock ] ]
		  ifAbsent: aBlock
]
