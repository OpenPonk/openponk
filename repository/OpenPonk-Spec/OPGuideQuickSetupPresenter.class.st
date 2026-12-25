"
Interactive Spec 2 setup panel embedded in the user guide for adjusting common OpenPonk appearance and display preferences. Binds directly to Pharo UI theme, theme-dependent diagram canvas and export light-mode flags, display scaling tool, and full OpenPonk settings.
"
Class {
	#name : 'OPGuideQuickSetupPresenter',
	#superclass : 'SpPresenter',
	#instVars : [
		'themeDropList',
		'lightCanvasCheckBox',
		'lightExportCheckBox',
		'zoomerButton',
		'settingsButton',
		'isRefreshing',
		'checkboxesRowLayout'
	],
	#category : 'OpenPonk-Spec-Guide',
	#package : 'OpenPonk-Spec',
	#tag : 'Guide'
}

{ #category : 'private' }
OPGuideQuickSetupPresenter >> applyThemeChoice: aThemeChoice [

	(isRefreshing or: [ aThemeChoice isNil ]) ifTrue: [ ^ self ].
	OPGuideActionDispatcher switchToUIThemeClass: aThemeChoice value
]

{ #category : 'private' }
OPGuideQuickSetupPresenter >> applyVisibility: aBoolean toPresenter: aPresenter [

	aPresenter withAdapterDo: [ :anAdapter | anAdapter widget ifNotNil: [ :aMorph | self setMorph: aMorph visible: aBoolean ] ]
]

{ #category : 'private' }
OPGuideQuickSetupPresenter >> configureResponsiveWidget: aWidget [

	aWidget vResizing: #shrinkWrap.
	aWidget submorphs do: [ :eachPanel | eachPanel vResizing: #shrinkWrap ].
	lightCanvasCheckBox withAdapterDo: [ :anAdapter | anAdapter widget hResizing: #shrinkWrap ].
	lightExportCheckBox withAdapterDo: [ :anAdapter | anAdapter widget hResizing: #shrinkWrap ].
	self updateThemeDependentVisibility
]

{ #category : 'initialization' }
OPGuideQuickSetupPresenter >> connectPresenters [

	super connectPresenters.
	themeDropList whenSelectedItemChangedDo: [ :choice | self applyThemeChoice: choice ].
	lightCanvasCheckBox whenChangedDo: [ :state |
			isRefreshing ifFalse: [
					OPDiagramTheme alwaysUseLightCanvas: state.
					self updateThemeDependentVisibility ] ].
	lightExportCheckBox whenChangedDo: [ :state | isRefreshing ifFalse: [ OPDiagramTheme alwaysExportLightTheme: state ] ]
]

{ #category : 'layout' }
OPGuideQuickSetupPresenter >> defaultLayout [

	| controlsRow |
	controlsRow := SpBoxLayout newLeftToRight
		               vAlignCenter;
		               spacing: 8;
		               add: 'UI Theme:' expand: false;
		               add: themeDropList;
		               add: zoomerButton width: (self widthForButton: zoomerButton);
		               add: settingsButton width: (self widthForButton: settingsButton);
		               yourself.
	checkboxesRowLayout := SpBoxLayout newLeftToRight
		                       vAlignCenter;
		                       spacing: 12;
		                       add: lightCanvasCheckBox expand: false;
		                       add: lightExportCheckBox expand: false;
		                       yourself.
	^ SpBoxLayout newTopToBottom
		  borderWidth: 6;
		  spacing: 6;
		  add: controlsRow expand: false;
		  add: checkboxesRowLayout expand: false;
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
		                  label: 'Open All Settings...';
		                  action: [ OPGuideActionDispatcher new executeUriString: 'openponk://action/settings' ];
		                  yourself.
	self refreshFromSettings.
	self whenBuiltDo: [ :anAdapter | self configureResponsiveWidget: anAdapter widget ]
]

{ #category : 'accessing - spec' }
OPGuideQuickSetupPresenter >> lightCanvasCheckBox [

	^ lightCanvasCheckBox
]

{ #category : 'accessing - spec' }
OPGuideQuickSetupPresenter >> lightExportCheckBox [

	^ lightExportCheckBox
]

{ #category : 'updating' }
OPGuideQuickSetupPresenter >> refreshFromSettings [

	| currentThemeChoice |
	isRefreshing := true.
	[
		currentThemeChoice := themeDropList items detect: [ :each | each value = PolymorphSystemSettings uiThemeClass ] ifNone: [ nil ].
		currentThemeChoice ifNotNil: [ themeDropList selectItem: currentThemeChoice ].
		lightCanvasCheckBox state: OPDiagramTheme alwaysUseLightCanvas.
		lightExportCheckBox state: OPDiagramTheme alwaysExportLightTheme.
		zoomerButton icon: (self iconNamed: #smallWindow).
		settingsButton icon: (self iconNamed: #configuration) ] ensure: [ isRefreshing := false ].
	self updateThemeDependentVisibility
]

{ #category : 'private' }
OPGuideQuickSetupPresenter >> relayoutContainerHierarchy [

	self withAdapterDo: [ :anAdapter |
			anAdapter widget ifNotNil: [ :selfMorph |
					selfMorph vResizing: #shrinkWrap.
					selfMorph layoutChanged.
					selfMorph owner ifNotNil: [ :containerPanel |
							containerPanel layoutChanged.
							containerPanel owner ifNotNil: [ :outerContainer | outerContainer layoutChanged ] ] ] ]
]

{ #category : 'private' }
OPGuideQuickSetupPresenter >> setMorph: aMorph visible: aBoolean [

	aBoolean
		ifTrue: [
				aMorph
					disableTableLayout: false;
					visible: true ]
		ifFalse: [
				aMorph
					visible: false;
					disableTableLayout: true ]
]

{ #category : 'accessing - spec' }
OPGuideQuickSetupPresenter >> settingsButton [

	^ settingsButton
]

{ #category : 'accessing - spec' }
OPGuideQuickSetupPresenter >> themeDropList [

	^ themeDropList
]

{ #category : 'private' }
OPGuideQuickSetupPresenter >> updateCheckBoxesRowVisibility: aBoolean [

	(checkboxesRowLayout isNotNil and: [ checkboxesRowLayout adapter isNotNil ]) ifFalse: [ ^ self ].
	checkboxesRowLayout adapter widget ifNotNil: [ :rowMorph |
			self setMorph: rowMorph visible: aBoolean.
			aBoolean
				ifTrue: [ rowMorph vResizing: #shrinkWrap ]
				ifFalse: [
						rowMorph
							vResizing: #rigid;
							height: 0 ].
			rowMorph owner ifNotNil: [ :parentMorph | parentMorph layoutChanged ] ]
]

{ #category : 'private' }
OPGuideQuickSetupPresenter >> updateThemeDependentVisibility [

	| showLightCanvas showLightExport |
	showLightCanvas := OPDiagramTheme isDarkUITheme: self theme.
	showLightExport := OPDiagramTheme current isDark.
	self applyVisibility: showLightCanvas toPresenter: lightCanvasCheckBox.
	self applyVisibility: showLightExport toPresenter: lightExportCheckBox.
	self updateCheckBoxesRowVisibility: (showLightCanvas or: [ showLightExport ]).
	self relayoutContainerHierarchy
]

{ #category : 'private' }
OPGuideQuickSetupPresenter >> widthForButton: aButton [

	^ (StandardFonts defaultFont widthOfString: aButton label) + 42
]

{ #category : 'accessing - spec' }
OPGuideQuickSetupPresenter >> zoomerButton [

	^ zoomerButton
]
