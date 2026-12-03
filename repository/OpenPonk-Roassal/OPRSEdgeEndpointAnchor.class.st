"
Maintains an invisible zero-extent bounding shape pinned along a host line at a normalized balance (0.0 to 1.0) so other lines can connect to an edge endpoint as if it were a node. Tracks host endpoint movement, resizing, waypoint changes, and removal while guarding against cyclic updates and remaining transparent to selection, dragging, snapping, and event hit-testing.
"
Class {
	#name : 'OPRSEdgeEndpointAnchor',
	#superclass : 'RSObject',
	#instVars : [
		'hostLine',
		'anchorShape',
		'balance',
		'isUpdating',
		'subscribedEndpoints'
	],
	#category : 'OpenPonk-Roassal-AnchorConstraint',
	#package : 'OpenPonk-Roassal',
	#tag : 'AnchorConstraint'
}

{ #category : 'accessing' }
OPRSEdgeEndpointAnchor class >> attachedAnchorsOn: aHostLine [

	^ aHostLine propertyAt: self attachedAnchorsPropertyKey ifAbsent: [ #(  ) ]
]

{ #category : 'accessing' }
OPRSEdgeEndpointAnchor class >> attachedAnchorsPropertyKey [

	^ #opEdgeEndpointAnchors
]

{ #category : 'accessing' }
OPRSEdgeEndpointAnchor class >> balanceForPoint: aPoint on: aHostLine [

	(aHostLine isNil or: [ aHostLine controlPoints size < 2 ]) ifTrue: [ ^ 0.5 ].
	^ ((OPRSAnchorConstraintUpdater new
		    line: aHostLine;
		    yourself) nearestPointInfoForPoint: aPoint) balance
]

{ #category : 'instance creation' }
OPRSEdgeEndpointAnchor class >> on: aHostLine [

	^ self on: aHostLine balance: 0.5
]

{ #category : 'instance creation' }
OPRSEdgeEndpointAnchor class >> on: aHostLine balance: aNumber [

	^ self new
		  balance: aNumber;
		  attachTo: aHostLine;
		  yourself
]

{ #category : 'accessing' }
OPRSEdgeEndpointAnchor class >> pointOn: aHostLine atBalance: aNumber [

	| clampedBalance |
	(aHostLine isNil or: [ aHostLine controlPoints size < 2 ]) ifTrue: [
		^ aHostLine ifNil: [ 0 @ 0 ] ifNotNil: [ aHostLine position ] ].
	clampedBalance := (aNumber min: 1) max: 0.
	^ (OPRSAnchorConstraintUpdater new
		   line: aHostLine;
		   positionReference: (OPRSAnchorConstraintBalanceReference balance: clampedBalance);
		   yourself) anchorPoint
]

{ #category : 'building' }
OPRSEdgeEndpointAnchor >> addAnchorShapeToCanvas [

	hostLine canvas add: self anchorShape.
	self updatePosition
]

{ #category : 'accessing' }
OPRSEdgeEndpointAnchor >> anchorShape [

	anchorShape ifNotNil: [ ^ anchorShape ].
	anchorShape := RSBox new
		               size: 0;
		               color: Color transparent;
		               yourself.
	anchorShape propertyAt: self class put: self.
	^ anchorShape
]

{ #category : 'building' }
OPRSEdgeEndpointAnchor >> attachTo: aHostLine [

	hostLine := aHostLine.
	(hostLine propertyAt: self class attachedAnchorsPropertyKey ifAbsentPut: [ IdentitySet new ]) add: self.
	self updatePosition.
	self subscribeToHostLine.
	hostLine isInACanvas
		ifTrue: [ self addAnchorShapeToCanvas ]
		ifFalse: [ hostLine when: RSShapeAddedEvent do: [ self addAnchorShapeToCanvas ] for: self ]
]

{ #category : 'accessing' }
OPRSEdgeEndpointAnchor >> balance [

	^ balance
]

{ #category : 'accessing' }
OPRSEdgeEndpointAnchor >> balance: aNumber [

	| clampedBalance |
	clampedBalance := (aNumber min: 1) max: 0.
	clampedBalance = balance ifTrue: [ ^ self ].
	balance := clampedBalance.
	hostLine ifNotNil: [ self updatePosition ]
]

{ #category : 'updating' }
OPRSEdgeEndpointAnchor >> computeAnchorPoint [

	^ self class pointOn: hostLine atBalance: balance
]

{ #category : 'accessing' }
OPRSEdgeEndpointAnchor >> hostLine [

	^ hostLine
]

{ #category : 'initialization' }
OPRSEdgeEndpointAnchor >> initialize [

	super initialize.
	balance := 0.5.
	isUpdating := false.
	subscribedEndpoints := OrderedCollection new
]

{ #category : 'removing' }
OPRSEdgeEndpointAnchor >> remove [

	subscribedEndpoints do: [ :each | each announcer unsubscribe: self ].
	subscribedEndpoints removeAll.
	hostLine ifNotNil: [
			hostLine propertyAt: self class attachedAnchorsPropertyKey ifPresent: [ :anchors |
					anchors remove: self ifAbsent: [ ].
					anchors ifEmpty: [ hostLine removeKey: self class attachedAnchorsPropertyKey ] ].
			hostLine announcer unsubscribe: self.
			hostLine := nil ].
	anchorShape ifNotNil: [
			anchorShape announcer unsubscribe: self.
			anchorShape remove ]
]

{ #category : 'building' }
OPRSEdgeEndpointAnchor >> subscribeToEndpoint: anEndpoint [

	(anEndpoint isNil or: [ anEndpoint isPoint ]) ifTrue: [ ^ self ].
	subscribedEndpoints add: anEndpoint.
	anEndpoint when: RSPositionChangedEvent do: [ self updatePosition ] for: self.
	anEndpoint when: RSExtentChangedEvent do: [ self updatePosition ] for: self
]

{ #category : 'building' }
OPRSEdgeEndpointAnchor >> subscribeToHostLine [

	hostLine when: OPRSDraggedControlPointsEvent do: [ self updatePosition ] for: self.
	hostLine when: RSExtentChangedEvent do: [ self updatePosition ] for: self.
	hostLine when: RSPositionChangedEvent do: [ self updatePosition ] for: self.
	hostLine when: RSShapeRemovedEvent do: [ self remove ] for: self.
	self subscribeToEndpoint: hostLine from.
	self subscribeToEndpoint: hostLine to.
	self anchorShape when: RSShapeRemovedEvent do: [ self remove ] for: self
]

{ #category : 'updating' }
OPRSEdgeEndpointAnchor >> updatePosition [

	isUpdating ifTrue: [ ^ self ].
	(hostLine isNil or: [ hostLine controlPoints size < 2 ]) ifTrue: [ ^ self ].
	isUpdating := true.
	[ self anchorShape translateTo: self computeAnchorPoint ] ensure: [ isUpdating := false ]
]
