"
Layout constraint used to anchor a shape (like a label) relative to a specific point or segment along a line or path (such as an edge).
"
Class {
	#name : 'OPRSAnchorConstraint',
	#superclass : 'RSObject',
	#instVars : [
		'minDistanceToLine',
		'distanceToLine',
		'anchorShape',
		'guideLine',
		'shape',
		'line',
		'positionReference',
		'alwaysShowGuideLine'
	],
	#category : 'OpenPonk-Roassal-AnchorConstraint',
	#package : 'OpenPonk-Roassal',
	#tag : 'AnchorConstraint'
}

{ #category : 'building' }
OPRSAnchorConstraint >> addAnchorAndGuideLine [

	self anchorShape isInACanvas ifTrue: [ ^ self ].
	shape canvas add: self anchorShape.
	self guideLine
		from: shape;
		to: (positionReference guideLineTargetFor: self).
	self updateGuideLineColor.
	shape canvas add: self guideLine.
	self moveShape.
	shape signalUpdate
]

{ #category : 'actions' }
OPRSAnchorConstraint >> alwaysShowGuideLine [

	alwaysShowGuideLine := true.
	self updateGuideLineColor
]

{ #category : 'building' }
OPRSAnchorConstraint >> anchorShape [

	anchorShape ifNotNil: [ ^ anchorShape ].
	anchorShape := RSBox new.
	anchorShape
		size: 0;
		color: Color transparent.
	^ anchorShape
]

{ #category : 'accessing' }
OPRSAnchorConstraint >> anchorState [
	^ { self balance . self distanceToLine }
]

{ #category : 'accessing' }
OPRSAnchorConstraint >> balance [
	"Answer the balance of the position reference, or nil if not applicable."
	^ (positionReference respondsTo: #balance)
		ifTrue: [ positionReference balance ]
		ifFalse: [ nil ]
]

{ #category : 'accessing' }
OPRSAnchorConstraint >> balance: aNumber [

	positionReference := OPRSAnchorConstraintBalanceReference new
		            balance: aNumber;
		            yourself
]

{ #category : 'public - lines' }
OPRSAnchorConstraint >> build [
	shape ifNotNil: [ shape propertyAt: self class put: self ].
	(shape isNil or: [ line isNil ]) ifTrue: [ ^ self ].
	shape when: RSShapeRemovedEvent do: [ self remove ] for: self.
	line when: RSShapeRemovedEvent do: [ self remove ] for: self.
	line from ifNotNil: [ :fromShape |
		fromShape when: RSPositionChangedEvent do: [ self moveShape ] for: self.
		fromShape when: RSExtentChangedEvent do: [ self moveShape ] for: self ].
	line to ifNotNil: [ :toShape |
		toShape when: RSPositionChangedEvent do: [ self moveShape ] for: self.
		toShape when: RSExtentChangedEvent do: [ self moveShape ] for: self ].
	line when: OPRSDraggedControlPointsEvent do: [ self moveShape ] for: self.
	line when: RSPositionChangedEvent do: [ self moveShape ] for: self.
	shape when: RSExtentChangedEvent do: [ self moveShape ] for: self.
	shape when: RSMouseDragging do: [ self saveShapePosition ] for: self.
	alwaysShowGuideLine
		ifTrue: [
			shape isInACanvas
				ifTrue: [ self addAnchorAndGuideLine ]
				ifFalse: [
					shape when: RSShapeAddedEvent do: [ self addAnchorAndGuideLine ] for: self ] ]
		ifFalse: [
			shape when: RSMouseLeftDragStart do: [ self addAnchorAndGuideLine ] for: self.
			shape when: RSMouseDragEnd do: [ self removeAnchorAndGuideLine ] for: self ]
]

{ #category : 'accessing' }
OPRSAnchorConstraint >> createUpdater [

	^ OPRSAnchorConstraintUpdater new
		  line: line;
		  shape: shape;
		  anchorShape: anchorShape;
		  positionReference: positionReference;
		  distanceToLine: distanceToLine;
		  minDistanceToLine: minDistanceToLine;
		  yourself
]

{ #category : 'accessing' }
OPRSAnchorConstraint >> distanceToLine [
	^ distanceToLine
]

{ #category : 'accessing' }
OPRSAnchorConstraint >> distanceToLine: aNumber [
	"Current distance to line"

	distanceToLine := aNumber
]

{ #category : 'building' }
OPRSAnchorConstraint >> guideLine [

	guideLine ifNotNil: [ ^ guideLine ].
	guideLine := RSLine new.
	guideLine withBorderAttachPoint.
	^ guideLine
]

{ #category : 'initialization' }
OPRSAnchorConstraint >> initialize [

	super initialize.
	self useGuideLine.
	alwaysShowGuideLine := false.
	minDistanceToLine := 0.
	distanceToLine := 0
]

{ #category : 'accessing' }
OPRSAnchorConstraint >> line [
	^ line
]

{ #category : 'accessing' }
OPRSAnchorConstraint >> minDistanceToLine [
	^ minDistanceToLine
]

{ #category : 'accessing' }
OPRSAnchorConstraint >> minDistanceToLine: aNumber [
	"Attempted distance from line to the right from the line looking from start to end. Positive number means to the right, negative to the left"

	minDistanceToLine := aNumber.
	self distanceToLine: (distanceToLine abs < aNumber abs
			 ifTrue: [ aNumber ]
			 ifFalse: [ distanceToLine ])
]

{ #category : 'updating' }
OPRSAnchorConstraint >> moveShape [
	self createUpdater update
]

{ #category : 'actions' }
OPRSAnchorConstraint >> noGuideLine [

	self guideLine color: Color transparent
]

{ #category : 'accessing' }
OPRSAnchorConstraint >> positionFromEnd: aNumber [

	positionReference := OPRSAnchorConstraintEndDistanceReference new
		           distance: aNumber;
		           yourself
]

{ #category : 'accessing' }
OPRSAnchorConstraint >> positionFromStart: aNumber [

	positionReference := OPRSAnchorConstraintStartDistanceReference new
		           distance: aNumber;
		           yourself
]

{ #category : 'accessing' }
OPRSAnchorConstraint >> positionReference: anAnchorConstraintReference [

	positionReference := anAnchorConstraintReference
]

{ #category : 'building' }
OPRSAnchorConstraint >> remove [

	shape ifNotNil: [ shape announcer unsubscribe: self ].
	line ifNotNil: [
			line announcer unsubscribe: self.
			line from ifNotNil: [ :fromShape | fromShape announcer unsubscribe: self ].
			line to ifNotNil: [ :toShape | toShape announcer unsubscribe: self ] ].
	self removeAnchorAndGuideLine
]

{ #category : 'building' }
OPRSAnchorConstraint >> removeAnchorAndGuideLine [

	anchorShape ifNotNil: [ anchorShape remove ].
	guideLine ifNotNil: [ guideLine remove ].
	shape ifNotNil: [ shape signalUpdate ]
]

{ #category : 'updating' }
OPRSAnchorConstraint >> saveShapePosition [

	positionReference saveShapePositionIn: self.
	self createUpdater moveAnchor
]

{ #category : 'accessing' }
OPRSAnchorConstraint >> shape [
	^ shape
]

{ #category : 'building' }
OPRSAnchorConstraint >> stick: aShape on: aLine [

	shape := aShape.
	line := aLine.
	self build
]

{ #category : 'updating' }
OPRSAnchorConstraint >> updateGuideLineColor [

	self guideLine color isTransparent ifTrue: [ ^ self ].
	self guideLine
		color: (alwaysShowGuideLine
				 ifTrue: [ OPRSTheme current inkColor ]
				 ifFalse: [ OPRSTheme current mutedInkColor ]);
		signalUpdate
]

{ #category : 'actions' }
OPRSAnchorConstraint >> useGuideLine [

	self guideLine color: OPRSTheme current mutedInkColor
]
