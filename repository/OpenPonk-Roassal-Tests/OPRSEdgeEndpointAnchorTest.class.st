"
Tests endpoint anchor proxies pinned to lines, including multi-hop propagation, event and interaction exclusions, cycle guards, and subscription cleanup on removal.
"
Class {
	#name : 'OPRSEdgeEndpointAnchorTest',
	#superclass : 'TestCase',
	#instVars : [
		'canvas',
		'sourceBox',
		'targetBox',
		'hostLine'
	],
	#category : 'OpenPonk-Roassal-Tests-AnchorConstraint',
	#package : 'OpenPonk-Roassal-Tests',
	#tag : 'AnchorConstraint'
}

{ #category : 'helpers' }
OPRSEdgeEndpointAnchorTest >> newPolylineFrom: aFromShape to: aToShape [

	| polyline |
	polyline := OPRSPolyline new
		            attachPoint: OPRSOrthogonalBorderAttachPoint new;
		            controlPointsController: OPRSDraggableCPController new;
		            from: aFromShape;
		            to: aToShape;
		            yourself.
	canvas add: polyline.
	polyline update.
	^ polyline
]

{ #category : 'running' }
OPRSEdgeEndpointAnchorTest >> setUp [

	super setUp.
	canvas := RSCanvas new.
	sourceBox := RSBox new
		             extent: 20 @ 20;
		             translateTo: 0 @ 0;
		             yourself.
	targetBox := RSBox new
		             extent: 20 @ 20;
		             translateTo: 200 @ 0;
		             yourself.
	canvas
		add: sourceBox;
		add: targetBox.
	hostLine := self newPolylineFrom: sourceBox to: targetBox
]

{ #category : 'helpers' }
OPRSEdgeEndpointAnchorTest >> subscriptionsFor: aSubscriber on: aShape [

	^ aShape announcer subscriptions subscriptions select: [ :each | each subscriber == aSubscriber ]
]

{ #category : 'running' }
OPRSEdgeEndpointAnchorTest >> tearDown [

	canvas := nil.
	sourceBox := nil.
	targetBox := nil.
	hostLine := nil.
	super tearDown
]

{ #category : 'tests' }
OPRSEdgeEndpointAnchorTest >> testAnchorShapeIsExcludedFromSelectionHitTestingAndSnapping [

	| anchor anchorBox clickableBox draggableInteraction dragEvent dragStep |
	anchor := OPRSEdgeEndpointAnchor on: hostLine balance: 0.5.
	anchorBox := anchor anchorShape.

	self assert: anchorBox extent equals: 0.0 @ 0.0.
	self assert: anchorBox color equals: Color transparent.
	self assert: (anchorBox propertyAt: OPRSEdgeEndpointAnchor) identicalTo: anchor.
	self
		deny: (anchorBox includesPoint: anchorBox position)
		description: 'Zero-extent anchor proxy must not match geometric hit-testing'.
	self deny: anchorBox isSelectable description: 'Anchor proxy shape must not be marquee-selectable'.
	self deny: anchorBox isSelectionDraggable description: 'Anchor proxy shape must not be draggable or an alignment snap target'.

	"Even with active event subscriptions on anchorBox, hit-testing must not intercept clicks from hostLine"
	anchorBox when: RSMouseClick do: [ :event |  ] for: self.
	self assert: anchorBox hasEventCallback description: 'Precondition: anchorBox has active subscriptions'.
	self assertCollection: (canvas shapesWithActionForPosition: anchorBox position) hasSameElements: { hostLine }.
	self assert: (anchorBox shapeWithActionForPosition: anchorBox position) identicalTo: nil.

	"Alignment snapping in OPRSSelectionDraggable must ignore anchorBox"
	clickableBox := RSBox new
		                extent: 20 @ 20;
		                translateTo: 100 @ 50;
		                yourself.
	draggableInteraction := OPRSSelectionDraggable new.
	clickableBox addInteraction: draggableInteraction.
	canvas add: clickableBox.
	dragEvent := RSMouseDragging new
		             canvas: canvas;
		             shape: clickableBox;
		             step: 2 @ 0;
		             yourself.
	draggableInteraction startDrag: dragEvent.
	dragStep := draggableInteraction dragStepForEvent: dragEvent.
	self assert: dragStep equals: 2 @ 0.
	draggableInteraction endDrag: (RSMouseDragEnd new
			 canvas: canvas;
			 shape: clickableBox;
			 yourself)
]

{ #category : 'tests' }
OPRSEdgeEndpointAnchorTest >> testAttachedAnchorsRegistryOnHostLineAndCleanupOnRemove [

	| firstAnchor secondAnchor |
	self assertEmpty: (OPRSEdgeEndpointAnchor attachedAnchorsOn: hostLine).
	firstAnchor := OPRSEdgeEndpointAnchor on: hostLine balance: 0.25.
	secondAnchor := OPRSEdgeEndpointAnchor on: hostLine balance: 0.75.
	self assertCollection: (OPRSEdgeEndpointAnchor attachedAnchorsOn: hostLine) hasSameElements: {
			firstAnchor.
			secondAnchor }.

	firstAnchor remove.
	self assertCollection: (OPRSEdgeEndpointAnchor attachedAnchorsOn: hostLine) hasSameElements: { secondAnchor }.

	secondAnchor remove.
	self assertEmpty: (OPRSEdgeEndpointAnchor attachedAnchorsOn: hostLine).
	self
		deny: (hostLine hasProperty: OPRSEdgeEndpointAnchor attachedAnchorsPropertyKey)
		description: 'Removing the last attached anchor should clean up the host line property'
]

{ #category : 'tests' }
OPRSEdgeEndpointAnchorTest >> testBalanceForPointAndPointAtBalanceAcrossLineOrientations [

	| verticalSource verticalTarget verticalLine bentLine |
	"Horizontal host line from 10@0 to 190@0"
	self assert: (OPRSEdgeEndpointAnchor balanceForPoint: 10 @ 0 on: hostLine) closeTo: 0.0.
	self assert: (OPRSEdgeEndpointAnchor balanceForPoint: 55 @ 20 on: hostLine) closeTo: 0.25.
	self assert: (OPRSEdgeEndpointAnchor balanceForPoint: 100 @ -15 on: hostLine) closeTo: 0.5.
	self assert: (OPRSEdgeEndpointAnchor balanceForPoint: 250 @ 0 on: hostLine) closeTo: 1.0.
	self assert: (OPRSEdgeEndpointAnchor pointOn: hostLine atBalance: 0.25) equals: 55.0 @ 0.0.
	self assert: (OPRSEdgeEndpointAnchor pointOn: hostLine atBalance: -0.5) equals: 10.0 @ 0.0.
	self assert: (OPRSEdgeEndpointAnchor pointOn: hostLine atBalance: 1.5) equals: 190.0 @ 0.0.

	"Vertical host line from 0@10 to 0@210"
	verticalSource := RSBox new
		                  extent: 20 @ 20;
		                  translateTo: 0 @ 0;
		                  yourself.
	verticalTarget := RSBox new
		                  extent: 20 @ 20;
		                  translateTo: 0 @ 220;
		                  yourself.
	canvas
		add: verticalSource;
		add: verticalTarget.
	verticalLine := self newPolylineFrom: verticalSource to: verticalTarget.
	self assert: (OPRSEdgeEndpointAnchor balanceForPoint: 30 @ 60 on: verticalLine) closeTo: 0.25.
	self assert: (OPRSEdgeEndpointAnchor pointOn: verticalLine atBalance: 0.75) equals: 0.0 @ 160.0.

	"Bent 2-segment host line of total length 200: (0@0)->(100@0)->(100@100)"
	bentLine := RSPolyline new
		            from: 0 @ 0;
		            to: 100 @ 100;
		            controlPoints: {
				            (0 @ 0).
				            (100 @ 0).
				            (100 @ 100) };
		            yourself.
	canvas add: bentLine.
	self assert: (OPRSEdgeEndpointAnchor balanceForPoint: 50 @ -10 on: bentLine) closeTo: 0.25.
	self assert: (OPRSEdgeEndpointAnchor balanceForPoint: 110 @ 50 on: bentLine) closeTo: 0.75.
	self assert: (OPRSEdgeEndpointAnchor pointOn: bentLine atBalance: 0.75) equals: 100.0 @ 50.0.

	"Degenerate and nil host lines fall back cleanly"
	self assert: (OPRSEdgeEndpointAnchor balanceForPoint: 10 @ 10 on: nil) equals: 0.5.
	self assert: (OPRSEdgeEndpointAnchor pointOn: nil atBalance: 0.25) equals: 0 @ 0.
	self
		assert: (OPRSEdgeEndpointAnchor balanceForPoint: 10 @ 10 on: (RSPolyline new
					  controlPoints: #(  );
					  yourself))
		equals: 0.5
]

{ #category : 'tests' }
OPRSEdgeEndpointAnchorTest >> testDeferredCanvasAttachmentPositionsAnchorWithoutInflatingBounds [

	| detachedSource detachedTarget detachedLine anchor boundsBefore boundsAfter |
	detachedSource := RSBox new
		                  extent: 20 @ 20;
		                  translateTo: 500 @ 500;
		                  yourself.
	detachedTarget := RSBox new
		                  extent: 20 @ 20;
		                  translateTo: 700 @ 500;
		                  yourself.
	detachedLine := OPRSPolyline new
		                attachPoint: OPRSOrthogonalBorderAttachPoint new;
		                controlPointsController: OPRSDraggableCPController new;
		                from: detachedSource;
		                to: detachedTarget;
		                yourself.
	detachedLine update.

	anchor := OPRSEdgeEndpointAnchor on: detachedLine balance: 0.5.
	self deny: anchor anchorShape isInACanvas description: 'Anchor shape should wait until host line is added to a canvas'.
	self assert: anchor anchorShape position equals: 600.0 @ 500.0.

	canvas
		add: detachedSource;
		add: detachedTarget.
	boundsBefore := detachedSource encompassingRectangle merge: detachedTarget encompassingRectangle.
	canvas add: detachedLine.
	self assert: anchor anchorShape isInACanvas description: 'Adding host line to canvas should add anchor shape to canvas'.
	self assert: anchor anchorShape position equals: 600.0 @ 500.0.

	boundsAfter := detachedSource encompassingRectangle merge:
		               (detachedTarget encompassingRectangle merge: anchor anchorShape encompassingRectangle).
	self assert: boundsAfter equals: boundsBefore
]

{ #category : 'tests' }
OPRSEdgeEndpointAnchorTest >> testEdgeToEdgeAndThreeHopChainPropagation [

	| nodeC nodeD anchor1 edge2 anchor2 edge3 anchor3 edge4 |
	nodeC := RSBox new
		         extent: 20 @ 20;
		         translateTo: 100 @ 100;
		         yourself.
	nodeD := RSBox new
		         extent: 20 @ 20;
		         translateTo: 200 @ 100;
		         yourself.
	canvas
		add: nodeC;
		add: nodeD.

	anchor1 := OPRSEdgeEndpointAnchor on: hostLine balance: 0.5.
	edge2 := self newPolylineFrom: anchor1 anchorShape to: nodeC.
	anchor2 := OPRSEdgeEndpointAnchor on: edge2 balance: 0.5.
	edge3 := self newPolylineFrom: anchor2 anchorShape to: nodeD.
	anchor3 := OPRSEdgeEndpointAnchor on: edge3 balance: 0.5.
	edge4 := self newPolylineFrom: anchor3 anchorShape to: anchor1 anchorShape.

	self assert: anchor1 anchorShape position equals: 100.0 @ 0.0.
	self assert: anchor2 anchorShape position equals: 100.0 @ 45.0.
	self assert: anchor3 anchorShape position equals: 145.0 @ 69.75.
	self assert: edge4 controlPoints first equals: 145.0 @ 69.75.
	self assert: edge4 controlPoints last equals: 100.0 @ 0.0.

	"Move hostLine target node vertically and verify full 3-hop propagation"
	targetBox translateTo: 200 @ 40.
	self assert: anchor1 anchorShape position x closeTo: 100.0.
	self assert: anchor1 anchorShape position y closeTo: 20.0.
	self assert: edge2 controlPoints first equals: anchor1 anchorShape position.
	self assert: edge3 controlPoints first equals: anchor2 anchorShape position.
	self assert: edge4 controlPoints first equals: anchor3 anchorShape position.
	self assert: edge4 controlPoints last equals: anchor1 anchorShape position.

	"Drag hostLine waypoint and verify full 3-hop propagation"
	hostLine
		controlPoints: {
				(10 @ 0).
				(100 @ 40).
				(190 @ 40) };
		update;
		announce: OPRSDraggedControlPointsEvent new.
	self assert: edge2 controlPoints first equals: anchor1 anchorShape position.
	self assert: edge3 controlPoints first equals: anchor2 anchorShape position.
	self assert: edge4 controlPoints first equals: anchor3 anchorShape position.
	self assert: edge4 controlPoints last equals: anchor1 anchorShape position
]

{ #category : 'tests' }
OPRSEdgeEndpointAnchorTest >> testEdgeToNodeUpdatesAndBalanceClamping [

	| externalNode anchor childLine |
	externalNode := RSBox new
		                extent: 20 @ 20;
		                translateTo: 100 @ 100;
		                yourself.
	canvas add: externalNode.

	anchor := OPRSEdgeEndpointAnchor on: hostLine balance: 0.25.
	childLine := self newPolylineFrom: anchor anchorShape to: externalNode.

	self assert: anchor balance equals: 0.25.
	self assert: anchor anchorShape position equals: 55.0 @ 0.0.
	self assert: childLine controlPoints first equals: 55.0 @ 0.0.

	anchor balance: 0.75.
	self assert: anchor balance equals: 0.75.
	self assert: anchor anchorShape position equals: 145.0 @ 0.0.
	self assert: childLine controlPoints first equals: 145.0 @ 0.0.

	"Idempotent balance assignment"
	anchor balance: 0.75.
	self assert: anchor anchorShape position equals: 145.0 @ 0.0.

	"Clamping out-of-range balances"
	anchor balance: -0.5.
	self assert: anchor balance equals: 0.
	self assert: anchor anchorShape position equals: 10.0 @ 0.0.

	anchor balance: 1.5.
	self assert: anchor balance equals: 1.
	self assert: anchor anchorShape position equals: 190.0 @ 0.0
]

{ #category : 'tests' }
OPRSEdgeEndpointAnchorTest >> testNodeToEdgeUpdatesOnHostNodeMoveResizeAndWaypointDrag [

	| externalNode anchor childLine |
	externalNode := RSBox new
		                extent: 20 @ 20;
		                translateTo: 100 @ 100;
		                yourself.
	canvas add: externalNode.

	anchor := OPRSEdgeEndpointAnchor on: hostLine.
	childLine := self newPolylineFrom: externalNode to: anchor anchorShape.

	self assert: anchor hostLine identicalTo: hostLine.
	self assert: anchor balance equals: 0.5.
	self assert: anchor anchorShape position equals: 100.0 @ 0.0.
	self assert: childLine controlPoints last equals: 100.0 @ 0.0.

	"Move host source node"
	sourceBox translateTo: 40 @ 0.
	self assert: anchor anchorShape position equals: 120.0 @ 0.0.
	self assert: childLine controlPoints last equals: 120.0 @ 0.0.

	"Drag a host waypoint symmetrically between the equal-sized endpoints"
	hostLine
		controlPoints: {
				(50 @ 0).
				(120 @ 60).
				(190 @ 0) };
		update;
		announce: OPRSDraggedControlPointsEvent new.
	self assert: anchor anchorShape position equals: 120.0 @ 60.0.
	self assert: childLine controlPoints last equals: 120.0 @ 60.0.

	"Direct hostLine position change (e.g. translating line control points)"
	hostLine
		controlPoints: {
				(50 @ 20).
				(120 @ 80).
				(190 @ 20) };
		announce: RSPositionChangedEvent new.
	self assert: anchor anchorShape position equals: 120.0 @ 80.0.
	self assert: childLine controlPoints last equals: 120.0 @ 80.0.

	"Straighten line, resize host target node, and update connected lines (matching OPNode resize behavior)"
	hostLine
		innerControlPoints: #(  );
		update.
	targetBox extent: 60 @ 20.
	targetBox updateConnectedLines.
	self assert: anchor anchorShape position equals: 110.0 @ 0.0.
	self assert: childLine controlPoints last equals: 110.0 @ 0.0
]

{ #category : 'tests' }
OPRSEdgeEndpointAnchorTest >> testRecursiveUpdateGuardOnForcedCycle [

	| nodeC anchor1 edge2 cyclicAnchor |
	nodeC := RSBox new
		         extent: 20 @ 20;
		         translateTo: 100 @ 100;
		         yourself.
	canvas add: nodeC.

	anchor1 := OPRSEdgeEndpointAnchor on: hostLine balance: 0.5.
	edge2 := self newPolylineFrom: anchor1 anchorShape to: nodeC.
	cyclicAnchor := OPRSEdgeEndpointAnchor on: edge2 balance: 0.5.
	hostLine from: cyclicAnchor anchorShape.

	"Move nodeC so cyclicAnchor moves, updating hostLine and re-entering anchor1 updatePosition"
	nodeC translateTo: 140 @ 140.
	self assert: anchor1 anchorShape isInACanvas description: 'Cyclic update guard must terminate without removing anchor'
]

{ #category : 'tests' }
OPRSEdgeEndpointAnchorTest >> testRemoveCleansUpSubscriptionsAndCanvasShapes [

	| anchor childLine shapeCountBefore secondAnchor thirdAnchor pointHostLine pointAnchor degenerateLine degenerateAnchor unattachedAnchor |
	unattachedAnchor := OPRSEdgeEndpointAnchor new.
	unattachedAnchor remove.
	unattachedAnchor updatePosition.
	self assert: unattachedAnchor hostLine identicalTo: nil.

	shapeCountBefore := canvas shapes size.
	anchor := OPRSEdgeEndpointAnchor on: hostLine balance: 0.5.
	childLine := self newPolylineFrom: anchor anchorShape to: targetBox.
	self assert: anchor anchorShape isInACanvas description: 'Anchor shape should be in canvas before removal'.

	"Explicit removal and idempotent second call"
	childLine remove.
	anchor remove.
	anchor remove.
	self deny: anchor anchorShape isInACanvas description: 'Anchor shape should be removed from canvas after explicit remove'.
	self assert: anchor hostLine identicalTo: nil.
	self assert: canvas shapes size equals: shapeCountBefore.
	self assertEmpty: (self subscriptionsFor: anchor on: hostLine).
	self assertEmpty: (self subscriptionsFor: anchor on: sourceBox).
	self assertEmpty: (self subscriptionsFor: anchor on: targetBox).
	self assertEmpty: (self subscriptionsFor: anchor on: anchor anchorShape).

	"Direct anchorShape removal unsubscribes from host line and endpoints"
	secondAnchor := OPRSEdgeEndpointAnchor on: hostLine balance: 0.5.
	secondAnchor anchorShape remove.
	self assert: secondAnchor hostLine identicalTo: nil.
	self assertEmpty: (self subscriptionsFor: secondAnchor on: hostLine).
	self assertEmpty: (self subscriptionsFor: secondAnchor on: sourceBox).
	self assertEmpty: (self subscriptionsFor: secondAnchor on: targetBox).

	"Point-valued endpoints and degenerate control points are handled cleanly"
	pointHostLine := RSPolyline new
		                 from: 0 @ 0;
		                 to: 100 @ 0;
		                 controlPoints: {
				                 (0 @ 0).
				                 (100 @ 0) };
		                 yourself.
	canvas add: pointHostLine.
	pointAnchor := OPRSEdgeEndpointAnchor on: pointHostLine balance: 0.5.
	self assert: pointAnchor anchorShape position equals: 50.0 @ 0.0.
	pointAnchor remove.
	self assertEmpty: (self subscriptionsFor: pointAnchor on: pointHostLine).
	pointHostLine remove.

	degenerateLine := RSPolyline new
		                  controlPoints: #(  );
		                  yourself.
	canvas add: degenerateLine.
	degenerateAnchor := OPRSEdgeEndpointAnchor on: degenerateLine balance: 0.5.
	self assert: degenerateAnchor anchorShape position equals: 0 @ 0.
	degenerateAnchor remove.
	degenerateLine remove.

	"Removing hostLine removes anchor shape, cascades connected child line, and cleans up subscriptions"
	thirdAnchor := OPRSEdgeEndpointAnchor on: hostLine balance: 0.5.
	childLine := self newPolylineFrom: thirdAnchor anchorShape to: targetBox.
	hostLine remove.
	self deny: thirdAnchor anchorShape isInACanvas description: 'Removing host line must remove anchor shape from canvas'.
	self deny: childLine isInACanvas description: 'Removing host line must cascade removal to child line connected to anchor'.
	self assertEmpty: (self subscriptionsFor: thirdAnchor on: hostLine).
	self assertEmpty: (self subscriptionsFor: thirdAnchor on: sourceBox).
	self assertEmpty: (self subscriptionsFor: thirdAnchor on: targetBox)
]
