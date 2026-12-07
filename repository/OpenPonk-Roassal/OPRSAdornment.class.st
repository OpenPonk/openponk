"
Represents a visual adornment (such as an icon or button) attached to a Roassal shape, providing contextual actions or feedback when clicked.
"
Class {
	#name : 'OPRSAdornment',
	#superclass : 'Object',
	#instVars : [
		'action',
		'icon',
		'shape',
		'padding'
	],
	#category : 'OpenPonk-Roassal-Interactions',
	#package : 'OpenPonk-Roassal',
	#tag : 'Interactions'
}

{ #category : 'instance creation' }
OPRSAdornment class >> withIconForm: aForm action: aBlock [

	^ self new
		  iconForm: aForm;
		  action: aBlock;
		  yourself
]

{ #category : 'instance creation' }
OPRSAdornment class >> withIconShape: aShape action: aBlock [

	^ self new
		  iconShape: aShape;
		  action: aBlock;
		  yourself
]

{ #category : 'accessing' }
OPRSAdornment >> action [

	^ action ifNil: [ [ "do nothing" ] ]
]

{ #category : 'accessing' }
OPRSAdornment >> action: anObject [

	action := anObject
]

{ #category : 'accessing' }
OPRSAdornment >> icon [

	icon ifNil: [ self iconName: #smallDoIt ].
	^ icon
]

{ #category : 'accessing' }
OPRSAdornment >> iconForm: aForm [

	self iconShape: (RSBitmap new
			 form: aForm;
			 yourself)
]

{ #category : 'accessing' }
OPRSAdornment >> iconName: aSymbol [

	self iconForm: (self iconNamed: aSymbol)
]

{ #category : 'accessing' }
OPRSAdornment >> iconShape: aShape [

	icon := aShape copy
]

{ #category : 'initialization' }
OPRSAdornment >> initialize [

	super initialize.
	self padding: 2
]

{ #category : 'accessing' }
OPRSAdornment >> padding: aNumber [

	padding := aNumber
]

{ #category : 'removing' }
OPRSAdornment >> remove [

	self shape remove
]

{ #category : 'accessing' }
OPRSAdornment >> shape [

	shape ifNotNil: [ ^ shape ].

	shape := RSBox new.
	shape extent: self icon extent + (padding * 2).
	self updateColorsFromTheme.

	shape when: RSMouseLeftClick do: self action for: self action receiver.

	RSLocation new stick: self icon on: shape.
	shape when: RSShapeAddedEvent do: [ :event | event canvas add: self icon ] for: self.
	shape when: RSShapeRemovedEvent do: [ :event | self icon remove ] for: self.

	^ shape
]

{ #category : 'displaying' }
OPRSAdornment >> showOnShape: anOriginalShape horizontal: aHorizontalLocation vertical: aVerticalLocation offset: offset [

	| updateBlock |
	self icon model: anOriginalShape.
	self shape model: anOriginalShape.
	self updateColorsFromTheme.
	updateBlock := [
		               aVerticalLocation
			               offset: 0 @ offset y;
			               move: self shape on: anOriginalShape.
		               aHorizontalLocation
			               offset: offset x @ (shape position y - anOriginalShape position y);
			               move: self shape on: anOriginalShape ].
	anOriginalShape
		when: RSPositionChangedEvent do: updateBlock for: self;
		when: RSExtentChangedEvent do: updateBlock for: self.
	updateBlock value.

	anOriginalShape when: RSShapeRemovedEvent do: [ self remove ] for: self.
	self shape when: RSShapeRemovedEvent do: [ anOriginalShape announcer unsubscribe: self ] for: self.
	anOriginalShape canvas add: self shape
]

{ #category : 'updating' }
OPRSAdornment >> updateColorsFromTheme [

	shape ifNil: [ ^ self ].
	shape
		color: OPRSTheme current adornmentBackgroundColor;
		borderColor: OPRSTheme current adornmentBorderColor;
		signalUpdate
]
