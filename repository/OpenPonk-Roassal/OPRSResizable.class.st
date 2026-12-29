"
Interaction decorating shapes with resize handles. Tracks resize gestures and keeps handles synchronized with external extent changes.
"
Class {
	#name : 'OPRSResizable',
	#superclass : 'RSTransformable',
	#instVars : [
		'shape',
		'handles',
		'isInteractivelyResizing',
		'initialExtent',
		'initialPosition',
		'isAspectRatioLocked',
		'initialBounds',
		'virtualHandlePosition'
	],
	#category : 'OpenPonk-Roassal-Interactions',
	#package : 'OpenPonk-Roassal',
	#tag : 'Interactions'
}

{ #category : 'private' }
OPRSResizable >> aspectRatioConstrainedRectangleForHandle: aHandleKey handlePosition: aPosition referenceBounds: referenceBounds fallbackRectangle: fallbackRectangle [

	| referenceExtent aspectRatio |
	referenceExtent := referenceBounds extent.
	(referenceExtent x <= 0 or: [ referenceExtent y <= 0 ]) ifTrue: [ ^ fallbackRectangle ].
	aspectRatio := referenceExtent x / referenceExtent y.
	aHandleKey = #rightCenter ifTrue: [
			^ self
				  horizontalEdgeConstrainedRectangleFromAnchorX: referenceBounds left
				  toX: aPosition x
				  centerY: referenceBounds floatCenter y
				  aspectRatio: aspectRatio ].
	aHandleKey = #leftCenter ifTrue: [
			^ self
				  horizontalEdgeConstrainedRectangleFromAnchorX: referenceBounds right
				  toX: aPosition x
				  centerY: referenceBounds floatCenter y
				  aspectRatio: aspectRatio ].
	aHandleKey = #bottomCenter ifTrue: [
			^ self
				  verticalEdgeConstrainedRectangleFromAnchorY: referenceBounds top
				  toY: aPosition y
				  centerX: referenceBounds floatCenter x
				  aspectRatio: aspectRatio ].
	aHandleKey = #topCenter ifTrue: [
			^ self
				  verticalEdgeConstrainedRectangleFromAnchorY: referenceBounds bottom
				  toY: aPosition y
				  centerX: referenceBounds floatCenter x
				  aspectRatio: aspectRatio ].
	^ self cornerConstrainedRectangleForHandle: aHandleKey handlePosition: aPosition referenceBounds: referenceBounds
]

