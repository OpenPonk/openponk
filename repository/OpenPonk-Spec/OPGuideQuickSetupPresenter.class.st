"
Interactive Spec 2 setup panel embedded in the user guide for adjusting common OpenPonk appearance and display preferences. Binds directly to Pharo UI theme, diagram canvas and export theme flags, editor palette placement, display scaling tool, and full OpenPonk settings.
"
Class {
	#name : 'OPGuideQuickSetupPresenter',
	#superclass : 'SpPresenter',
	#instVars : [
		'themeDropList',
		'paletteSideDropList',
		'lightCanvasCheckBox',
		'lightExportCheckBox',
		'zoomerButton',
		'settingsButton',
		'isRefreshing'
	],
	#category : 'OpenPonk-Spec-Guide',
	#package : 'OpenPonk-Spec',
	#tag : 'Guide'
}

{ #category : 'private' }
OPGuideQuickSetupPresenter >> applyPaletteLayoutName: aLayoutName [

	(isRefreshing or: [ aLayoutName isNil ]) ifTrue: [ ^ self ].
	OPEditor layoutName = aLayoutName ifFalse: [ OPEditor layoutName: aLayoutName ]
]

{ #category : 'private' }
OPGuideQuickSetupPresenter >> applyThemeChoice: aThemeChoice [

	(isRefreshing or: [ aThemeChoice isNil ]) ifTrue: [ ^ self ].
	PolymorphSystemSettings uiThemeClass = aThemeChoice value ifFalse: [ PolymorphSystemSettings uiThemeClass: aThemeChoice value ]
]

{ #category : 'initialization' }
OPGuideQuickSetupPresenter >> connectPresenters [

	super connectPresenters.
	themeDropList whenSelectedItemChangedDo: [ :choice | self applyThemeChoice: choice ].
	paletteSideDropList whenSelectedItemChangedDo: [ :layoutName | self applyPaletteLayoutName: layoutName ].
	lightCanvasCheckBox whenChangedDo: [ :state | isRefreshing ifFalse: [ OPDiagramTheme alwaysUseLightCanvas: state ] ].
	lightExportCheckBox whenChangedDo: [ :state | isRefreshing ifFalse: [ OPDiagramTheme alwaysExportLightTheme: state ] ]
]

{ #category : 'layout' }
OPGuideQuickSetupPresenter >> defaultLayout [

	| selectorsRow checkboxesRow buttonsRow |
	selectorsRow := SpBoxLayout newLeftToRight
		                vAlignCenter;
		                spacing: 8;
		                add: 'UI Theme:' expand: false;
		                add: themeDropList;
		                add: 'Palette Side:' expand: false;
		                add: paletteSideDropList;
		                yourself.
	checkboxesRow := SpBoxLayout newLeftToRight
		                 vAlignCenter;
		                 spacing: 12;
		                 add: lightCanvasCheckBox expand: false;
		                 add: lightExportCheckBox expand: false;
		                 yourself.
	buttonsRow := SpBoxLayout newLeftToRight
		              vAlignCenter;
		              spacing: 8;
		              add: zoomerButton expand: false;
		              add: settingsButton expand: false;
		              yourself.
	^ SpBoxLayout newTopToBottom
		  borderWidth: 8;
		  spacing: 6;
		  add: selectorsRow expand: false;
		  add: checkboxesRow expand: false;
		  add: buttonsRow expand: false;
		  yourself
]

{ #category : 'initialization' }
OPGuideQuickSetupPresenter >> initializePresenters [

	super initializePresenters.
	isRefreshing := false.
	themeDropList := self newDropList
		                 display: #key;
		                 items: PolymorphSystemSettings uiThemeClassChoices asOrderedCollection;
		                 yourself.
	paletteSideDropList := self newDropList
		                       items: OPEditor availableLayoutNames asOrderedCollection;
		                       yourself.
	lightCanvasCheckBox := self newCheckBox
		                       label: 'Always use light diagram canvas';
		                       yourself.
	lightExportCheckBox := self newCheckBox
		                       label: 'Always export diagrams in light theme';
		                       yourself.
	zoomerButton := self newButton
		                icon: (self iconNamed: #smallWindow);
		                label: 'Display Scaling Tool...';
		                action: [ OPZoomer open ];
		                yourself.
	settingsButton := self newButton
		                  icon: (self iconNamed: #configuration);
		                  label: 'Open All OpenPonk Settings...';
		                  action: [ OPGuideActionDispatcher new executeUriString: 'openponk://action/settings' ];
		                  yourself.
	self refreshFromSettings
]

{ #category : 'accessing - spec' }
OPGuideQuickSetupPresenter >> lightCanvasCheckBox [

	^ lightCanvasCheckBox
]

{ #category : 'accessing - spec' }
OPGuideQuickSetupPresenter >> lightExportCheckBox [

	^ lightExportCheckBox
]

{ #category : 'accessing - spec' }
OPGuideQuickSetupPresenter >> paletteSideDropList [

	^ paletteSideDropList
]

{ #category : 'updating' }
OPGuideQuickSetupPresenter >> refreshFromSettings [

	| currentThemeChoice |
	isRefreshing := true.
	[
		currentThemeChoice := themeDropList items detect: [ :each | each value = PolymorphSystemSettings uiThemeClass ] ifNone: [ nil ].
		currentThemeChoice ifNotNil: [ themeDropList selectItem: currentThemeChoice ].
		paletteSideDropList selectItem: OPEditor layoutName.
		lightCanvasCheckBox state: OPDiagramTheme alwaysUseLightCanvas.
		lightExportCheckBox state: OPDiagramTheme alwaysExportLightTheme.
		zoomerButton icon: (self iconNamed: #smallWindow).
		settingsButton icon: (self iconNamed: #configuration) ] ensure: [ isRefreshing := false ]
]

{ #category : 'accessing - spec' }
OPGuideQuickSetupPresenter >> settingsButton [

	^ settingsButton
]

{ #category : 'accessing - spec' }
OPGuideQuickSetupPresenter >> themeDropList [

	^ themeDropList
]

{ #category : 'accessing - spec' }
OPGuideQuickSetupPresenter >> zoomerButton [

	^ zoomerButton
]
