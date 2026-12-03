"
Unit tests for OPLabel. 
Verifies the default behaviors, properties, and constraints of basic text labels on the canvas.
"
Class {
	#name : 'OPLabelTest',
	#superclass : 'OPAbstractLabelTest',
	#category : 'OpenPonk-Core-Tests-DiagramElements',
	#package : 'OpenPonk-Core-Tests',
	#tag : 'DiagramElements'
}

{ #category : 'instance creation' }
OPLabelTest >> modelClass [

	^ Mock
]

{ #category : 'tests' }
OPLabelTest >> testEdgeLabelForwardsPointerEventsToOwnerWithoutForwardingDrag [

	| testCanvas sourceNode targetNode edge edgeLabel orphanLabel receivedEvents clickPosition hitShape |
	orphanLabel := OPTestEdgeLabel new.
	orphanLabel addPointerEventForwardingToOwner.

	testCanvas := RSCanvas new.
	testCanvas @ OPRSSelectableCanvas.
	sourceNode := OPTestBoundNode new
		              bounds: (OPNodeBounds withPosition: 0 @ 0 extent: 50 @ 50);
		              renderIn: testCanvas;
		              yourself.
	targetNode := OPTestBoundNode new
		              bounds: (OPNodeBounds withPosition: 200 @ 0 extent: 50 @ 50);
		              renderIn: testCanvas;
		              yourself.
	edge := OPTestEdge new
		        source: sourceNode;
		        target: targetNode;
		        renderIn: testCanvas;
		        yourself.
	edgeLabel := OPTestEdgeLabel in: edge.
	edgeLabel renderIn: testCanvas.

	receivedEvents := OrderedCollection new.
	{
		RSMouseEnter.
		RSMouseLeave.
		RSMouseClick.
		RSMouseDoubleClick.
		RSMouseDragStart.
		RSMouseDragging.
		RSMouseDragEnd } do: [ :eventClass |
			edge roassalShape
				when: eventClass
				do: [ :event |
						receivedEvents add: {
								event class.
								(event shape == edge roassalShape).
								event position } ]
				for: self ].

	clickPosition := edgeLabel roassalShape position copy.
	hitShape := testCanvas shapeWithAction: RSMouseClick forPositionInPixels: (testCanvas camera fromSpaceToPixel: clickPosition).
	self assert: hitShape identicalTo: edgeLabel roassalShape.

	edgeLabel roassalShape announce: (RSMouseEnter new
			 shape: edgeLabel roassalShape;
			 position: clickPosition;
			 canvas: testCanvas;
			 yourself).
	edgeLabel roassalShape announce: (RSMouseLeave new
			 shape: edgeLabel roassalShape;
			 position: clickPosition;
			 canvas: testCanvas;
			 yourself).
	edgeLabel roassalShape announce: (RSMouseLeftClick new
			 shape: edgeLabel roassalShape;
			 position: clickPosition;
			 canvas: testCanvas;
			 yourself).
	edgeLabel roassalShape announce: (RSMouseDoubleClick new
			 shape: edgeLabel roassalShape;
			 position: clickPosition;
			 canvas: testCanvas;
			 yourself).

	"Drag events must remain on the label itself and not be forwarded to the owning edge"
	edgeLabel roassalShape announce: (RSMouseDragStart new
			 shape: edgeLabel roassalShape;
			 position: clickPosition;
			 canvas: testCanvas;
			 yourself).
	edgeLabel roassalShape announce: (RSMouseDragging new
			 shape: edgeLabel roassalShape;
			 step: 5 @ 5;
			 position: clickPosition + (5 @ 5);
			 canvas: testCanvas;
			 yourself).
	edgeLabel roassalShape announce: (RSMouseDragEnd new
			 shape: edgeLabel roassalShape;
			 position: clickPosition + (5 @ 5);
			 canvas: testCanvas;
			 yourself).

	self assert: receivedEvents size equals: 4.
	self assert: (receivedEvents collect: #first as: Array) equals: {
			RSMouseEnter.
			RSMouseLeave.
			RSMouseLeftClick.
			RSMouseDoubleClick }.
	self
		assert: (receivedEvents allSatisfy: [ :each | each second ])
		description: 'Every forwarded pointer event must retarget shape to the owning edge'.
	self assert: receivedEvents third third equals: clickPosition
]

{ #category : 'tests' }
OPLabelTest >> testEdgeLabelRenderingAndAnchorSynchronization [
	| canvas sourceNode targetNode edge edgeLabel style |
	canvas := RSCanvas new.
	sourceNode := OPTestBoundNode new
		bounds: (OPNodeBounds withPosition: 0 @ 0 extent: 50 @ 50);
		renderIn: canvas;
		yourself.
	targetNode := OPTestBoundNode new
		bounds: (OPNodeBounds withPosition: 200 @ 0 extent: 50 @ 50);
		renderIn: canvas;
		yourself.
	edge := OPTestEdge new
		source: sourceNode;
		target: targetNode;
		renderIn: canvas;
		yourself.

	edgeLabel := OPTestEdgeLabel in: edge.
	self should: [ OPEdgeLabel new defaultMinDistance ] raise: SubclassResponsibility.
	self should: [ OPEdgeLabel new defaultAnchorConstraintPosition ] raise: SubclassResponsibility.

	edgeLabel updateRenderFromSelf.
	self deny: edgeLabel isRendered description: 'Unrendered edge label should ignore updateRenderFromSelf'.

	edgeLabel renderIn: canvas.
	self assert: edgeLabel isRendered description: 'Edge label should be rendered in canvas'.
	self assert: edgeLabel roassalShape text equals: 'edge-label'.
	self
		deny: (edgeLabel roassalShape propertyAt: OPRSAnchorConstraint)
		identicalTo: nil.

	edgeLabel roassalShape translateTo: 100 @ 20.
	edgeLabel updateFromRender.
	self assert: edgeLabel bounds position equals: 100 @ 20.

	edgeLabel updateRenderFromSelf.
	edgeLabel updateRenderFromModel.
	self assert: edgeLabel roassalShape text equals: 'edge-label'.

	style := OPOpenPonkShapeStyle new.
	style fontBold: true; fontItalic: true; fontStrikeThrough: true; fontUnderline: true; fontSize: 14; fontColor: Color red.
	edgeLabel localStyle: style.
	edgeLabel updateRenderFromStyles.
	self assert: edgeLabel fontSize equals: 14.
	self assert: edgeLabel fontColor equals: Color red.
	edgeLabel noText.
	self assert: edgeLabel text equals: ''.
	edgeLabel resetText.
	self assert: edgeLabel text equals: 'edge-label'
]

{ #category : 'tests' }
OPLabelTest >> testLabelStonInstVarNamesCanHaveControllerAndUnrenderedStyleUpdate [

	self assertCollection: OPLabel stonAllInstVarNames includesAll: #( #text ).
	self deny: shape canHaveController description: 'Labels must not have their own controller'.
	shape updateRenderFromStyles.
	self deny: shape isRendered description: 'Updating styles on an unrendered label must leave it unrendered'
]
