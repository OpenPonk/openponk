"
Lightweight test double exposing a configurable background color to test luminance-based UI theme detection without mutating the active global UI theme.
"
Class {
	#name : 'OPStubUITheme',
	#superclass : 'Object',
	#instVars : [
		'backgroundColor',
		'textColor'
	],
	#category : 'OpenPonk-Core-Tests-Theme',
	#package : 'OpenPonk-Core-Tests',
	#tag : 'Theme'
}

{ #category : 'instance creation' }
OPStubUITheme class >> backgroundColor: aColor [

	^ self new
		  backgroundColor: aColor;
		  yourself
]

{ #category : 'instance creation' }
OPStubUITheme class >> backgroundColor: aBackgroundColor textColor: aTextColor [

	^ (self backgroundColor: aBackgroundColor)
		  textColor: aTextColor;
		  yourself
]

{ #category : 'accessing' }
OPStubUITheme >> backgroundColor [

	^ backgroundColor
]

{ #category : 'accessing' }
OPStubUITheme >> backgroundColor: aColor [

	backgroundColor := aColor
]

{ #category : 'accessing' }
OPStubUITheme >> textColor [

	^ textColor ifNil: [
			  (OPDiagramTheme isDarkUITheme: self)
				  ifTrue: [ Color white ]
				  ifFalse: [ Color black ] ]
]

{ #category : 'accessing' }
OPStubUITheme >> textColor: aColor [

	textColor := aColor
]
