"
Light diagram theme providing canonical high-contrast colors on a white canvas and identity color adaptation so persisted canonical styles render unchanged.
"
Class {
	#name : 'OPLightDiagramTheme',
	#superclass : 'OPDiagramTheme',
	#category : 'OpenPonk-Core-Theme',
	#package : 'OpenPonk-Core',
	#tag : 'Theme'
}

{ #category : 'colors - interaction' }
OPLightDiagramTheme >> acceptColor [

	^ Color green
]

{ #category : 'adapting' }
OPLightDiagramTheme >> adaptFillColor: aColor [

	^ aColor
]

{ #category : 'adapting' }
OPLightDiagramTheme >> adaptFontColor: aColor [

	^ aColor
]

{ #category : 'adapting' }
OPLightDiagramTheme >> adaptStrokeColor: aColor [

	^ aColor
]

{ #category : 'colors - interaction' }
OPLightDiagramTheme >> adornmentBackgroundColor [

	^ Color white
]

{ #category : 'colors - interaction' }
OPLightDiagramTheme >> adornmentBorderColor [

	^ Color lightGray
]

{ #category : 'colors - interaction' }
OPLightDiagramTheme >> alignmentLineColor [

	^ Color lightOrange alpha: 0.8
]

{ #category : 'colors - interaction' }
OPLightDiagramTheme >> anchorHandleBorderColor [

	^ Color orange
]

{ #category : 'colors - canvas' }
OPLightDiagramTheme >> canvasColor [

	^ Color white
]

{ #category : 'colors - interaction' }
OPLightDiagramTheme >> denyColor [

	^ Color red
]

{ #category : 'colors - diagnostics' }
OPLightDiagramTheme >> errorColor [

	^ Color red
]

{ #category : 'colors - interaction' }
OPLightDiagramTheme >> handleBorderColor [

	^ Color blue
]

{ #category : 'colors - interaction' }
OPLightDiagramTheme >> handleFillColor [

	^ Color white
]

{ #category : 'colors - diagnostics' }
OPLightDiagramTheme >> infoColor [

	^ Color blue
]

{ #category : 'colors - canvas' }
OPLightDiagramTheme >> inkColor [

	^ Color black
]

{ #category : 'testing' }
OPLightDiagramTheme >> isDark [

	^ false
]

{ #category : 'colors - canvas' }
OPLightDiagramTheme >> mutedInkColor [

	^ Color gray slightlyDarker
]

{ #category : 'colors - canvas' }
OPLightDiagramTheme >> secondarySurfaceColor [

	^ Color lightGray
]

{ #category : 'colors - interaction' }
OPLightDiagramTheme >> selectionBoxColor [

	^ Color black alpha: 0.2
]

{ #category : 'colors - interaction' }
OPLightDiagramTheme >> selectionColor [

	^ Color blue
]

{ #category : 'colors - diagnostics' }
OPLightDiagramTheme >> selectionHighlightColor [

	^ Color green
]

{ #category : 'colors - simulation' }
OPLightDiagramTheme >> simulationAccentColor [

	^ Color fromHexString: 'E67E22'
]

{ #category : 'colors - simulation' }
OPLightDiagramTheme >> simulationActiveColor [

	^ Color orange
]

{ #category : 'colors - simulation' }
OPLightDiagramTheme >> simulationActorFillColor [

	^ Color lightOrange lighter
]

{ #category : 'colors - simulation' }
OPLightDiagramTheme >> simulationResetColor [

	^ Color fromHexString: 'D9534F'
]

{ #category : 'colors - simulation' }
OPLightDiagramTheme >> simulationTokenBorderColor [

	^ Color white
]

{ #category : 'colors - canvas' }
OPLightDiagramTheme >> surfaceColor [

	^ Color white
]

{ #category : 'colors - canvas' }
OPLightDiagramTheme >> textColor [

	^ Color black
]

{ #category : 'colors - diagnostics' }
OPLightDiagramTheme >> warningColor [

	^ Color orange
]
