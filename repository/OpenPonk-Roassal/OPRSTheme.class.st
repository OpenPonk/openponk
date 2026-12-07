"
Color provider hook for Roassal canvas overlays, markers, handles, adornments, feedback, and anchor guidelines. Supplies light-mode defaults standalone and delegates to a registered higher-level diagram theme provider when configured.
"
Class {
	#name : 'OPRSTheme',
	#superclass : 'Object',
	#classInstVars : [
		'providerBlock',
		'defaultInstance'
	],
	#category : 'OpenPonk-Roassal-Theme',
	#package : 'OpenPonk-Roassal',
	#tag : 'Theme'
}

{ #category : 'accessing' }
OPRSTheme class >> current [

	OPRSCurrentTheme value ifNotNil: [ :override | ^ override ].
	^ providerBlock ifNotNil: [ :block | block value ] ifNil: [ self default ]
]

{ #category : 'accessing' }
OPRSTheme class >> default [

	^ defaultInstance ifNil: [ defaultInstance := self new ]
]

{ #category : 'accessing' }
OPRSTheme class >> providerBlock [

	^ providerBlock
]

{ #category : 'accessing' }
OPRSTheme class >> providerBlock: aBlockOrNil [

	providerBlock := aBlockOrNil
]

{ #category : 'initialization' }
OPRSTheme class >> resetProvider [

	providerBlock := nil
]

{ #category : 'accessing' }
OPRSTheme class >> use: aTheme during: aBlock [

	^ OPRSCurrentTheme value: aTheme during: aBlock
]

{ #category : 'colors' }
OPRSTheme >> acceptColor [

	^ Color green
]

{ #category : 'colors' }
OPRSTheme >> adornmentBackgroundColor [

	^ Color white
]

{ #category : 'colors' }
OPRSTheme >> adornmentBorderColor [

	^ Color lightGray
]

{ #category : 'colors' }
OPRSTheme >> alignmentLineColor [

	^ Color lightOrange alpha: 0.8
]

{ #category : 'colors' }
OPRSTheme >> anchorHandleBorderColor [

	^ Color orange
]

{ #category : 'colors' }
OPRSTheme >> denyColor [

	^ Color red
]

{ #category : 'colors' }
OPRSTheme >> handleBorderColor [

	^ Color blue
]

{ #category : 'colors' }
OPRSTheme >> handleFillColor [

	^ Color white
]

{ #category : 'colors' }
OPRSTheme >> inkColor [

	^ Color black
]

{ #category : 'colors' }
OPRSTheme >> mutedInkColor [

	^ Color gray slightlyDarker
]

{ #category : 'colors' }
OPRSTheme >> selectionBoxColor [

	^ Color black alpha: 0.2
]

{ #category : 'colors' }
OPRSTheme >> selectionColor [

	^ Color blue
]

{ #category : 'colors' }
OPRSTheme >> surfaceColor [

	^ Color white
]
