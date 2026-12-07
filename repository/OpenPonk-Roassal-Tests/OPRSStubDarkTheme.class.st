"
Deterministic dark-palette test double for verifying Roassal overlay, marker, and handle theme adaptation without depending on OpenPonk-Core.
"
Class {
	#name : 'OPRSStubDarkTheme',
	#superclass : 'OPRSTheme',
	#category : 'OpenPonk-Roassal-Tests-Theme',
	#package : 'OpenPonk-Roassal-Tests',
	#tag : 'Theme'
}

{ #category : 'colors' }
OPRSStubDarkTheme >> acceptColor [

	^ Color fromHexString: '4ADE80'
]

{ #category : 'colors' }
OPRSStubDarkTheme >> adornmentBackgroundColor [

	^ Color fromHexString: '303030'
]

{ #category : 'colors' }
OPRSStubDarkTheme >> adornmentBorderColor [

	^ Color fromHexString: '6E6E6E'
]

{ #category : 'colors' }
OPRSStubDarkTheme >> alignmentLineColor [

	^ (Color fromHexString: 'FFB347') alpha: 0.85
]

{ #category : 'colors' }
OPRSStubDarkTheme >> anchorHandleBorderColor [

	^ Color fromHexString: 'FFA94D'
]

{ #category : 'colors' }
OPRSStubDarkTheme >> denyColor [

	^ Color fromHexString: 'FF6B6B'
]

{ #category : 'colors' }
OPRSStubDarkTheme >> handleBorderColor [

	^ Color fromHexString: '4DA3FF'
]

{ #category : 'colors' }
OPRSStubDarkTheme >> handleFillColor [

	^ Color fromHexString: '262626'
]

{ #category : 'colors' }
OPRSStubDarkTheme >> inkColor [

	^ Color fromHexString: 'DCDCDC'
]

{ #category : 'colors' }
OPRSStubDarkTheme >> mutedInkColor [

	^ Color fromHexString: '8E8E8E'
]

{ #category : 'colors' }
OPRSStubDarkTheme >> selectionBoxColor [

	^ (Color fromHexString: '4DA3FF') alpha: 0.22
]

{ #category : 'colors' }
OPRSStubDarkTheme >> selectionColor [

	^ Color fromHexString: '4DA3FF'
]

{ #category : 'colors' }
OPRSStubDarkTheme >> surfaceColor [

	^ Color fromHexString: '262626'
]
