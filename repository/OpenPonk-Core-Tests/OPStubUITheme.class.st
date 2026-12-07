"
Lightweight test double exposing a configurable background color to test luminance-based UI theme detection without mutating the active global UI theme.
"
Class {
	#name : 'OPStubUITheme',
	#superclass : 'Object',
	#instVars : [
		'backgroundColor'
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

{ #category : 'accessing' }
OPStubUITheme >> backgroundColor [

	^ backgroundColor
]

{ #category : 'accessing' }
OPStubUITheme >> backgroundColor: aColor [

	backgroundColor := aColor
]
