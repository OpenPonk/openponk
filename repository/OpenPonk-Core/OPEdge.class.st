"
Structural diagram element representing a relationship or connection rendered as a path/edge. 
Manages routing points (waypoints) and holds references to the source and target elements.
"
Class {
	#name : 'OPEdge',
	#superclass : 'OPDiagramElement',
	#instVars : [
		'source',
		'target',
		'waypoints',
		'sourceAnchorBalance',
		'targetAnchorBalance',
		'sourceEndpointAnchor',
		'targetEndpointAnchor'
	],
	#category : 'OpenPonk-Core-DiagramElements',
	#package : 'OpenPonk-Core',
	#tag : 'DiagramElements'
}

{ #category : 'testing' }
OPEdge class >> isEdge [
	^ true
]

{ #category : 'testing' }
OPEdge class >> isNode [
	^ false
]

{ #category : 'rendering' }
OPEdge class >> renderSimplifiedForController: aController [

	| edge sourceElement |
	sourceElement := aController source diagramElement.
	edge := self new
		        source: sourceElement;
		        target: aController target diagramElement;
		        yourself.
	sourceElement isEdge ifTrue: [ edge sourceAnchorBalance: aController sourceAnchorBalance ].
	edge renderBasicShapeIn: aController diagramController canvas.
	^ edge
]

{ #category : 'ston-core' }
OPEdge class >> stonAllInstVarNames [
	"Override to encode my instances using a custom set of instance variables or to define their order."

	^ super stonAllInstVarNames , #( #source #target #waypoints #sourceAnchorBalance #targetAnchorBalance )
]

{ #category : 'rendering' }
OPEdge >> addDraggableControlPointsInteraction [
	(self roassalShape hasInteraction: OPRSDraggableControlPoints)
		ifFalse: [ self roassalShape @ OPRSDraggableControlPoints ]
]

{ #category : 'rendering' }
OPEdge >> addInteractions [
	super addInteractions.
	self shouldHaveDraggableControlPoints ifTrue: [
		self addDraggableControlPointsInteraction ]
]

{ #category : 'memento' }
OPEdge >> captureGeometryMemento [

	^ {
		  self source.
		  self target.
		  (self waypoints ifEmpty: [ nil ] ifNotEmpty: [ :currentWaypoints | currentWaypoints copy ]).
		  self sourceAnchorBalance.
		  self targetAnchorBalance }
]

{ #category : 'private' }
OPEdge >> createEndpointAnchorOn: aHostEdge balance: aBalanceOrNil [

	| hostLine |
	self
		assert: (self wouldCreateEdgeCycleWith: aHostEdge) not
		description: 'Cannot attach edge endpoint to an edge that depends on it'.
	hostLine := aHostEdge roassalShape.
	self assert: hostLine isNotNil description: 'Host edge must be rendered before attaching an endpoint anchor'.
	^ OPRSEdgeEndpointAnchor on: hostLine balance: (aBalanceOrNil ifNil: [ 0.5 ])
]

{ #category : 'accessing' }
OPEdge >> directDependencyElements [

	^ Array streamContents: [ :stream |
			  super directDependencyElements do: [ :each | stream nextPut: each ].
			  (self source isNotNil and: [ self source exists ]) ifTrue: [ stream nextPut: self source ].
			  (self target isNotNil and: [ self target exists ]) ifTrue: [ stream nextPut: self target ] ]
]

{ #category : 'testing' }
OPEdge >> hasDependencyOn: aDiagramElement visited: aVisitedSet [

	^ (super hasDependencyOn: aDiagramElement visited: aVisitedSet) or: [
			  self source == aDiagramElement or: [
					  self target == aDiagramElement or: [
							  (self source dependsOnDiagramElement: aDiagramElement visited: aVisitedSet) or: [
								  self target dependsOnDiagramElement: aDiagramElement visited: aVisitedSet ] ] ] ]
]

{ #category : 'accessing' }
OPEdge >> innerWaypoints [

	^ waypoints copyFrom: 2 to: waypoints size - 1
]

{ #category : 'accessing' }
OPEdge >> innerWaypoints: aCollection [

	self isRendered ifTrue: [
		self waypoints:
			{ self roassalShape controlPoints first } , aCollection
			, { self roassalShape controlPoints last } ]
]

{ #category : 'testing' }
OPEdge >> isAttachedToEdge [

	^ self source isEdge or: [ self target isEdge ]
]

{ #category : 'removing' }
OPEdge >> remove [

	super remove.
	self source: nil.
	self target: nil
]

{ #category : 'removing' }
OPEdge >> removeEndpointAnchors [

	sourceEndpointAnchor ifNotNil: [ :anchor |
			sourceEndpointAnchor := nil.
			anchor remove ].
	targetEndpointAnchor ifNotNil: [ :anchor |
			targetEndpointAnchor := nil.
			anchor remove ]
]

{ #category : 'removing' }
OPEdge >> removeRender [

	super removeRender.
	self removeEndpointAnchors
]

{ #category : 'memento' }
OPEdge >> restoreGeometryFromMemento: aGeometryMemento [

	aGeometryMemento ifNil: [ ^ self ].
	aGeometryMemento first ifNotNil: [ :savedSource | self source: savedSource ].
	aGeometryMemento second ifNotNil: [ :savedTarget | self target: savedTarget ].
	aGeometryMemento third ifNotNil: [ :savedWaypoints | self waypoints: savedWaypoints copy ].
	self sourceAnchorBalance: (aGeometryMemento at: 4).
	self targetAnchorBalance: (aGeometryMemento at: 5)
]

{ #category : 'serialization' }
OPEdge >> roundPositionsAndExtents [

	self waypoints: (self waypoints collect: [ :each | each rounded ]).
	super roundPositionsAndExtents
]

{ #category : 'interactions' }
OPEdge >> selectableInteraction [

	^ OPRSSelectable highlightColorBlue
]

{ #category : 'testing' }
OPEdge >> shouldHaveDraggableControlPoints [
	^ true
]

{ #category : 'accessing' }
OPEdge >> source [

	^ source ifNil: [ OPNoShape instance ]
]

{ #category : 'accessing' }
OPEdge >> source: anElement [

	self assert: (self wouldCreateEdgeCycleWith: anElement) not description: 'Edge source attachment would create a cycle'.
	source := SRToOneLink
		          on: self
		          slot: #source
		          oppositeSlot: #sourceEdges
		          updateFrom: source
		          to: anElement
]

{ #category : 'accessing' }
OPEdge >> sourceAnchorBalance [

	^ sourceAnchorBalance
]

{ #category : 'accessing' }
OPEdge >> sourceAnchorBalance: aNumberOrNil [

	sourceAnchorBalance := aNumberOrNil ifNotNil: [ :value | (value min: 1) max: 0 ]
]

{ #category : 'accessing' }
OPEdge >> sourceEndpointAnchor [

	^ sourceEndpointAnchor
]

{ #category : 'rendering' }
OPEdge >> sourceRoassalShape [

	sourceEndpointAnchor ifNotNil: [ :existingAnchor |
			sourceEndpointAnchor := nil.
			existingAnchor remove ].
	self source isEdge ifFalse: [ ^ self source roassalShape ].
	sourceEndpointAnchor := self createEndpointAnchorOn: self source balance: sourceAnchorBalance.
	^ sourceEndpointAnchor anchorShape
]

{ #category : 'accessing' }
OPEdge >> target [

	^ target ifNil: [ OPNoShape instance ]
]

{ #category : 'accessing' }
OPEdge >> target: anElement [

	self assert: (self wouldCreateEdgeCycleWith: anElement) not description: 'Edge target attachment would create a cycle'.
	target := SRToOneLink
		          on: self
		          slot: #target
		          oppositeSlot: #targetEdges
		          updateFrom: target
		          to: anElement
]

{ #category : 'accessing' }
OPEdge >> targetAnchorBalance [

	^ targetAnchorBalance
]

{ #category : 'accessing' }
OPEdge >> targetAnchorBalance: aNumberOrNil [

	targetAnchorBalance := aNumberOrNil ifNotNil: [ :value | (value min: 1) max: 0 ]
]

{ #category : 'accessing' }
OPEdge >> targetEndpointAnchor [

	^ targetEndpointAnchor
]

{ #category : 'rendering' }
OPEdge >> targetRoassalShape [

	targetEndpointAnchor ifNotNil: [ :existingAnchor |
			targetEndpointAnchor := nil.
			existingAnchor remove ].
	self target isEdge ifFalse: [ ^ self target roassalShape ].
	targetEndpointAnchor := self createEndpointAnchorOn: self target balance: targetAnchorBalance.
	^ targetEndpointAnchor anchorShape
]

{ #category : 'rendering' }
OPEdge >> updateEdgeShapeFromSelf [

	sourceEndpointAnchor ifNotNil: [ :anchor | anchor balance: (sourceAnchorBalance ifNil: [ 0.5 ]) ].
	targetEndpointAnchor ifNotNil: [ :anchor | anchor balance: (targetAnchorBalance ifNil: [ 0.5 ]) ].
	waypoints ifNotNil: [
			roassalShape innerControlPoints: self innerWaypoints.
			roassalShape to announce: (RSPositionChangedEvent new
					 oldPosition: roassalShape to position;
					 newPosition: roassalShape to position;
					 yourself).
			roassalShape update ]
]

{ #category : 'rendering' }
OPEdge >> updateFromRender [

	self waypoints: roassalShape controlPoints.
	sourceEndpointAnchor ifNotNil: [ :anchor | self sourceAnchorBalance: anchor balance ].
	targetEndpointAnchor ifNotNil: [ :anchor | self targetAnchorBalance: anchor balance ].
	super updateFromRender
]

{ #category : 'rendering' }
OPEdge >> updateRenderFromSelf [

	self isRendered ifFalse: [ ^ self ].
	(roassalShape propertyAt: OPRSDraggableControlPoints ifAbsent: [ nil ])
		ifNotNil: [ :controlPointsInteraction | controlPointsInteraction updateDuring: [ self updateEdgeShapeFromSelf ] ]
		ifNil: [ self updateEdgeShapeFromSelf ].
	super updateRenderFromSelf
]

{ #category : 'accessing' }
OPEdge >> waypoints [
	^ waypoints ifNil: [
		self isRendered
			ifTrue: [ roassalShape controlPoints copy ]
			ifFalse: [ #() ] ]
]

{ #category : 'accessing' }
OPEdge >> waypoints: anObject [

	waypoints := anObject
]

{ #category : 'testing' }
OPEdge >> wouldCreateEdgeCycleWith: aDiagramElement [

	aDiagramElement ifNil: [ ^ false ].
	aDiagramElement exists ifFalse: [ ^ false ].
	aDiagramElement == self ifTrue: [ ^ true ].
	^ aDiagramElement dependsOnDiagramElement: self
]
