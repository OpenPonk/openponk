"
Unit tests verifying draggable edge-endpoint anchor handles, balance clamping, orthogonal and midpoint snapping, Alt-key bypass, alignment guide cleanup, and anchor change event announcements.
"
Class {
	#name : 'OPRSEdgeEndpointAnchorHandleTest',
	#superclass : 'TestCase',
	#instVars : [
		'canvas',
		'sourceBox',
		'targetBox',
		'externalBox',
		'hostLine'
	],
	#category : 'OpenPonk-Roassal-Tests-Polyline',
	#package : 'OpenPonk-Roassal-Tests',
	#tag : 'Polyline'
}

{ #category : 'helpers' }
OPRSEdgeEndpointAnchorHandleTest >> newPolylineFrom: aFromShape to: aToShape [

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

{ #category : 'helpers' }
OPRSEdgeEndpointAnchorHandleTest >> orangeGuideLinesOnCanvas [

	^ canvas shapes select: [ :each | (each isKindOf: RSLine) and: [ each color = (Color lightOrange alpha: 0.8) ] ]
]

{ #category : 'running' }
OPRSEdgeEndpointAnchorHandleTest >> setUp [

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
	externalBox := RSBox new
		               extent: 20 @ 20;
		               translateTo: 60 @ 100;
		               yourself.
	canvas
		add: sourceBox;
		add: targetBox;
		add: externalBox.
	hostLine := self newPolylineFrom: sourceBox to: targetBox
]

{ #category : 'running' }
OPRSEdgeEndpointAnchorHandleTest >> tearDown [

	canvas := nil.
	sourceBox := nil.
	targetBox := nil.
	externalBox := nil.
	hostLine := nil.
	super tearDown
]

{ #category : 'tests' }
OPRSEdgeEndpointAnchorHandleTest >> testAnchorHandleDragClampsAndAnnouncesChangedEvent [

	| anchor childLine interaction handle announcedEvents |
	anchor := OPRSEdgeEndpointAnchor on: hostLine balance: 0.25.
	childLine := self newPolylineFrom: externalBox to: anchor anchorShape.
	interaction := OPRSDraggableControlPoints new.
	childLine addInteraction: interaction.
	interaction showHandles.
	handle := interaction anchorHandles first.

	announcedEvents := OrderedCollection new.
	canvas
		when: OPRSEdgeAnchorChangedEvent
		do: [ :event |
				announcedEvents add: event.
				"Simulate OPModifyEdgeAnchorCommand rebuilding handles synchronously during onDragEnd:"
				interaction updateDuring: [ anchor balance: event newBalance ] ]
		for: self.

	"Zero-delta drag must not announce event"
	handle clickBox announce: (RSMouseDragStart new
			 shape: handle clickBox;
			 canvas: canvas;
			 yourself).
	handle clickBox announce: (RSMouseDragEnd new
			 shape: handle clickBox;
			 canvas: canvas;
			 yourself).
	self assertEmpty: announcedEvents.

	"Drag past right end clamps balance to 1.0 and announces event cleanly despite synchronous rebuild"
	handle clickBox announce: (RSMouseDragStart new
			 shape: handle clickBox;
			 canvas: canvas;
			 yourself).
	handle clickBox announce: (RSMouseDragging new
			 shape: handle clickBox;
			 canvas: canvas;
			 step: 400 @ 0;
			 optionKeyPressed: true;
			 yourself).
	self assert: anchor balance equals: 1.
	handle clickBox announce: (RSMouseDragEnd new
			 shape: handle clickBox;
			 canvas: canvas;
			 yourself).
	self assert: announcedEvents size equals: 1.
	self assert: announcedEvents first line identicalTo: childLine.
	self assert: announcedEvents first endpoint equals: #target.
	self assert: announcedEvents first oldBalance closeTo: 0.25.
	self assert: announcedEvents first newBalance equals: 1.

	"Drag past left end clamps balance to 0.0 (using rebuilt handle)"
	handle := interaction anchorHandles first.
	handle clickBox announce: (RSMouseDragStart new
			 shape: handle clickBox;
			 canvas: canvas;
			 yourself).
	handle clickBox announce: (RSMouseDragging new
			 shape: handle clickBox;
			 canvas: canvas;
			 step: -500 @ 0;
			 optionKeyPressed: true;
			 yourself).
	self assert: anchor balance equals: 0.
	handle clickBox announce: (RSMouseDragEnd new
			 shape: handle clickBox;
			 canvas: canvas;
			 yourself).
	self assert: announcedEvents size equals: 2.
	self assert: announcedEvents second newBalance equals: 0.
	interaction remove
]

{ #category : 'tests' }
OPRSEdgeEndpointAnchorHandleTest >> testAnchorHandleEdgeCasesAndClosestSnapCandidateSelection [

	| anchor childLine interaction handle degenerateHost degenerateAnchor degenerateChild degenerateInteraction degenerateHandle sourceAnchor sourceChild sourceInteraction sourceHandle |
	"1. When both orthogonal snap (x=104) and midpoint (x=100) are within snapMargin=5, closer candidate (midpoint at 100) wins"
	externalBox translateTo: 104 @ 100.
	anchor := OPRSEdgeEndpointAnchor on: hostLine balance: 0.2.
	childLine := self newPolylineFrom: externalBox to: anchor anchorShape.
	interaction := OPRSDraggableControlPoints new.
	childLine addInteraction: interaction.
	interaction showHandles.
	handle := interaction anchorHandles first.

	"Canvas has no RSCanvasController -> falls back to OPRSControlConfiguration new (default margin 5).
	Drag from 46@0 by +55@0 -> raw 101@0 (1px from midpoint 100, 3px from orthogonal 104) -> midpoint wins"
	handle onDragging: (RSMouseDragging new
			 shape: handle clickBox;
			 step: 55 @ 0;
			 yourself).
	self assert: anchor balance closeTo: 0.5.

	"Drag event with nil step is a no-op"
	handle onDragging: (RSMouseDragging new
			 shape: handle clickBox;
			 canvas: canvas;
			 yourself).
	self assert: anchor balance closeTo: 0.5.

	"Announce helper ignores unchanged balance"
	interaction
		announceAnchorChangedFor: childLine
		endpoint: #target
		oldBalance: 0.5
		newBalance: 0.5.

	"Drag end without prior dragStart, then calls after removal are safe no-ops"
	handle onDragEnd: RSMouseDragEnd new.
	interaction remove.
	handle updatePosition.
	handle onDragStart: RSMouseDragStart new.
	handle onDragging: RSMouseDragging new.
	handle onDragEnd: RSMouseDragEnd new.
	self assert: handle anchor identicalTo: nil.

	"2. Source-endpoint handle on a bent edge snaps to innerControlPoints first"
	sourceAnchor := OPRSEdgeEndpointAnchor on: hostLine balance: 0.2.
	sourceChild := self newPolylineFrom: sourceAnchor anchorShape to: externalBox.
	sourceChild
		controlPoints: {
				sourceAnchor anchorShape position.
				(80 @ 50).
				(104 @ 90) };
		update.
	sourceInteraction := OPRSDraggableControlPoints new.
	sourceChild addInteraction: sourceInteraction.
	sourceInteraction showHandles.
	sourceHandle := sourceInteraction anchorHandles first.
	sourceHandle onDragStart: RSMouseDragStart new.
	sourceHandle onDragging: (RSMouseDragging new
			 shape: sourceHandle clickBox;
			 canvas: canvas;
			 step: 32 @ 0;
			 yourself).
	self assert: sourceAnchor anchorShape position x closeTo: 80.0.
	sourceInteraction remove.

	"3. Degenerate zero-length and empty host lines handle snapping safely"
	degenerateHost := RSPolyline new
		                  from: 50 @ 50;
		                  to: 50 @ 50;
		                  controlPoints: {
				                  (50 @ 50).
				                  (50 @ 50) };
		                  yourself.
	canvas add: degenerateHost.
	degenerateAnchor := OPRSEdgeEndpointAnchor on: degenerateHost balance: 0.5.
	degenerateChild := self newPolylineFrom: externalBox to: degenerateAnchor anchorShape.
	degenerateInteraction := OPRSDraggableControlPoints new.
	degenerateChild addInteraction: degenerateInteraction.
	degenerateInteraction showHandles.
	degenerateHandle := degenerateInteraction anchorHandles first.
	degenerateHandle onDragStart: RSMouseDragStart new.
	degenerateHandle onDragging: (RSMouseDragging new
			 shape: degenerateHandle clickBox;
			 canvas: canvas;
			 step: 1 @ 0;
			 yourself).
	self assert: degenerateAnchor balance equals: 0.5.
	degenerateHost controlPoints: #(  ).
	self assert: (OPRSEdgeEndpointAnchor pointOn: degenerateHost atBalance: 0.5) equals: degenerateHost position.
	degenerateHandle onDragging: (RSMouseDragging new
			 shape: degenerateHandle clickBox;
			 canvas: canvas;
			 step: 1 @ 0;
			 yourself).
	degenerateInteraction remove
]

{ #category : 'tests' }
OPRSEdgeEndpointAnchorHandleTest >> testAnchorHandleSnapsOrthogonallyToOppositeNodeAndInnerWaypointAndDrawsGuideLine [

	| config canvasController anchor childLine interaction handle verticalHostSource verticalHostTarget verticalHost vAnchor vChild vInteraction vHandle |
	config := OPRSControlConfiguration new
		          dragSnapMargin: 5;
		          yourself.
	canvasController := RSCanvasController new
		                    configuration: config;
		                    yourself.
	canvas propertyAt: RSCanvasController put: canvasController.

	"Horizontal host line (10@0 -> 190@0); externalBox center at 60@100 -> vertical alignment at x = 60"
	anchor := OPRSEdgeEndpointAnchor on: hostLine balance: 0.2.
	childLine := self newPolylineFrom: externalBox to: anchor anchorShape.
	interaction := OPRSDraggableControlPoints new.
	childLine addInteraction: interaction.
	interaction showHandles.
	handle := interaction anchorHandles first.

	"Start at 46@0; drag +12@0 -> raw 58@0 is within 5px of x = 60 -> snaps to 60@0"
	handle clickBox announce: (RSMouseDragStart new
			 shape: handle clickBox;
			 canvas: canvas;
			 yourself).
	handle clickBox announce: (RSMouseDragging new
			 shape: handle clickBox;
			 canvas: canvas;
			 step: 12 @ 0;
			 yourself).
	self assert: anchor anchorShape position x closeTo: 60.0.
	self assert: self orangeGuideLinesOnCanvas size equals: 1.

	"Drag away outside snap margin -> guide line removed"
	handle clickBox announce: (RSMouseDragging new
			 shape: handle clickBox;
			 canvas: canvas;
			 step: 20 @ 0;
			 yourself).
	self assert: anchor anchorShape position x closeTo: 78.0.
	self assertEmpty: self orangeGuideLinesOnCanvas.

	handle clickBox announce: (RSMouseDragEnd new
			 shape: handle clickBox;
			 canvas: canvas;
			 yourself).
	self assertEmpty: self orangeGuideLinesOnCanvas.

	"With an inner waypoint at 140@50, dragging near x = 140 snaps to the inner waypoint rather than externalBox"
	childLine
		controlPoints: {
				(60 @ 90).
				(140 @ 50).
				anchor anchorShape position };
		update.
	interaction rebuild.
	handle := interaction anchorHandles first.
	handle clickBox announce: (RSMouseDragStart new
			 shape: handle clickBox;
			 canvas: canvas;
			 yourself).
	handle clickBox announce: (RSMouseDragging new
			 shape: handle clickBox;
			 canvas: canvas;
			 step: 60 @ 0;
			 yourself).
	self assert: anchor anchorShape position x closeTo: 140.0.
	self assert: self orangeGuideLinesOnCanvas size equals: 1.
	interaction remove.
	self assertEmpty: self orangeGuideLinesOnCanvas.

	"Vertical host line (300@10 -> 300@210); opposite node at 60@100 -> horizontal alignment at y = 100"
	verticalHostSource := RSBox new
		                      extent: 20 @ 20;
		                      translateTo: 300 @ 0;
		                      yourself.
	verticalHostTarget := RSBox new
		                      extent: 20 @ 20;
		                      translateTo: 300 @ 220;
		                      yourself.
	canvas
		add: verticalHostSource;
		add: verticalHostTarget.
	verticalHost := self newPolylineFrom: verticalHostSource to: verticalHostTarget.
	vAnchor := OPRSEdgeEndpointAnchor on: verticalHost balance: 0.1.
	vChild := self newPolylineFrom: vAnchor anchorShape to: externalBox.
	vInteraction := OPRSDraggableControlPoints new.
	vChild addInteraction: vInteraction.
	vInteraction showHandles.
	vHandle := vInteraction anchorHandles first.

	"Start at 300@30; drag 0@68 -> raw 300@98 within 5px of y = 100 -> snaps to 300@100"
	vHandle clickBox announce: (RSMouseDragStart new
			 shape: vHandle clickBox;
			 canvas: canvas;
			 yourself).
	vHandle clickBox announce: (RSMouseDragging new
			 shape: vHandle clickBox;
			 canvas: canvas;
			 step: 0 @ 68;
			 yourself).
	self assert: vAnchor anchorShape position y closeTo: 100.0.
	self assert: self orangeGuideLinesOnCanvas size equals: 1.
	vHandle clickBox announce: (RSMouseDragEnd new
			 shape: vHandle clickBox;
			 canvas: canvas;
			 yourself).
	self assertEmpty: self orangeGuideLinesOnCanvas.
	vInteraction remove
]

{ #category : 'tests' }
OPRSEdgeEndpointAnchorHandleTest >> testAnchorHandleSnapsToHostMidpointAndAltKeyBypassesSnapping [

	| config canvasController anchor childLine interaction handle |
	config := OPRSControlConfiguration new
		          dragSnapMargin: 5;
		          yourself.
	canvasController := RSCanvasController new
		                    configuration: config;
		                    yourself.
	canvas propertyAt: RSCanvasController put: canvasController.

	"Host line 10@0 -> 190@0 has midpoint at 100@0 (balance = 0.5); externalBox is at 60@100"
	anchor := OPRSEdgeEndpointAnchor on: hostLine balance: 0.2.
	childLine := self newPolylineFrom: externalBox to: anchor anchorShape.
	interaction := OPRSDraggableControlPoints new.
	childLine addInteraction: interaction.
	interaction showHandles.
	handle := interaction anchorHandles first.

	"Start at 46@0; drag +51@0 -> raw 97@0 within 5px of midpoint 100@0 -> snaps to balance 0.5"
	handle clickBox announce: (RSMouseDragStart new
			 shape: handle clickBox;
			 canvas: canvas;
			 yourself).
	handle clickBox announce: (RSMouseDragging new
			 shape: handle clickBox;
			 canvas: canvas;
			 step: 51 @ 0;
			 yourself).
	self assert: anchor balance closeTo: 0.5.
	self assert: anchor anchorShape position x closeTo: 100.0.
	self assert: self orangeGuideLinesOnCanvas size equals: 1.

	"Holding Alt bypasses midpoint snapping and removes guide line"
	handle clickBox announce: (RSMouseDragging new
			 shape: handle clickBox;
			 canvas: canvas;
			 step: 0 @ 0;
			 optionKeyPressed: true;
			 yourself).
	self assert: anchor anchorShape position x closeTo: 97.0.
	self assertEmpty: self orangeGuideLinesOnCanvas.

	handle clickBox announce: (RSMouseDragEnd new
			 shape: handle clickBox;
			 canvas: canvas;
			 yourself).
	interaction remove
]

{ #category : 'tests' }
OPRSEdgeEndpointAnchorHandleTest >> testAnchorHandlesShownOnlyForEdgeAnchoredEndpointsAndRemoved [

	| regularInteraction anchor1 nodeToEdge nodeToEdgeInteraction anchor2 secondHost edgeToEdge edgeToEdgeInteraction |
	regularInteraction := OPRSDraggableControlPoints new.
	hostLine addInteraction: regularInteraction.
	regularInteraction showHandles.
	self assertEmpty: regularInteraction anchorHandles.
	regularInteraction remove.

	anchor1 := OPRSEdgeEndpointAnchor on: hostLine balance: 0.5.
	nodeToEdge := self newPolylineFrom: externalBox to: anchor1 anchorShape.
	nodeToEdgeInteraction := OPRSDraggableControlPoints new.
	nodeToEdge addInteraction: nodeToEdgeInteraction.
	nodeToEdgeInteraction showHandles.
	self assert: nodeToEdgeInteraction anchorHandles size equals: 1.
	self assert: nodeToEdgeInteraction anchorHandles first endpoint equals: #target.
	self assert: nodeToEdgeInteraction anchorHandles first anchor identicalTo: anchor1.
	nodeToEdgeInteraction removeHandles.
	self assertEmpty: nodeToEdgeInteraction anchorHandles.
	nodeToEdgeInteraction remove.

	secondHost := self newPolylineFrom: sourceBox to: externalBox.
	anchor2 := OPRSEdgeEndpointAnchor on: secondHost balance: 0.5.
	edgeToEdge := self newPolylineFrom: anchor1 anchorShape to: anchor2 anchorShape.
	edgeToEdgeInteraction := OPRSDraggableControlPoints new.
	edgeToEdge addInteraction: edgeToEdgeInteraction.
	edgeToEdgeInteraction showHandles.
	self assert: edgeToEdgeInteraction anchorHandles size equals: 2.
	self assert: (edgeToEdgeInteraction anchorHandles collect: #endpoint as: Array) equals: #( #source #target ).
	edgeToEdgeInteraction remove
]
