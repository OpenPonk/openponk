"
Dark diagram theme deriving surface tones from a dark canvas background and adapting arbitrary fill, stroke, and font colors in HSL space to preserve hue identity while maintaining WCAG contrast.
"
Class {
	#name : 'OPDarkDiagramTheme',
	#superclass : 'OPDiagramTheme',
	#instVars : [
		'canvasColor'
	],
	#category : 'OpenPonk-Core-Theme',
	#package : 'OpenPonk-Core',
	#tag : 'Theme'
}

{ #category : 'instance creation' }
OPDarkDiagramTheme class >> canvasColor: aColor [

	^ self new
		  canvasColor: aColor;
		  yourself
]

{ #category : 'instance creation' }
OPDarkDiagramTheme class >> defaultCanvasColor [

	^ Color fromHexString: '1E1E1E'
]

{ #category : 'instance creation' }
OPDarkDiagramTheme class >> forUITheme: aUITheme [

	| backgroundColor lightness clampedLightness |
	backgroundColor := aUITheme backgroundColor.
	lightness := backgroundColor lightness.
	clampedLightness := (lightness max: 0.08) min: 0.18.
	lightness = clampedLightness ifTrue: [ ^ self canvasColor: backgroundColor ].
	^ self canvasColor: (Color h: backgroundColor hue s: backgroundColor hslSaturation l: clampedLightness)
]

{ #category : 'colors - interaction' }
OPDarkDiagramTheme >> acceptColor [

	^ Color fromHexString: '4ADE80'
]

{ #category : 'private' }
OPDarkDiagramTheme >> adaptAchromaticFillColor: aColor [

	| lightness invertedLightness targetLightness |
	lightness := aColor lightness.
	lightness >= 0.98 ifTrue: [ ^ self surfaceColor alpha: aColor alpha ].
	invertedLightness := 1.0 - lightness.
	targetLightness := lightness >= 0.5
		                   ifTrue: [ 0.17 + (invertedLightness * 0.34) ]
		                   ifFalse: [ (lightness max: 0.12) min: 0.34 ].
	^ Color
		  h: 0
		  s: 0
		  l: targetLightness
		  alpha: aColor alpha
]

{ #category : 'private' }
OPDarkDiagramTheme >> adaptChromaticFillColor: aColor [

	| hue targetSaturation lightness invertedLightness targetLightness adapted |
	hue := aColor hue.
	targetSaturation := aColor hslSaturation min: 0.55.
	lightness := aColor lightness.
	invertedLightness := 1.0 - lightness.
	targetLightness := lightness > 0.35
		                   ifTrue: [ 0.21 + (invertedLightness * 0.12) ]
		                   ifFalse: [ lightness max: 0.16 ].
	adapted := Color
		           h: hue
		           s: targetSaturation
		           l: targetLightness
		           alpha: aColor alpha.
	[ (self contrastRatioBetween: self textColor and: adapted) < 4.8 and: [ targetLightness > 0.06 ] ] whileTrue: [
			targetLightness := targetLightness - 0.015 max: 0.06.
			adapted := Color
				           h: hue
				           s: targetSaturation
				           l: targetLightness
				           alpha: aColor alpha ].
	^ adapted
]

{ #category : 'adapting' }
OPDarkDiagramTheme >> adaptFillColor: aColor [

	aColor isTransparent ifTrue: [ ^ aColor ].
	aColor hslSaturation <= 0.02 ifTrue: [ ^ self adaptAchromaticFillColor: aColor ].
	^ self adaptChromaticFillColor: aColor
]

{ #category : 'adapting' }
OPDarkDiagramTheme >> adaptFontColor: aColor [

	| lightness targetLightness |
	aColor isTransparent ifTrue: [ ^ aColor ].
	aColor hslSaturation <= 0.02 ifFalse: [ ^ self liftChromaticColor: aColor against: self surfaceColor maxLightness: 0.92 ].
	lightness := aColor lightness.
	lightness <= 0.05 ifTrue: [ ^ self textColor alpha: aColor alpha ].
	targetLightness := lightness < 0.65
		                   ifTrue: [ 0.90 - (lightness * 0.35) max: 0.66 ]
		                   ifFalse: [ lightness min: 0.92 ].
	^ Color
		  h: 0
		  s: 0
		  l: targetLightness
		  alpha: aColor alpha
]

{ #category : 'adapting' }
OPDarkDiagramTheme >> adaptStrokeColor: aColor [

	| lightness targetLightness |
	aColor isTransparent ifTrue: [ ^ aColor ].
	aColor hslSaturation <= 0.02 ifFalse: [ ^ self liftChromaticColor: aColor against: self canvasColor maxLightness: 0.88 ].
	lightness := aColor lightness.
	lightness <= 0.05 ifTrue: [ ^ self inkColor alpha: aColor alpha ].
	targetLightness := lightness < 0.55
		                   ifTrue: [ 0.86 - (lightness * 0.5) max: 0.56 ]
		                   ifFalse: [ lightness min: 0.88 ].
	^ Color
		  h: 0
		  s: 0
		  l: targetLightness
		  alpha: aColor alpha
]

{ #category : 'colors - interaction' }
OPDarkDiagramTheme >> adornmentBackgroundColor [

	^ self secondarySurfaceColor
]

{ #category : 'colors - interaction' }
OPDarkDiagramTheme >> adornmentBorderColor [

	^ Color fromHexString: '6E6E6E'
]

{ #category : 'colors - interaction' }
OPDarkDiagramTheme >> alignmentLineColor [

	^ (Color fromHexString: 'FFB347') alpha: 0.85
]

{ #category : 'colors - interaction' }
OPDarkDiagramTheme >> anchorHandleBorderColor [

	^ Color fromHexString: 'FFA94D'
]

{ #category : 'colors - canvas' }
OPDarkDiagramTheme >> canvasColor [

	^ canvasColor
]

{ #category : 'colors - canvas' }
OPDarkDiagramTheme >> canvasColor: aColor [

	canvasColor := aColor
]

{ #category : 'colors - interaction' }
OPDarkDiagramTheme >> denyColor [

	^ Color fromHexString: 'FF6B6B'
]

{ #category : 'colors - diagnostics' }
OPDarkDiagramTheme >> errorColor [

	^ Color fromHexString: 'FF6B6B'
]

{ #category : 'colors - interaction' }
OPDarkDiagramTheme >> handleBorderColor [

	^ self selectionColor
]

{ #category : 'colors - interaction' }
OPDarkDiagramTheme >> handleFillColor [

	^ self surfaceColor
]

{ #category : 'colors - diagnostics' }
OPDarkDiagramTheme >> infoColor [

	^ Color fromHexString: '4DA3FF'
]

{ #category : 'initialization' }
OPDarkDiagramTheme >> initialize [

	super initialize.
	canvasColor := self class defaultCanvasColor
]

{ #category : 'colors - canvas' }
OPDarkDiagramTheme >> inkColor [

	^ Color fromHexString: 'DCDCDC'
]

{ #category : 'testing' }
OPDarkDiagramTheme >> isDark [

	^ true
]

{ #category : 'private' }
OPDarkDiagramTheme >> liftChromaticColor: aColor against: aBackgroundColor maxLightness: maxLightness [

	| hue targetSaturation targetLightness adapted |
	hue := aColor hue.
	targetSaturation := aColor hslSaturation min: 0.85.
	targetLightness := aColor lightness.
	adapted := Color
		           h: hue
		           s: targetSaturation
		           l: targetLightness
		           alpha: aColor alpha.
	[ (self contrastRatioBetween: adapted and: aBackgroundColor) < 4.8 and: [ targetLightness < maxLightness ] ] whileTrue: [
			targetLightness := targetLightness + 0.02 min: maxLightness.
			adapted := Color
				           h: hue
				           s: targetSaturation
				           l: targetLightness
				           alpha: aColor alpha ].
	^ adapted
]

{ #category : 'colors - canvas' }
OPDarkDiagramTheme >> mutedInkColor [

	^ Color fromHexString: '8E8E8E'
]

{ #category : 'colors - canvas' }
OPDarkDiagramTheme >> secondarySurfaceColor [

	^ Color h: canvasColor hue s: canvasColor hslSaturation l: (canvasColor lightness + 0.11 min: 0.30)
]

{ #category : 'colors - interaction' }
OPDarkDiagramTheme >> selectionBoxColor [

	^ self selectionColor alpha: 0.22
]

{ #category : 'colors - interaction' }
OPDarkDiagramTheme >> selectionColor [

	^ Color fromHexString: '4DA3FF'
]

{ #category : 'colors - diagnostics' }
OPDarkDiagramTheme >> selectionHighlightColor [

	^ Color fromHexString: '4ADE80'
]

{ #category : 'colors - simulation' }
OPDarkDiagramTheme >> simulationAccentColor [

	^ Color fromHexString: 'FFA94D'
]

{ #category : 'colors - simulation' }
OPDarkDiagramTheme >> simulationActiveColor [

	^ Color fromHexString: 'FFA94D'
]

{ #category : 'colors - simulation' }
OPDarkDiagramTheme >> simulationActorFillColor [

	^ self adaptFillColor: Color lightOrange lighter
]

{ #category : 'colors - simulation' }
OPDarkDiagramTheme >> simulationResetColor [

	^ Color fromHexString: 'FF6B6B'
]

{ #category : 'colors - simulation' }
OPDarkDiagramTheme >> simulationTokenBorderColor [

	^ self canvasColor
]

{ #category : 'colors - canvas' }
OPDarkDiagramTheme >> surfaceColor [

	^ Color h: canvasColor hue s: canvasColor hslSaturation l: (canvasColor lightness + 0.05 min: 0.24)
]

{ #category : 'colors - canvas' }
OPDarkDiagramTheme >> textColor [

	^ Color fromHexString: 'E6E6E6'
]

{ #category : 'colors - diagnostics' }
OPDarkDiagramTheme >> warningColor [

	^ Color fromHexString: 'FFB020'
]
