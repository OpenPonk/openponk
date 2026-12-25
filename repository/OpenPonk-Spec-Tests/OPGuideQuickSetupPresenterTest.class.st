"
Unit tests for the interactive quick-setup presenter embedded in user guide topics.
"
Class {
	#name : 'OPGuideQuickSetupPresenterTest',
	#superclass : 'OPAbstractUITest',
	#instVars : [
		'presenter',
		'originalLightCanvas',
		'originalLightExport',
		'window'
	],
	#category : 'OpenPonk-Spec-Tests-Guide',
	#package : 'OpenPonk-Spec-Tests',
	#tag : 'Guide'
}

{ #category : 'helpers' }
OPGuideQuickSetupPresenterTest >> recordLayoutStatesFor: aMorphCollection onParent: aParentMorph into: aCollection during: aBlock [

	| isProbing |
	isProbing := false.
	aParentMorph stub layoutChanged will: [
			isProbing ifFalse: [
					isProbing := true.
					[
						aCollection addAll: (aMorphCollection collect: [ :eachMorph |
									 {
										 eachMorph visible.
										 eachMorph disableTableLayout } ]).
						aParentMorph doLayoutIn: aParentMorph bounds ] ensure: [ isProbing := false ] ] ].
	^ aBlock ensure: [ aParentMorph recoverFromGHMutation ]
]

{ #category : 'running' }
OPGuideQuickSetupPresenterTest >> setUp [

	super setUp.
	originalLightCanvas := OPDiagramTheme alwaysUseLightCanvas.
	originalLightExport := OPDiagramTheme alwaysExportLightTheme.
	presenter := OPGuideQuickSetupPresenter newApplication: OPApplication current
]

{ #category : 'running' }
OPGuideQuickSetupPresenterTest >> tearDown [

	window ifNotNil: [ :activeWindow | activeWindow close ].
	OPDiagramTheme alwaysUseLightCanvas: originalLightCanvas.
	OPDiagramTheme alwaysExportLightTheme: originalLightExport.
	super tearDown
]

{ #category : 'tests' }
OPGuideQuickSetupPresenterTest >> testDynamicallyShowsThemeDependentCheckBoxesAndSizesControls [

	| zoomerMorph settingsMorph canvasBoxMorph exportBoxMorph expectedZoomerMin expectedSettingsMin |
	window := presenter open.
	self currentWorld doOneCycleNow.

	zoomerMorph := presenter zoomerButton adapter widget.
	settingsMorph := presenter settingsButton adapter widget.
	canvasBoxMorph := presenter lightCanvasCheckBox adapter widget.
	exportBoxMorph := presenter lightExportCheckBox adapter widget.

	expectedZoomerMin := (StandardFonts defaultFont widthOfString: presenter zoomerButton label) + 28.
	expectedSettingsMin := (StandardFonts defaultFont widthOfString: presenter settingsButton label) + 28.
	self assert: zoomerMorph width >= expectedZoomerMin description: 'Display Scaling Tool button must fit its icon and full label'.
	self assert: settingsMorph width >= expectedSettingsMin description: 'Open All Settings button must fit its icon and full label'.

	[
		(OPDiagramTheme stub isDarkUITheme: Any) willReturn: false.
		OPDiagramTheme stub current willReturn: OPDiagramTheme light.
		presenter refreshFromSettings.
		self currentWorld doOneCycleNow.
		self deny: canvasBoxMorph visible description: 'Light canvas option must be hidden in Light UI theme'.
		self deny: exportBoxMorph visible description: 'Light export option must be hidden in Light UI theme'.

		(OPDiagramTheme stub isDarkUITheme: Any) willReturn: true.
		OPDiagramTheme stub current willReturn: OPDiagramTheme dark.
		presenter refreshFromSettings.
		self currentWorld doOneCycleNow.
		self assert: canvasBoxMorph visible description: 'Light canvas option should be visible in Dark UI theme'.
		self assert: exportBoxMorph visible description: 'Light export option should be visible when canvas is dark'.

		OPDiagramTheme stub current willReturn: OPDiagramTheme light.
		presenter refreshFromSettings.
		self currentWorld doOneCycleNow.
		self assert: canvasBoxMorph visible description: 'Light canvas option must stay visible in Dark UI theme'.
		self deny: exportBoxMorph visible description: 'Light export option must hide when diagram canvas is already light' ] ensure: [
		OPDiagramTheme recoverFromGHMutation ]
]

{ #category : 'tests' }
OPGuideQuickSetupPresenterTest >> testReflectsAndUpdatesCanvasAndExportSettings [

	self assert: presenter lightCanvasCheckBox state equals: originalLightCanvas.
	self assert: presenter lightExportCheckBox state equals: originalLightExport.

	presenter lightCanvasCheckBox state: originalLightCanvas not.
	self assert: OPDiagramTheme alwaysUseLightCanvas equals: originalLightCanvas not.

	presenter lightExportCheckBox state: originalLightExport not.
	self assert: OPDiagramTheme alwaysExportLightTheme equals: originalLightExport not.

	OPDiagramTheme alwaysUseLightCanvas: originalLightCanvas.
	presenter refreshFromSettings.
	self assert: presenter lightCanvasCheckBox state equals: originalLightCanvas
]

{ #category : 'tests' }
OPGuideQuickSetupPresenterTest >> testThemeDropListAndActionButtonsDispatchCorrectly [

	| otherThemeChoice mockBrowser |
	otherThemeChoice := presenter themeDropList items detect: [ :each | each value ~= PolymorphSystemSettings uiThemeClass ].
	(PolymorphSystemSettings stub uiThemeClass: Any) willReturn: nil.
	OPZoomer stub open willReturn: nil.
	mockBrowser := Mock new.
	mockBrowser stub open willReturn: mockBrowser.
	mockBrowser stub select: Any.
	(StSettingsBrowser stub newApplication: Any) willReturn: mockBrowser.
	[
		presenter themeDropList selectItem: otherThemeChoice.
		PolymorphSystemSettings should receive uiThemeClass: otherThemeChoice value.

		presenter zoomerButton performAction.
		OPZoomer should receive open.

		presenter settingsButton performAction.
		mockBrowser should receive open.
		mockBrowser should receive select: #openponk ] ensure: [
			PolymorphSystemSettings recoverFromGHMutation.
			OPZoomer recoverFromGHMutation.
			StSettingsBrowser recoverFromGHMutation ]
]

{ #category : 'tests' }
OPGuideQuickSetupPresenterTest >> testThemeVisibilityTransitionsNeverExposeVisibleWithDisabledTableLayout [

	| rowMorph lightCanvasMorph lightExportMorph observedRowStates observedCheckboxStates |
	observedRowStates := OrderedCollection new.
	observedCheckboxStates := OrderedCollection new.
	[
		(OPDiagramTheme stub isDarkUITheme: Any) willReturn: false.
		OPDiagramTheme stub current willReturn: OPDiagramTheme light.
		window := presenter open.
		self currentWorld doOneCycleNow.

		rowMorph := (presenter instVarNamed: #checkboxesRowLayout) adapter widget.
		lightCanvasMorph := presenter lightCanvasCheckBox adapter widget.
		lightExportMorph := presenter lightExportCheckBox adapter widget.

		self
			recordLayoutStatesFor: { rowMorph }
			onParent: rowMorph owner
			into: observedRowStates
			during: [
					self
						recordLayoutStatesFor: {
								lightCanvasMorph.
								lightExportMorph }
						onParent: lightCanvasMorph owner
						into: observedCheckboxStates
						during: [
								(OPDiagramTheme stub isDarkUITheme: Any) willReturn: true.
								OPDiagramTheme stub current willReturn: OPDiagramTheme dark.
								presenter refreshFromSettings.

								OPDiagramTheme stub current willReturn: OPDiagramTheme light.
								presenter refreshFromSettings.

								(OPDiagramTheme stub isDarkUITheme: Any) willReturn: false.
								presenter refreshFromSettings ] ] ] ensure: [ OPDiagramTheme recoverFromGHMutation ].

	self denyEmpty: observedRowStates.
	self denyEmpty: observedCheckboxStates.
	self denyCollection: observedRowStates includesAny: { #( true true ) }.
	self denyCollection: observedCheckboxStates includesAny: { #( true true ) }
]
