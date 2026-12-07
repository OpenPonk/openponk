"
Null Object proxy acting as an empty or transparent Roassal shape, absorbing configuration messages without rendering anything on the canvas.
"
Class {
	#name : 'OPRSEmptyShapeProxy',
	#superclass : 'Object',
	#instVars : [
		'shape'
	],
	#category : 'OpenPonk-Roassal-Markers',
	#package : 'OpenPonk-Roassal',
	#tag : 'Markers'
}

{ #category : 'accessing' }
OPRSEmptyShapeProxy >> color: aColor [

	shape color: OPRSTheme current surfaceColor.
	shape borderColor: aColor
]

{ #category : 'reflective operations' }
OPRSEmptyShapeProxy >> doesNotUnderstand: aMessage [
	^ shape perform: aMessage selector withArguments: aMessage arguments
]

{ #category : 'accessing' }
OPRSEmptyShapeProxy >> paint: aPaint [

	aPaint isColor ifFalse: [ ^ self ].
	shape color: OPRSTheme current surfaceColor.
	shape borderColor: aPaint
]

{ #category : 'accessing' }
OPRSEmptyShapeProxy >> shape: aShape [

	shape := aShape
]
