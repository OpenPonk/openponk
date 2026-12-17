"
Unit tests for the interactive quick-setup presenter embedded in user guide topics.
"
Class {
	#name : 'OPGuideQuickSetupPresenterTest',
	#superclass : 'TestCase',
	#instVars : [
		'presenter',
		'originalLightCanvas',
		'originalLightExport',
		'originalLayoutName'
	],
	#category : 'OpenPonk-Spec-Tests-Guide',
	#package : 'OpenPonk-Spec-Tests',
	#tag : 'Guide'
}

{ #category : 'running' }
OPGuideQuickSetupPresenterTest >> setUp [

	super setUp.
	originalLightCanvas := OPDiagramTheme alwaysUseLightCanvas.
	originalLightExport := OPDiagramTheme alwaysExportLightTheme.
	originalLayoutName := OPEditor layoutName.
	presenter := OPGuideQuickSetupPresenter newApplication: OPApplication current
]

{ #category : 'running' }
OPGuideQuickSetupPresenterTest >> tearDown [

	OPDiagramTheme alwaysUseLightCanvas: originalLightCanvas.
	OPDiagramTheme alwaysExportLightTheme: originalLightExport.
	OPEditor layoutName: originalLayoutName.
	super tearDown
]

{ #category : 'tests' }
OPGuideQuickSetupPresenterTest >> testReflectsAndUpdatesCanvasExportAndPaletteSettings [

	| alternateLayout |
	self assert: presenter lightCanvasCheckBox state equals: originalLightCanvas.
	self assert: presenter lightExportCheckBox state equals: originalLightExport.
	self assert: presenter paletteSideDropList selectedItem equals: originalLayoutName.

	presenter lightCanvasCheckBox state: originalLightCanvas not.
	self assert: OPDiagramTheme alwaysUseLightCanvas equals: originalLightCanvas not.

	presenter lightExportCheckBox state: originalLightExport not.
	self assert: OPDiagramTheme alwaysExportLightTheme equals: originalLightExport not.

	alternateLayout := OPEditor availableLayoutNames detect: [ :each | each ~= originalLayoutName ].
	presenter paletteSideDropList selectItem: alternateLayout.
	self assert: OPEditor layoutName equals: alternateLayout.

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
