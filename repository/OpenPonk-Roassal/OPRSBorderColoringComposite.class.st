"
Specialized composite Roassal shape designed to manage and synchronize border colors and paint transparency logic across multiple nested child shapes simultaneously.
"
Class {
	#name : 'OPRSBorderColoringComposite',
	#superclass : 'RSComposite',
	#instVars : [
		'shapesToUseBorderColor',
		'borderColoredShapesColorBlock'
	],
	#category : 'OpenPonk-Roassal-Markers',
	#package : 'OpenPonk-Roassal',
	#tag : 'Markers'
}

{ #category : 'border' }
OPRSBorderColoringComposite >> borderColor: aColor [

	self shapesToUsePaint do: [ :each | each borderColor: aColor ].
	self shapesToUseBorderColor do: [ :each | 
		each color: (borderColoredShapesColorBlock value: aColor) ]
]

{ #category : 'accessing' }
OPRSBorderColoringComposite >> color: aColor [

	| effectiveBorderColor |
	aColor ifNil: [ ^ super color: aColor ].
	self shapesToUsePaint do: [ :each | each color: aColor ].
	effectiveBorderColor := self effectiveBorderColor.
	self shapesToUseBorderColor do: [ :each | each color: (borderColoredShapesColorBlock value: effectiveBorderColor) ]
]

{ #category : 'accessing' }
OPRSBorderColoringComposite >> effectiveBorderColor [

	^ self shapesToUsePaint detect: [ :each | each hasBorder ] ifFound: [ :each | each borderColor ] ifNone: [ Color transparent ]
]

{ #category : 'initialization' }
OPRSBorderColoringComposite >> initialize [

	super initialize.
	shapesToUseBorderColor := IdentitySet new.
	self paintWhiteForTransparentBorder
]

{ #category : 'modifying' }
OPRSBorderColoringComposite >> keepPaintTransparencyFromBorder [

	borderColoredShapesColorBlock := #yourself
]

{ #category : 'accessing' }
OPRSBorderColoringComposite >> noPaint [

	super noPaint.
	self shapesToUsePaint do: [ :each | each noPaint ]
]

{ #category : 'accessing' }
OPRSBorderColoringComposite >> paint: aPaint [

	aPaint ifNil: [ ^ super paint: aPaint ].
	self shapesToUsePaint do: [ :each | each paint: aPaint ]
]

{ #category : 'modifying' }
OPRSBorderColoringComposite >> paintWhiteForTransparentBorder [

	borderColoredShapesColorBlock := [ :color | color mixed: color alpha with: OPRSTheme current surfaceColor ]
]

{ #category : 'removing' }
OPRSBorderColoringComposite >> removeShape: aShape [

	shapesToUseBorderColor remove: aShape ifAbsent: [ ].
	super removeShape: aShape
]

{ #category : 'accessing' }
OPRSBorderColoringComposite >> shapesToUseBorderColor [

	^ shapesToUseBorderColor
]

{ #category : 'accessing' }
OPRSBorderColoringComposite >> shapesToUsePaint [

	^ self shapes difference: self shapesToUseBorderColor
]

{ #category : 'modifying' }
OPRSBorderColoringComposite >> useBorderColorAsPaintFor: aShape [

	(self shapes includes: aShape) ifFalse: [ self add: aShape ].
	shapesToUseBorderColor add: aShape
]
