"
Central source of semantic diagram colors, luminance-based theme detection, and adaptive HSL color mapping across light and dark UI themes. Coordinates theme change notifications and canvas/export preferences without mutating canonical persisted diagram styles.
"
Class {
	#name : 'OPDiagramTheme',
	#superclass : 'Object',
	#classInstVars : [
		'alwaysUseLightCanvas',
		'alwaysExportLightTheme',
		'announcer'
	],
	#category : 'OpenPonk-Core-Theme',
	#package : 'OpenPonk-Core',
	#tag : 'Theme'
}

{ #category : 'settings' }
OPDiagramTheme class >> alwaysExportLightTheme [

	^ alwaysExportLightTheme ifNil: [ true ]
]

{ #category : 'settings' }
OPDiagramTheme class >> alwaysExportLightTheme: aBoolean [

	alwaysExportLightTheme := aBoolean
]

{ #category : 'settings' }
OPDiagramTheme class >> alwaysUseLightCanvas [

	^ alwaysUseLightCanvas ifNil: [ false ]
]

{ #category : 'settings' }
OPDiagramTheme class >> alwaysUseLightCanvas: aBoolean [

	| previous |
	previous := self alwaysUseLightCanvas.
	alwaysUseLightCanvas := aBoolean.
	previous = self alwaysUseLightCanvas ifFalse: [ self announceThemeChanged ]
]

{ #category : 'announcing' }
OPDiagramTheme class >> announceThemeChanged [

	self announcer announce: (OPThemeChanged theme: self current)
]

{ #category : 'announcing' }
OPDiagramTheme class >> announcer [

	^ announcer ifNil: [ announcer := Announcer new ]
]

{ #category : 'accessing' }
OPDiagramTheme class >> current [

	OPCurrentDiagramTheme value ifNotNil: [ :override | ^ override ].
	self alwaysUseLightCanvas ifTrue: [ ^ self light ].
	^ self forUITheme: Smalltalk ui theme
]

{ #category : 'instance creation' }
OPDiagramTheme class >> dark [

	^ OPDarkDiagramTheme new
]

{ #category : 'instance creation' }
OPDiagramTheme class >> forUITheme: aUITheme [

	^ (self isDarkUITheme: aUITheme)
		  ifTrue: [ OPDarkDiagramTheme forUITheme: aUITheme ]
		  ifFalse: [ self light ]
]

{ #category : 'class initialization' }
OPDiagramTheme class >> handleUIThemeChanged: anAnnouncement [

	self announceThemeChanged
]

{ #category : 'class initialization' }
OPDiagramTheme class >> initialize [

	self subscribeToUIThemeChanges.
	OPRSTheme providerBlock: [ self current ]
]

{ #category : 'accessing' }
OPDiagramTheme class >> isDarkUITheme: aUITheme [

	^ aUITheme backgroundColor luminance < 0.5
]

{ #category : 'instance creation' }
OPDiagramTheme class >> light [

	^ OPLightDiagramTheme new
]

{ #category : 'settings' }
OPDiagramTheme class >> settingsOn: aBuilder [

	<systemsettings>
	(aBuilder setting: #alwaysUseLightCanvas)
		parent: #openponk;
		order: 11;
		target: self;
		default: false;
		label: 'Always use light diagram canvas';
		description: 'Keep the diagram canvas and shapes in light theme even when the Pharo UI uses a dark theme.'.
	(aBuilder setting: #alwaysExportLightTheme)
		parent: #openponk;
		order: 12;
		target: self;
		default: true;
		label: 'Always export diagrams in light theme';
		description: 'Default exported PNG, SVG, and PDF diagrams to light theme regardless of the active canvas theme.'
]

{ #category : 'class initialization' }
OPDiagramTheme class >> subscribeToUIThemeChanges [

	self codeSupportAnnouncer unsubscribe: self.
	self codeSupportAnnouncer when: UIThemeChanged send: #handleUIThemeChanged: to: self
]

{ #category : 'accessing' }
OPDiagramTheme class >> use: aDiagramTheme during: aBlock [

	^ OPCurrentDiagramTheme value: aDiagramTheme during: aBlock
]

{ #category : 'comparing' }
OPDiagramTheme >> = anObject [

	self == anObject ifTrue: [ ^ true ].
	self species = anObject species ifFalse: [ ^ false ].
	^ self isDark = anObject isDark and: [ self canvasColor = anObject canvasColor ]
]

{ #category : 'colors - interaction' }
OPDiagramTheme >> acceptColor [

	^ self subclassResponsibility
]

{ #category : 'adapting' }
OPDiagramTheme >> adaptFillColor: aColor [

	^ self subclassResponsibility
]

{ #category : 'adapting' }
OPDiagramTheme >> adaptFontColor: aColor [

	^ self subclassResponsibility
]

{ #category : 'adapting' }
OPDiagramTheme >> adaptStrokeColor: aColor [

	^ self subclassResponsibility
]

{ #category : 'colors - interaction' }
OPDiagramTheme >> adornmentBackgroundColor [

	^ self subclassResponsibility
]

{ #category : 'colors - interaction' }
OPDiagramTheme >> adornmentBorderColor [

	^ self subclassResponsibility
]

{ #category : 'colors - interaction' }
OPDiagramTheme >> alignmentLineColor [

	^ self subclassResponsibility
]

{ #category : 'colors - interaction' }
OPDiagramTheme >> anchorHandleBorderColor [

	^ self subclassResponsibility
]

{ #category : 'colors - canvas' }
OPDiagramTheme >> canvasColor [

	^ self subclassResponsibility
]

{ #category : 'color metrics' }
OPDiagramTheme >> contrastRatioBetween: firstColor and: secondColor [

	| firstLuminance secondLuminance |
	firstLuminance := self relativeLuminanceOf: firstColor.
	secondLuminance := self relativeLuminanceOf: secondColor.
	^ (firstLuminance max: secondLuminance) + 0.05 / ((firstLuminance min: secondLuminance) + 0.05)
]

{ #category : 'colors - interaction' }
OPDiagramTheme >> denyColor [

	^ self subclassResponsibility
]

{ #category : 'colors - diagnostics' }
OPDiagramTheme >> errorColor [

	^ self subclassResponsibility
]

{ #category : 'colors - interaction' }
OPDiagramTheme >> handleBorderColor [

	^ self subclassResponsibility
]

{ #category : 'colors - interaction' }
OPDiagramTheme >> handleFillColor [

	^ self subclassResponsibility
]

{ #category : 'comparing' }
OPDiagramTheme >> hash [

	^ (self species hash bitXor: self isDark hash) bitXor: self canvasColor hash
]

{ #category : 'colors - diagnostics' }
OPDiagramTheme >> infoColor [

	^ self subclassResponsibility
]

{ #category : 'colors - canvas' }
OPDiagramTheme >> inkColor [

	^ self subclassResponsibility
]

{ #category : 'testing' }
OPDiagramTheme >> isDark [

	^ self subclassResponsibility
]

{ #category : 'testing' }
OPDiagramTheme >> isLight [

	^ self isDark not
]

{ #category : 'color metrics' }
OPDiagramTheme >> linearizedChannel: aFloat [

	^ aFloat <= 0.04045
		  ifTrue: [ aFloat / 12.92 ]
		  ifFalse: [ aFloat + 0.055 / 1.055 raisedTo: 2.4 ]
]

{ #category : 'colors - canvas' }
OPDiagramTheme >> mutedInkColor [

	^ self subclassResponsibility
]

{ #category : 'color metrics' }
OPDiagramTheme >> relativeLuminanceOf: aColor [

	^ 0.2126 * (self linearizedChannel: aColor red) + (0.7152 * (self linearizedChannel: aColor green))
	  + (0.0722 * (self linearizedChannel: aColor blue))
]

{ #category : 'colors - canvas' }
OPDiagramTheme >> secondarySurfaceColor [

	^ self subclassResponsibility
]

{ #category : 'colors - interaction' }
OPDiagramTheme >> selectionBoxColor [

	^ self subclassResponsibility
]

{ #category : 'colors - interaction' }
OPDiagramTheme >> selectionColor [

	^ self subclassResponsibility
]

{ #category : 'colors - diagnostics' }
OPDiagramTheme >> selectionHighlightColor [

	^ self subclassResponsibility
]

{ #category : 'colors - simulation' }
OPDiagramTheme >> simulationAccentColor [

	^ self subclassResponsibility
]

{ #category : 'colors - simulation' }
OPDiagramTheme >> simulationActiveColor [

	^ self subclassResponsibility
]

{ #category : 'colors - simulation' }
OPDiagramTheme >> simulationActorFillColor [

	^ self subclassResponsibility
]

{ #category : 'colors - simulation' }
OPDiagramTheme >> simulationResetColor [

	^ self subclassResponsibility
]

{ #category : 'colors - simulation' }
OPDiagramTheme >> simulationTokenBorderColor [

	^ self subclassResponsibility
]

{ #category : 'colors - canvas' }
OPDiagramTheme >> surfaceColor [

	^ self subclassResponsibility
]

{ #category : 'colors - canvas' }
OPDiagramTheme >> textColor [

	^ self subclassResponsibility
]

{ #category : 'colors - diagnostics' }
OPDiagramTheme >> warningColor [

	^ self subclassResponsibility
]