{ #category : 'accessing - shapes' }
OPRSResizable >> boxShape [

	^ super boxShape
		  borderColor: OPRSTheme current selectionColor translucent;
		  yourself
]

{ #category : 'hooks' }
OPRSResizable >> connectWithCanvas [

	| interaction |
	interaction := shape canvas
		               propertyAt: OPRSSelectableCanvas
		               ifAbsent: [
			               shape announcer
				               when: RSMouseLeftClick
				               send: #showHandles:
				               to: self.
			               ^ self ].
	interaction
		when: OPRSSelectionEndEvent
		do: [ :event |
			(event selectedShapes includes: shape)
				ifTrue: [ self showHandles: event ]
				ifFalse: [ self removeHandles: event ] ]
		for: self
]

{ #category : 'private' }
OPRSResizable >> cornerConstrainedRectangleForHandle: aHandleKey handlePosition: aPosition referenceBounds: referenceBounds [

	| referenceExtent anchor directionSign delta scaleX scaleY minScale scale constrainedExtent otherCorner |
	referenceExtent := referenceBounds extent.
	anchor := self oppositeCornerForHandle: aHandleKey in: referenceBounds.
	directionSign := self directionSignForHandle: aHandleKey.
	delta := aPosition - anchor.
	scaleX := delta x * directionSign x / referenceExtent x.
	scaleY := delta y * directionSign y / referenceExtent y.
	minScale := 10.0 / (referenceExtent x min: referenceExtent y) min: 1.0.
	scale := (scaleX max: scaleY) max: minScale.
	constrainedExtent := referenceExtent * scale.
	otherCorner := anchor + (constrainedExtent x * directionSign x @ (constrainedExtent y * directionSign y)).
	^ (anchor min: otherCorner) corner: (anchor max: otherCorner)
]

{ #category : 'accessing - shapes' }
OPRSResizable >> createHandleFor: association [

	| handle |
	handle := RSEllipse new
		          size: 14;
		          model: association;
		          color: OPRSTheme current handleFillColor;
		          border: (RSBorder new
				           width: 2;
				           color: OPRSTheme current handleBorderColor;
				           yourself);
		          yourself.
	handle
		when: RSMouseEnter send: #showCursor: to: self;
		when: RSMouseLeave send: #removeCursor to: self;
		when: RSMouseDragStart send: #handleDragStarted: to: self;
		when: RSMouseDragging send: #handleDragging: to: self;
		when: RSMouseDragEnd send: #handleDragEnded: to: self;
		when: RSPositionChangedEvent send: #updateCurrentShape: to: self.
	^ handle
]

{ #category : 'private' }
OPRSResizable >> directionSignForHandle: aHandleKey [

	aHandleKey = #bottomRight ifTrue: [ ^ 1 @ 1 ].
	aHandleKey = #topLeft ifTrue: [ ^ -1 @ -1 ].
	aHandleKey = #topRight ifTrue: [ ^ 1 @ -1 ].
	^ -1 @ 1
]

{ #category : 'event handling' }
OPRSResizable >> handleDragEnded: anEvent [

	| currentExtent currentPos hasChanged targetCanvas resizedEvent |
	isInteractivelyResizing := false.
	isAspectRatioLocked := false.
	initialBounds := nil.
	virtualHandlePosition := nil.
	shape ifNil: [ currentShape ifNotNil: [ :foundShape | shape := foundShape ] ].
	shape ifNil: [ ^ self ].
	currentExtent := shape extent copy.
	currentPos := shape position copy.
	hasChanged := initialExtent isNotNil and: [
		              initialPosition isNotNil and: [ initialExtent ~= currentExtent or: [ initialPosition ~= currentPos ] ] ].
	hasChanged ifTrue: [
			resizedEvent := OPRSShapeResizedEvent new
				                shape: shape;
				                oldExtent: initialExtent;
				                newExtent: currentExtent;
				                oldPosition: initialPosition;
				                newPosition: currentPos;
				                yourself.
			targetCanvas := (anEvent ifNotNil: [ anEvent canvas ]) ifNil: [ shape canvas ].
			targetCanvas ifNotNil: [ :activeCanvas | activeCanvas announce: resizedEvent ] ].
	initialExtent := nil.
	initialPosition := nil
]

{ #category : 'events' }
OPRSResizable >> handleDragStarted: evt [

	isInteractivelyResizing := true.
	isAspectRatioLocked := (evt isKindOf: RSUserInputEvent) and: [ evt shiftKeyPressed ].
	virtualHandlePosition := nil.
	shape ifNil: [ currentShape ifNotNil: [ :cs | shape := cs ] ].
	shape ifNotNil: [
			initialExtent := shape extent copy.
			initialPosition := shape position copy.
			initialBounds := shape encompassingRectangle copy ]
]

{ #category : 'events' }
OPRSResizable >> handleDragging: anEvent [

	| wasLocked stepDelta |
	wasLocked := self isAspectRatioLocked.
	isAspectRatioLocked := (anEvent isKindOf: RSUserInputEvent) and: [ anEvent shiftKeyPressed ].
	stepDelta := anEvent camera distanceFromPixelToSpace: anEvent step.
	virtualHandlePosition := (virtualHandlePosition ifNil: [ anEvent shape position copy ]) + stepDelta.
	(stepDelta isZero not or: [ wasLocked ~= isAspectRatioLocked ]) ifTrue: [ self updateCurrentShape: anEvent ].
	anEvent signalUpdate
]

{ #category : 'accessing' }
OPRSResizable >> handles [
	^ handles
]

{ #category : 'private' }
OPRSResizable >> horizontalEdgeConstrainedRectangleFromAnchorX: anchorX toX: targetX centerY: centerY aspectRatio: aspectRatio [

	| newWidth newHeight halfHeight |
	newWidth := (targetX - anchorX) abs.
	newHeight := newWidth / aspectRatio.
	halfHeight := newHeight / 2.0.
	^ (anchorX min: targetX) @ (centerY - halfHeight) corner: (anchorX max: targetX) @ (centerY + halfHeight)
]

{ #category : 'testing' }
OPRSResizable >> isAspectRatioLocked [

	^ isAspectRatioLocked ifNil: [ isAspectRatioLocked := false ]
]

{ #category : 'testing' }
OPRSResizable >> isInteractivelyResizing [
	^ isInteractivelyResizing ifNil: [ isInteractivelyResizing := false ]
]

{ #category : 'hooks' }
OPRSResizable >> onShape: aShape [
	aShape isNode ifFalse: [ ^ self ].
	shape := aShape.
	currentShape := aShape.
	shape propertyAt: self class put: self.
	shape isInACanvas
		ifTrue: [ self connectWithCanvas ]
		ifFalse: [
			shape
				when: RSShapeAddedEvent
				do: [ self connectWithCanvas ]
				for: self ].
	shape
		when: RSMouseDragStart send: #disableHandles: to: self;
		when: RSMouseDragEnd send: #enableHandles: to: self;
		when: OPRSDragFromSelectionStart send: #disableHandles: to: self;
		when: OPRSDragFromSelectionEnd send: #enableHandles: to: self.
	shape
		when: RSExtentChangedEvent send: #relocateHandles to: self;
		when: RSPositionChangedEvent send: #relocateHandles to: self.
	shape
		when: RSShapeRemovedEvent
		do: [ :evt |
			shape announcer unsubscribe: self.
			shape removePropertyAt: self class ifAbsent: [  ].
			shape removePropertyAt: self key ifAbsent: [  ].
			self removeHandles: evt ]
		for: self
]

{ #category : 'private' }
OPRSResizable >> oppositeCornerForHandle: aHandleKey in: aRectangle [

	aHandleKey = #bottomRight ifTrue: [ ^ aRectangle topLeft ].
	aHandleKey = #topLeft ifTrue: [ ^ aRectangle bottomRight ].
	aHandleKey = #topRight ifTrue: [ ^ aRectangle bottomLeft ].
	^ aRectangle topRight
]

{ #category : 'private' }
OPRSResizable >> registerCanvasEventsIfNecessary: evt [

	(evt canvas hasProperty: OPRSSelectableCanvas) ifTrue: [ ^ self ].
	^ super registerCanvasEventsIfNecessary: evt
]

{ #category : 'update' }
OPRSResizable >> relocateHandles [
	self isInteractivelyResizing ifTrue: [ ^ self ].
	handles ifNil: [ ^ self ].
	self updateHandles: nil
]

{ #category : 'public' }
OPRSResizable >> removeHandles: anEvent [
	| canvas |
	canvas := anEvent
		ifNotNil: [ :theEvent | theEvent canvas ]
		ifNil: [ shape ifNotNil: [ shape canvas ] ].
	shape ifNotNil: [ shape removePropertyAt: self key ifAbsent: [ ] ].
	currentShape ifNotNil: [ currentShape removePropertyAt: self key ifAbsent: [ ] ].
	handles ifNil: [ ^ self ].
	handles do: #remove.
	handles := nil.
	canvas ifNotNil: [ :theCanvas | theCanvas signalUpdate ]
]

{ #category : 'private' }
OPRSResizable >> saveCurrentShapeState [
	"do nothing"
]

{ #category : 'private' }
OPRSResizable >> saveHandles: newHandles evt: evt [

	handles := newHandles
]

{ #category : 'public' }
OPRSResizable >> showHandles: evt [

	| parent |
	self removeHandles: evt.
	self registerCanvasEventsIfNecessary: evt.
	shape propertyAt: self key put: #enable.
	self createHandlesFor: shape.

	parent := shape parent.
	parent addAll: handles.
	evt signalUpdate
]

{ #category : 'updating' }
OPRSResizable >> updateColorsFromTheme [

	handles ifNil: [ ^ self ].
	handles first borderColor: OPRSTheme current selectionColor translucent.
	handles allButFirst do: [ :eachHandle |
			eachHandle
				color: OPRSTheme current handleFillColor;
				borderColor: OPRSTheme current handleBorderColor ].
	shape ifNotNil: [ :targetShape | targetShape signalUpdate ]
]

{ #category : 'update' }
OPRSResizable >> updateCurrentShape: anEvent [

	| handle referenceBounds effectivePosition newRectangle normalizedRectangle |
	currentShape ifNil: [ ^ self ].
	(anEvent isKindOf: RSUserInputEvent) ifTrue: [ isAspectRatioLocked := anEvent shiftKeyPressed ].
	handle := anEvent shape.
	referenceBounds := initialBounds ifNil: [ currentShape encompassingRectangle ].
	effectivePosition := virtualHandlePosition ifNil: [ handle position ].
	newRectangle := self perform: (handle model key , ':rectangle:') asSymbol withArguments: {
			                effectivePosition.
			                referenceBounds }.

	normalizedRectangle := (newRectangle key min: newRectangle value) corner: (newRectangle key max: newRectangle value).
	self isAspectRatioLocked ifTrue: [
			normalizedRectangle := self
				                       aspectRatioConstrainedRectangleForHandle: handle model key
				                       handlePosition: effectivePosition
				                       referenceBounds: referenceBounds
				                       fallbackRectangle: normalizedRectangle ].

	currentShape extent: normalizedRectangle extent.
	currentShape translateTo: normalizedRectangle floatCenter.

	self updateHandles: anEvent.
	anEvent signalUpdate
]

{ #category : 'update' }
OPRSResizable >> updateHandles: anEvent [
	| canvas rect baseHandle handleCircles pointPositions transformationMatrix halfExtent |
	currentShape ifNil: [ currentShape := shape ].
	currentShape ifNil: [ ^ self ].
	handles ifNil: [ ^ self ].
	handles size < 2 ifTrue: [ ^ self ].
	canvas := anEvent ifNotNil: [ :event | event canvas ] ifNil: [ currentShape canvas ].
	halfExtent := currentShape extent asFloatPoint / 2.0.
	rect := Rectangle origin: halfExtent negated corner: halfExtent.
	baseHandle := handles first.
	handleCircles := handles copyFrom: 2 to: handles size.
	pointPositions := Array new: handleCircles size.
	transformationMatrix := currentShape matrix.
	handleCircles doWithIndex: [ :eachHandle :index |
		| handlePosition |
		handlePosition := transformationMatrix transform: (eachHandle model key value: rect).
		eachHandle position: handlePosition.
		pointPositions at: index put: handlePosition ].
	baseHandle points: pointPositions.
	baseHandle resetBBox.
	canvas ifNotNil: [ :theCanvas | theCanvas signalUpdate ]
]

{ #category : 'private' }
OPRSResizable >> verticalEdgeConstrainedRectangleFromAnchorY: anchorY toY: targetY centerX: centerX aspectRatio: aspectRatio [

	| newHeight newWidth halfWidth |
	newHeight := (targetY - anchorY) abs.
	newWidth := newHeight * aspectRatio.
	halfWidth := newWidth / 2.0.
	^ centerX - halfWidth @ (anchorY min: targetY) corner: centerX + halfWidth @ (anchorY max: targetY)
]
