"
Draggable handle shown on a selected edge endpoint attached to another edge. Constrains dragging strictly along the host polyline, provides orthogonal and midpoint snapping with visual alignment guides, and announces an anchor change event on drag completion.
"
Class {
	#name : 'OPRSEdgeEndpointAnchorHandle',
	#superclass : 'OPRSAbstractDraggableControlPointHandle',
	#instVars : [
		'endpoint',
		'anchor',
		'initialBalance',
		'dragPosition',
		'alignmentLineShape'
	],
	#category : 'OpenPonk-Roassal-Polyline',
	#package : 'OpenPonk-Roassal',
	#tag : 'Polyline'
}

{ #category : 'accessing' }
OPRSEdgeEndpointAnchorHandle >> anchor [

	^ anchor
]

{ #category : 'private' }
OPRSEdgeEndpointAnchorHandle >> bestSnapCandidateForRawPoint: aRawPoint on: aHostLine within: aSnapMargin [

	| candidates best |
	candidates := OrderedCollection new.
	self
		orthogonalSnapCandidatesForRawPoint: aRawPoint
		on: aHostLine
		within: aSnapMargin
		into: candidates.
	(self midpointSnapCandidateForRawPoint: aRawPoint on: aHostLine within: aSnapMargin) ifNotNil: [ :midCandidate |
		candidates add: midCandidate ].
	candidates ifEmpty: [ ^ nil ].
	best := candidates first.
	candidates allButFirstDo: [ :each | each fourth < best fourth ifTrue: [ best := each ] ].
	^ best
]

{ #category : 'shapes' }
OPRSEdgeEndpointAnchorHandle >> createShape [

	^ RSBox new
		  size: self size;
		  rotateByDegrees: 45;
		  color: Color white;
		  borderDo: [ :b |
				  b
					  width: 2;
					  color: Color orange ];
		  yourself
]

{ #category : 'private' }
OPRSEdgeEndpointAnchorHandle >> dragStepFrom: anEvent [

	anEvent step ifNil: [ ^ 0 @ 0 ].
	^ anEvent camera ifNotNil: [ :camera | camera distanceFromPixelToSpace: anEvent step ] ifNil: [ anEvent step ]
]

{ #category : 'accessing' }
OPRSEdgeEndpointAnchorHandle >> endpoint [

	^ endpoint
]

{ #category : 'private' }
OPRSEdgeEndpointAnchorHandle >> midpointSnapCandidateForRawPoint: aRawPoint on: aHostLine within: aSnapMargin [

	| updater midPoint distance normal tickOffset |
	updater := OPRSAnchorConstraintUpdater new
		           line: aHostLine;
		           positionReference: (OPRSAnchorConstraintBalanceReference balance: 0.5);
		           yourself.
	midPoint := updater anchorPoint.
	distance := aRawPoint distanceTo: midPoint.
	distance <= aSnapMargin ifFalse: [ ^ nil ].
	normal := updater anchorSegment vector r isZero
		          ifTrue: [ 0 @ 1 ]
		          ifFalse: [ updater anchorSegment vector normal ].
	tickOffset := normal * 12.
	^ {
		  0.5.
		  (midPoint - tickOffset).
		  (midPoint + tickOffset).
		  distance }
]

{ #category : 'accessing' }
OPRSEdgeEndpointAnchorHandle >> on: aLine endpoint: anEndpointSymbol anchor: anAnchor [

	line := aLine.
	endpoint := anEndpointSymbol.
	anchor := anAnchor
]

{ #category : 'events' }
OPRSEdgeEndpointAnchorHandle >> onDragEnd: anEvent [

	| targetLine targetEndpoint oldBalance newBalance |
	self removeAlignmentLine.
	(line isNil or: [ anchor isNil ]) ifTrue: [ ^ self ].
	targetLine := line.
	targetEndpoint := endpoint.
	oldBalance := initialBalance ifNil: [ anchor balance ].
	newBalance := anchor balance.
	initialBalance := nil.
	dragPosition := nil.
	oldBalance = newBalance ifTrue: [ ^ self ].
	targetLine propertyAt: OPRSDraggableControlPoints ifPresent: [ :controlPointsInteraction |
			controlPointsInteraction
				announceAnchorChangedFor: targetLine
				endpoint: targetEndpoint
				oldBalance: oldBalance
				newBalance: newBalance ]
]

{ #category : 'events' }
OPRSEdgeEndpointAnchorHandle >> onDragStart: anEvent [

	(line isNil or: [ anchor isNil ]) ifTrue: [ ^ self ].
	self removeAlignmentLine.
	initialBalance := anchor balance.
	dragPosition := anchor anchorShape position copy
]

{ #category : 'events' }
OPRSEdgeEndpointAnchorHandle >> onDragging: anEvent [

	| hostLine rawNearest snapMargin snapCandidate |
	(line isNil or: [ anchor isNil or: [ anchor hostLine isNil ] ]) ifTrue: [ ^ self ].
	hostLine := anchor hostLine.
	hostLine controlPoints size < 2 ifTrue: [ ^ self ].
	initialBalance ifNil: [
			initialBalance := anchor balance.
			dragPosition := anchor anchorShape position copy ].
	dragPosition := dragPosition + (self dragStepFrom: anEvent).
	rawNearest := (OPRSAnchorConstraintUpdater new
		               line: hostLine;
		               yourself) nearestPointInfoForPoint: dragPosition.
	snapMargin := self snapMarginFor: anEvent.
	snapCandidate := snapMargin > 0 ifTrue: [ self bestSnapCandidateForRawPoint: rawNearest point on: hostLine within: snapMargin ].
	snapCandidate
		ifNotNil: [
				self showAlignmentLineFrom: snapCandidate second to: snapCandidate third.
				anchor balance: snapCandidate first ]
		ifNil: [
				self removeAlignmentLine.
				anchor balance: rawNearest balance ].
	line signalUpdate
]

{ #category : 'private' }
OPRSEdgeEndpointAnchorHandle >> orthogonalPointsFor: aReferencePoint onSegment: aSegment [

	| p1 p2 dx dy |
	p1 := aSegment from.
	p2 := aSegment to.
	dx := p2 x - p1 x.
	dy := p2 y - p1 y.
	^ Array streamContents: [ :stream |
			  dx isZero ifFalse: [
					  | parameter |
					  parameter := aReferencePoint x - p1 x / dx.
					  (parameter between: 0 and: 1) ifTrue: [ stream nextPut: aReferencePoint x @ (p1 y + (parameter * dy)) ] ].
			  dy isZero ifFalse: [
					  | parameter |
					  parameter := aReferencePoint y - p1 y / dy.
					  (parameter between: 0 and: 1) ifTrue: [ stream nextPut: p1 x + (parameter * dx) @ aReferencePoint y ] ] ]
]

{ #category : 'private' }
OPRSEdgeEndpointAnchorHandle >> orthogonalSnapCandidatesForRawPoint: aRawPoint on: aHostLine within: aSnapMargin into: aCollection [

	| updater lineLength refPoint previousLength |
	updater := OPRSAnchorConstraintUpdater new
		           line: aHostLine;
		           yourself.
	lineLength := updater lineLength.
	lineLength isZero ifTrue: [ ^ self ].
	refPoint := self referencePoint.
	previousLength := 0.
	updater segments do: [ :eachSegment |
			(self orthogonalPointsFor: refPoint onSegment: eachSegment) do: [ :candidatePoint |
					| distance |
					distance := aRawPoint distanceTo: candidatePoint.
					distance <= aSnapMargin ifTrue: [
							aCollection add: {
									(previousLength + (eachSegment from distanceTo: candidatePoint) / lineLength).
									candidatePoint.
									refPoint.
									distance } ] ].
			previousLength := previousLength + eachSegment length ]
]

{ #category : 'private' }
OPRSEdgeEndpointAnchorHandle >> referencePoint [

	line innerControlPoints ifNotEmpty: [ :innerPoints |
			^ endpoint = #source
				  ifTrue: [ innerPoints first ]
				  ifFalse: [ innerPoints last ] ].
	^ (endpoint = #source
		   ifTrue: [ line to ]
		   ifFalse: [ line from ]) position
]

{ #category : 'actions' }
OPRSEdgeEndpointAnchorHandle >> remove [

	self removeAlignmentLine.
	anchor := nil.
	super remove
]

{ #category : 'updating' }
OPRSEdgeEndpointAnchorHandle >> removeAlignmentLine [

	alignmentLineShape ifNil: [ ^ self ].
	alignmentLineShape remove.
	alignmentLineShape := nil
]

{ #category : 'rendering' }
OPRSEdgeEndpointAnchorHandle >> render [

	shape := self createShape.
	shape model: line.
	clickBox := self createClickBoxShape.
	clickBox model: line.
	line canvas
		add: shape;
		add: clickBox.
	self updatePosition.
	RSLocation new stick: shape on: clickBox.
	anchor anchorShape when: RSPositionChangedEvent do: [ self updatePosition ] for: self.
	clickBox
		when: RSMouseDragStart send: #onDragStart: to: self;
		when: RSMouseDragging send: #onDragging: to: self;
		when: RSMouseDragEnd send: #onDragEnd: to: self
]

{ #category : 'updating' }
OPRSEdgeEndpointAnchorHandle >> showAlignmentLineFrom: aStartPoint to: anEndPoint [

	self removeAlignmentLine.
	alignmentLineShape := RSLine new
		                      from: aStartPoint;
		                      to: anEndPoint;
		                      color: (Color lightOrange alpha: 0.8);
		                      yourself.
	line canvas add: alignmentLineShape
]

{ #category : 'accessing' }
OPRSEdgeEndpointAnchorHandle >> size [

	^ 9
]

{ #category : 'private' }
OPRSEdgeEndpointAnchorHandle >> snapMarginFor: anEvent [

	| configuration |
	anEvent altKeyPressed ifTrue: [ ^ 0 ].
	configuration := line canvas propertyAt: RSCanvasController ifPresent: #configuration ifAbsent: [ OPRSControlConfiguration new ].
	^ configuration dragSnapMargin
]

{ #category : 'updating' }
OPRSEdgeEndpointAnchorHandle >> updatePosition [

	(clickBox isNil or: [ anchor isNil ]) ifTrue: [ ^ self ].
	clickBox translateTo: anchor anchorShape position
]
