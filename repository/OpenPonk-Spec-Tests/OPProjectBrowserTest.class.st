"
Tests project tree presentation, item selection, and context menu population in the project browser.
"
Class {
	#name : 'OPProjectBrowserTest',
	#superclass : 'OPAbstractUITest',
	#instVars : [
		'browser',
		'window'
	],
	#category : 'OpenPonk-Spec-Tests-Windows',
	#package : 'OpenPonk-Spec-Tests',
	#tag : 'Windows'
}

{ #category : 'helpers' }
OPProjectBrowserTest >> renderedRowsOf: aTablePresenter [

	| tableMorph |
	tableMorph := aTablePresenter build.
	tableMorph bounds: (0 @ 0 corner: 300 @ 200).
	tableMorph imageForm.
	^ tableMorph container submorphs select: [ :eachMorph | eachMorph isKindOf: FTTableRowMorph ]
]

{ #category : 'running' }
OPProjectBrowserTest >> setUp [
	| testRegistry |
	super setUp.
	OPPluginRegistry setDefaultForTesting.
	testRegistry := OPPluginRegistry new.
	testRegistry add: OPTestPlugin new.
	testRegistry add: OPTestSecondaryPlugin new.
	browser := OPProjectBrowser newApplication: SpApplication defaultApplication model: testRegistry
]

{ #category : 'running' }
OPProjectBrowserTest >> tearDown [
	window ifNotNil: [ :activeWindow | activeWindow close ].
	browser ifNotNil: [ :activeBrowser |
		activeBrowser withWindowDo: [ :activeWindow | activeWindow close ] ].
	OPPluginRegistry resetDefault.
	super tearDown
]

{ #category : 'tests' }
OPProjectBrowserTest >> testBrowserWindowBuildsCleanlyWithProjects [

	| testStorage projectSaved projectUnsaved |
	testStorage := OPProjectStorage new.
	projectSaved := OPProject named: 'SavedPrj'.
	projectSaved storageFile: FileSystem memory root / 'saved.opp'.
	projectUnsaved := OPProject named: 'UnsavedPrj'.
	testStorage add: projectSaved.
	testStorage add: projectUnsaved.
	browser recentList items: testStorage projects.

	window := browser asWindow.
	window build.
	self assert: window class identicalTo: SpWindowPresenter.
	self assert: window presenter identicalTo: browser
]

{ #category : 'tests' }
OPProjectBrowserTest >> testClassOpenAndUpdateRecentList [

	| openedWindow |
	browser updateRecentList.
	openedWindow := OPProjectBrowser open.
	[
		self assert: openedWindow class identicalTo: SpWindowPresenter.
		self assert: openedWindow presenter class identicalTo: OPProjectBrowser.
		self assert: openedWindow isOpen description: 'OPProjectBrowser open should open the window' ] ensure: [
		openedWindow ifNotNil: [ openedWindow close ] ]
]

{ #category : 'tests' }
OPProjectBrowserTest >> testCreateProjectButtonDisabledWhenProjectNameEmpty [
	browser projectNameInput text: ''.
	self
		deny: browser createProjectButton isEnabled
		description: 'Create project button must be disabled when project name is empty'.
	browser projectNameInput text: 'ValidProjectName'.
	self
		assert: browser createProjectButton isEnabled
		description: 'Create project button should be enabled when project name is non-empty'
]

{ #category : 'tests' }
OPProjectBrowserTest >> testCreateProjectDispatchesToOpenProject [

	| selectedTemplate openedProjects |
	selectedTemplate := browser templatesList selectedItem.
	self assert: selectedTemplate class identicalTo: OPProjectTemplate.
	self assert: selectedTemplate identicalTo: browser templatesList items first.
	openedProjects := OrderedCollection new.
	(browser stub openProject: Any) will: [ :passedProject |
			openedProjects add: passedProject.
			nil ].
	browser createProject.
	self assert: openedProjects size equals: 1.
	self assert: openedProjects first name equals: browser projectName.
	self denyEmpty: openedProjects first models
]

{ #category : 'tests' }
OPProjectBrowserTest >> testFileReaderServicesAndMenuRegistration [

	| oppServices txtServices service builder openPonkItem |
	oppServices := OPProjectBrowser fileReaderServicesForFile: 'model.opp' suffix: 'opp'.
	self assert: oppServices size equals: 1.
	service := oppServices first.
	self assert: service selector equals: #openProjectFromFile:.

	txtServices := OPProjectBrowser fileReaderServicesForFile: 'notes.txt' suffix: 'txt'.
	self assertEmpty: txtServices.

	builder := PragmaMenuBuilder new.
	OPProjectBrowser menuCommandOn: builder.
	openPonkItem := builder itemNamed: #OpenPonk.
	self assert: openPonkItem class identicalTo: MenuRegistration.
	self assert: openPonkItem name equals: #OpenPonk.
	self assert: openPonkItem spec label equals: 'OpenPonk'
]

{ #category : 'tests' }
OPProjectBrowserTest >> testFixedWidthAndFixedHeightButtonsCenterContentSymmetrically [

	| guideMorph guideLabel guideLeftPad guideRightPad recentMorph recentLabel recentTopPad recentBottomPad |
	window := browser open.
	guideMorph := browser userGuideButton adapter widget.
	guideLabel := guideMorph label.
	guideLeftPad := guideLabel bounds left - guideMorph bounds left.
	guideRightPad := guideMorph bounds right - guideLabel bounds right.
	self
		assert: (guideLeftPad - guideRightPad) abs <= 1
		description: 'Fixed-width User Guide button content must be horizontally centered within 1 px'.

	recentMorph := browser openRecentButton adapter widget.
	recentLabel := recentMorph submorphs first submorphs first.
	recentTopPad := recentLabel bounds top - recentMorph bounds top.
	recentBottomPad := recentMorph bounds bottom - recentLabel bounds bottom.
	self
		assert: (recentTopPad - recentBottomPad) abs <= 1
		description: 'Fixed-height button content must be vertically centered within 1 px'
]

{ #category : 'tests' }
OPProjectBrowserTest >> testIconExtentForPluginsUsesLogicalPixelsAtHiDpiScale [

	| icon16 plugin customRegistry hiDpiBrowser extent |
	icon16 := (Form extent: 16 @ 16 depth: 32)
		          fillColor: Color blue;
		          yourself.
	plugin := OPTestPlugin new.
	plugin stub icon willReturn: icon16.
	customRegistry := OPPluginRegistry new
		                  add: plugin;
		                  yourself.
	self currentWorld stub displayScaleFactor willReturn: 2.
	[
		hiDpiBrowser := OPProjectBrowser newApplication: SpApplication defaultApplication model: customRegistry.
		extent := hiDpiBrowser iconExtentForPlugins: { plugin }.
		self assert: extent equals: 16 @ 16.
		self assert: (hiDpiBrowser centeredIcon: icon16 inExtent: extent) identicalTo: icon16 ] ensure: [
		self currentWorld recoverFromGHMutation ]
]

{ #category : 'tests' }
OPProjectBrowserTest >> testInitialExtentClampsForStandardAndLargeScreens [

	self assert: (OPProjectBrowser initialExtentForWorldExtent: 2560 @ 1369) equals: 900 @ 520.
	self assert: (OPProjectBrowser initialExtentForWorldExtent: 1280 @ 720) equals: 900 @ 520.
	self assert: (OPProjectBrowser initialExtentForWorldExtent: 900 @ 560) equals: 820 @ 460.
	self assert: (OPProjectBrowser initialExtentForWorldExtent: 600 @ 400) equals: 640 @ 420.
	window := browser asWindow.
	self assert: window isCentered description: 'Project browser window must be configured centered'
]

{ #category : 'tests' }
OPProjectBrowserTest >> testOpenOnStartupSettingAndCheckBoxSync [

	| originalSetting builder settingNode |
	originalSetting := OPProjectBrowser openOnStartup.
	[
		OPProjectBrowser openOnStartup: nil.
		self assert: OPProjectBrowser openOnStartup description: 'openOnStartup must default to true when unset'.
		browser openOnStartupCheckBox state: false.
		self deny: OPProjectBrowser openOnStartup description: 'Unchecking checkbox must update openOnStartup setting to false'.
		browser openOnStartupCheckBox state: true.
		self assert: OPProjectBrowser openOnStartup description: 'Checking checkbox must update openOnStartup setting to true'.

		builder := SettingTreeBuilder new.
		OPProjectBrowser settingsOn: builder.
		settingNode := builder nodeList detect: [ :each | each name = #openOnStartup ].
		self assert: settingNode parentName equals: #openponk.
		self assert: settingNode item target identicalTo: OPProjectBrowser.
		self assert: settingNode item default description: 'Setting default must be true'.
		self assert: settingNode item label equals: 'Open Project Browser on startup' ] ensure: [
		OPProjectBrowser openOnStartup: originalSetting ]
]

{ #category : 'tests' }
OPProjectBrowserTest >> testOpenProjectOpenFromFileAndRecentContextMenu [

	| projectToOpen mockWorkbench returnedWorkbench sourceProject sourceController archiveFile mockOpenPresenter capturedBlock openedFromDialog openedFromFile nilMenu validMenu |
	capturedBlock := nil.
	projectToOpen := OPProject named: 'Browser Opened Project'.
	[
		mockWorkbench := Mock new.
		projectToOpen stub open willReturn: mockWorkbench.
		returnedWorkbench := browser openProject: projectToOpen.
		self assert: returnedWorkbench identicalTo: mockWorkbench.
		self assertCollection: OPProjectStorage default projects includesAll: { projectToOpen }.

		nilMenu := browser projectMenu: browser newMenu for: nil.
		self assertEmpty: nilMenu menuGroups.

		validMenu := browser projectMenu: browser newMenu for: projectToOpen.
		self denyEmpty: validMenu menuGroups.
		validMenu menuGroups first menuItems first action value.
		self denyCollection: OPProjectStorage default projects includesAny: { projectToOpen } ] ensure: [
		OPProjectStorage default ensureRemove: projectToOpen ].

	sourceProject := OPProject named: 'Archive Project'.
	sourceProject addModel: (OPTestContainerModel new
			 name: 'Pkg';
			 yourself).
	sourceProject ensureModelsHaveDiagrams.
	sourceController := OPProjectController forProject: sourceProject.
	archiveFile := FileSystem memory root / 'browser-open.opp'.
	sourceController saveProjectTo: archiveFile.

	(browser stub openProject: Any) will: [ :eachProject | eachProject ].
	openedFromFile := browser openProjectFromFile: archiveFile.
	self assert: openedFromFile name equals: 'Archive Project'.

	mockOpenPresenter := Mock new.
	(StOpenFilePresenter stub newApplication: browser application) willReturn: mockOpenPresenter.
	mockOpenPresenter stub title: Any.
	mockOpenPresenter stub extensions: Any named: Any.
	mockOpenPresenter stub okAction: [ :block | capturedBlock := block ].
	mockOpenPresenter stub open.

	browser openProjectFromFile.
	openedFromDialog := capturedBlock value: archiveFile.
	self assert: openedFromDialog name equals: 'Archive Project'
]

{ #category : 'tests' }
OPProjectBrowserTest >> testOpenRecentButtonActionOpensSelectedProject [
	| testStorage projectA openedProjects |
	testStorage := OPProjectStorage new.
	projectA := OPProject named: 'ProjectA'.
	testStorage add: projectA.
	browser recentList items: testStorage projects.
	browser recentList selectIndex: 1.

	openedProjects := OrderedCollection new.
	(browser stub openProject: Any) will: [ :passedProject |
		openedProjects add: passedProject.
		nil ].

	browser openRecentButton click.
	self assert: openedProjects size equals: 1.
	self assert: openedProjects first equals: projectA
]

{ #category : 'tests' }
OPProjectBrowserTest >> testOpenRecentButtonStateFollowsSelection [

	| testStorage projectA |
	testStorage := OPProjectStorage new.
	projectA := OPProject named: 'ProjectA'.
	testStorage add: projectA.
	browser recentList items: testStorage projects.

	self
		deny: browser openRecentButton isEnabled
		description: 'Open recent button must be disabled before any recent project is selected'.
	browser recentList selectIndex: 1.
	self
		assert: browser openRecentButton isEnabled
		description: 'Open recent button should be enabled when a recent project is selected'.
	browser recentList selectIndex: 0.
	self deny: browser openRecentButton isEnabled description: 'Open recent button must be disabled again when selection is cleared'
]

{ #category : 'tests' }
OPProjectBrowserTest >> testPluginSelectionUpdatesTemplates [

	| plugins firstPlugin secondPlugin |
	plugins := browser pluginsList items.
	self assert: plugins size equals: 2.
	self assertCollection: (plugins collect: #class) hasSameElements: {
			OPTestPlugin.
			OPTestSecondaryPlugin }.
	firstPlugin := plugins first.
	secondPlugin := plugins second.
	browser pluginsList selectItem: firstPlugin.
	self assertCollection: browser templatesList items hasSameElements: firstPlugin projectTemplates.
	browser pluginsList selectItem: secondPlugin.
	self assertCollection: browser templatesList items hasSameElements: secondPlugin projectTemplates
]

{ #category : 'tests' }
OPProjectBrowserTest >> testPluginsAndTemplatesAlignLabelsAcrossDifferentIconSizes [

	| narrowPlugin widePlugin iconlessPlugin mixedRegistry mixedBrowser narrowIcon wideIcon rows labelLeftPositions narrowRow centeredForm wideRow templateRows templateLabelLeftPositions |
	narrowIcon := (Form extent: 11 @ 16 depth: 32)
		              fillColor: Color blue;
		              yourself.
	wideIcon := (Form extent: 18 @ 18 depth: 32)
		            fillColor: Color green;
		            yourself.
	narrowPlugin := OPTestPlugin new.
	narrowPlugin stub icon willReturn: narrowIcon.
	narrowPlugin stub name willReturn: 'Narrow Notation'.
	widePlugin := OPTestSecondaryPlugin new.
	widePlugin stub icon willReturn: wideIcon.
	widePlugin stub name willReturn: 'Wide Notation'.
	iconlessPlugin := OPTestPlugin new.
	iconlessPlugin stub icon willReturn: nil.
	iconlessPlugin stub name willReturn: 'Iconless Notation'.

	mixedRegistry := OPPluginRegistry new
		                 add: narrowPlugin;
		                 add: widePlugin;
		                 add: iconlessPlugin;
		                 yourself.
	mixedBrowser := OPProjectBrowser newApplication: SpApplication defaultApplication model: mixedRegistry.

	rows := self renderedRowsOf: mixedBrowser pluginsList.
	self assert: rows size equals: 3.
	labelLeftPositions := rows collect: [ :eachRow |
		                      (eachRow allMorphs detect: [ :eachSubmorph | eachSubmorph isKindOf: StringMorph ]) bounds left ].
	self assert: labelLeftPositions asSet size equals: 1.

	narrowRow := rows detect: [ :eachRow |
		             (eachRow allMorphs detect: [ :eachSubmorph | eachSubmorph isKindOf: StringMorph ]) contents = 'Narrow Notation' ].
	centeredForm := (narrowRow allMorphs detect: [ :eachSubmorph | eachSubmorph isKindOf: ImageMorph ]) form.
	self assert: centeredForm extent equals: 18 @ 18.
	self assert: (centeredForm colorAt: 0 @ 0) isTransparent description: 'Narrow icon padding must remain transparent'.
	self assert: (centeredForm colorAt: 3 @ 1) equals: Color blue.

	wideRow := rows detect: [ :eachRow |
		           (eachRow allMorphs detect: [ :eachSubmorph | eachSubmorph isKindOf: StringMorph ]) contents = 'Wide Notation' ].
	self assert: (wideRow allMorphs detect: [ :eachSubmorph | eachSubmorph isKindOf: ImageMorph ]) form identicalTo: wideIcon.

	mixedBrowser pluginsList selectItem: widePlugin.
	templateRows := self renderedRowsOf: mixedBrowser templatesList.
	self denyEmpty: templateRows.
	templateLabelLeftPositions := templateRows collect: [ :eachRow |
		                              (eachRow allMorphs detect: [ :eachSubmorph | eachSubmorph isKindOf: StringMorph ]) bounds left ].
	self assert: templateLabelLeftPositions first equals: labelLeftPositions first
]

{ #category : 'tests' }
OPProjectBrowserTest >> testPluginsListInitialized [

	self assert: browser pluginsList class equals: SpTablePresenter.
	self deny: browser pluginsList isShowingColumnHeaders description: 'Plugins table must hide column headers'.
	self assert: browser pluginsList columns size equals: 2.
	self assert: browser pluginsList items size equals: 2.
	self assertCollection: browser pluginsList items hasSameElements: browser pluginRegistry plugins
]

{ #category : 'tests' }
OPProjectBrowserTest >> testPrimaryLabelsAndProjectActionButtonsUseBoldTypography [

	| recentLabelMorph quickStartLabelMorph openRecentMorph openFileMorph createMorph settingsMorph userGuideMorph projectA |
	window := browser open.
	recentLabelMorph := browser recentLabel adapter widget.
	quickStartLabelMorph := browser quickStartLabel adapter widget.
	openRecentMorph := browser openRecentButton adapter widget.
	openFileMorph := browser openFromFileButton adapter widget.
	createMorph := browser createProjectButton adapter widget.
	settingsMorph := browser settingsButton adapter widget.
	userGuideMorph := browser userGuideButton adapter widget.

	self assert: recentLabelMorph fontToUse isBold description: 'Recent Projects heading must use bold typography'.
	self assert: quickStartLabelMorph fontToUse isBold description: 'Quick Start heading must use bold typography'.
	self assert: openRecentMorph font isBold description: 'Open Selected Recent button must use bold typography'.
	self assert: openFileMorph font isBold description: 'Open Project from File button must use bold typography'.
	self assert: createMorph font isBold description: 'Create Project button must use bold typography'.
	self
		deny: (settingsMorph font ifNil: [ settingsMorph theme buttonFont ]) isBold
		description: 'Settings utility button must keep regular typography'.
	self
		deny: (userGuideMorph font ifNil: [ userGuideMorph theme buttonFont ]) isBold
		description: 'User Guide utility button must keep regular typography'.

	projectA := OPProject named: 'BoldStateCheck'.
	browser recentList items: { projectA }.
	browser recentList selectIndex: 1.
	self assert: openRecentMorph labelMorph font isBold description: 'Enabling Open Selected Recent must preserve bold font'.

	browser projectNameInput text: ''.
	browser projectNameInput text: 'Restored Name'.
	self assert: createMorph labelMorph font isBold description: 'Toggling Create Project enablement must preserve bold font'.

	OPIconThemeAdapter useUITheme: PharoLightTheme new during: [ browser refreshTheme ].
	self assert: recentLabelMorph fontToUse isBold description: 'Recent Projects heading must stay bold after theme refresh'.
	self assert: createMorph labelMorph font isBold description: 'Create Project button must stay bold after theme refresh'
]

{ #category : 'tests' }
OPProjectBrowserTest >> testProjectNameInputSubmitCreatesProjectOnlyWhenNonEmpty [

	| openedProjects |
	openedProjects := OrderedCollection new.
	(browser stub openProject: Any) will: [ :passedProject |
			openedProjects add: passedProject.
			nil ].
	window := browser open.

	browser projectNameInput text: ''.
	browser projectNameInput adapter
		keyDown: Character cr
		shift: false
		meta: false
		control: false
		option: false.
	self assertEmpty: openedProjects.

	browser projectNameInput text: 'Submitted Project'.
	browser projectNameInput adapter
		keyDown: Character cr
		shift: false
		meta: false
		control: false
		option: false.
	self assert: openedProjects size equals: 1.
	self assert: openedProjects first name equals: 'Submitted Project'
]

{ #category : 'tests' }
OPProjectBrowserTest >> testProjectNameStripsEmptyPrefixAndExampleTemplateCreation [
	| exampleTemplate stubWorkbench |
	browser projectNameInput text: 'Empty Class Diagram'.
	self assert: browser projectName equals: 'Class Diagram'.
	browser projectNameInput text: 'Custom Project'.
	self assert: browser projectName equals: 'Custom Project'.

	self assert: browser openFromFileButton class equals: SpButtonPresenter.
	self assert: browser quickStartLabel class equals: SpLabelPresenter.
	self assert: browser recentLabel class equals: SpLabelPresenter.

	browser updateTemplatesListFor: nil.
	self assertEmpty: browser templatesList items.
	browser createProject.

	exampleTemplate := OPProjectTemplate new
		name: 'Example Template';
		isExample: true;
		modelFactory: [ OPTestContainerModel new name: 'PreservedExampleName'; yourself ];
		yourself.
	browser templatesList items: { exampleTemplate }.
	browser templatesList selectIndex: 1.

	stubWorkbench := OPWorkbench new.
	stubWorkbench stub showAllElementsInAllDiagrams willReturn: nil.
	(browser stub openProject: Any) willReturn: stubWorkbench.

	browser createProject.
	stubWorkbench should receive showAllElementsInAllDiagrams
]

{ #category : 'tests' }
OPProjectBrowserTest >> testQuickStartRecentActivationContextMenuAndWindowClose [

	| testProject openedProjects openFromFileCalled menu |
	testProject := OPProject named: 'ActivatedProject'.
	openedProjects := OrderedCollection new.
	openFromFileCalled := false.
	(browser stub openProject: Any) will: [ :passedProject |
			openedProjects add: passedProject.
			nil ].
	browser stub openProjectFromFile will: [ openFromFileCalled := true ].

	browser recentList items: { testProject }.
	browser recentList selectIndex: 1.
	menu := browser recentList contextMenu value.
	self denyEmpty: menu menuGroups.
	browser recentList doubleClickAtIndex: 1.
	self assert: openedProjects size equals: 1.
	self assert: openedProjects first identicalTo: testProject.

	browser openFromFileButton click.
	self assert: openFromFileCalled description: 'Clicking openFromFileButton must invoke openProjectFromFile'.

	browser createProjectButton click.
	self assert: openedProjects size equals: 2.

	browser templatesList doubleClickAtIndex: 1.
	self assert: openedProjects size equals: 3.

	browser recoverFromGHMutation.
	window := browser open.
	[
		| openedWorkbench |
		testProject stub open willReturn: Mock new.
		openedWorkbench := browser openProject: testProject.
		self deny: openedWorkbench identicalTo: nil.
		self deny: window isOpen description: 'Opening a project from browser should close the browser window' ] ensure: [
			testProject recoverFromGHMutation.
			OPProjectStorage default ensureRemove: testProject ]
]

{ #category : 'tests' }
OPProjectBrowserTest >> testRecentListDisplaysProjectsWithAndWithoutStorageFile [

	| savedProject unsavedProject testStorage itemStrings |
	testStorage := OPProjectStorage new.
	savedProject := OPProject named: 'SavedPrj'.
	savedProject storageFile: FileSystem memory root / 'saved.opp'.
	unsavedProject := OPProject named: 'UnsavedPrj'.
	testStorage add: savedProject.
	testStorage add: unsavedProject.

	browser recentList items: testStorage projects.
	itemStrings := browser recentList items collect: [ :each | browser recentList displayValueFor: each ].

	self assert: itemStrings size equals: 2.
	self assertCollection: itemStrings hasSameElements: #( 'SavedPrj [saved.opp]' 'UnsavedPrj [in image - unsaved]' )
]

{ #category : 'tests' }
OPProjectBrowserTest >> testRefreshDesktopLogoInstallsLogoFormSet [

	| previousDesktopLogo opLogoMorph |
	previousDesktopLogo := PolymorphSystemSettings desktopLogo.
	opLogoMorph := nil.
	[
		OPIconThemeAdapter useUITheme: PharoLightTheme new during: [
				OPIcons resetIcons.
				opLogoMorph := OPCoreIcons logo asMorph.
				PolymorphSystemSettings desktopLogo: opLogoMorph ].
		OPIconThemeAdapter useUITheme: PharoDarkTheme new during: [
				OPProjectBrowser refreshDesktopLogo.
				self assert: opLogoMorph formSet identicalTo: OPCoreIcons logoFormSet ] ] ensure: [
			PolymorphSystemSettings desktopLogo: previousDesktopLogo.
			OPIcons resetIcons ]
]

{ #category : 'tests' }
OPProjectBrowserTest >> testSettingsButtonAndTipsPresenterPresent [

	| dispatcher executedUris |
	executedUris := OrderedCollection new.
	dispatcher := OPGuideActionDispatcher new.
	(dispatcher stub executeUriString: Any) will: [ :uri |
			executedUris add: uri.
			true ].
	OPGuideActionDispatcher stub new willReturn: dispatcher.
	[
		self assert: browser settingsButton class identicalTo: SpButtonPresenter.
		self assert: browser settingsButton label equals: 'Settings...'.
		self assert: browser tipsPresenter class identicalTo: OPProjectBrowserTipsPresenter.
		browser settingsButton performAction.
		self assertCollection: executedUris hasSameElements: #( 'openponk://action/settings' ) ] ensure: [
		OPGuideActionDispatcher recoverFromGHMutation ]
]

{ #category : 'tests' }
OPProjectBrowserTest >> testStartupGuardsAndRegistration [

	| originalSetting openCalls deferredBlocks |
	originalSetting := OPProjectBrowser openOnStartup.
	openCalls := 0.
	deferredBlocks := OrderedCollection new.
	[
		self
			assert:
			((SessionManager default categoryNamed: #Tools) prioritizedList anySatisfy: [ :each | each handlerId = #OPProjectBrowser ])
			description: 'OPProjectBrowser must be registered in SessionManager Tools category'.

		window := browser open.
		self assert: OPProjectBrowser hasOpenSystemWindows description: 'hasOpenSystemWindows must be true when a window is open'.
		window close.
		window := nil.

		OPProjectBrowser openOnStartup: true.
		self deny: (OPProjectBrowser shouldOpenOnStartup: false) description: 'Must not open when image is not starting'.
		self assert: (OPProjectBrowser shouldOpenOnStartup: true) equals: Smalltalk isInteractive.

		OPProjectBrowser openOnStartup: false.
		self deny: (OPProjectBrowser shouldOpenOnStartup: true) description: 'Must not open when openOnStartup setting is disabled'.
		self assert: OPProjectBrowser openOnStartupIfAppropriate equals: nil.

		(SessionManager default stub addDeferredStartupAction: Any) will: [ :aBlock | deferredBlocks add: aBlock ].
		OPProjectBrowser startUp: true.
		self assertEmpty: deferredBlocks.

		OPProjectBrowser openOnStartup: true.
		OPProjectBrowser startUp: false.
		self assertEmpty: deferredBlocks.

		OPProjectBrowser startUp: true.
		Smalltalk isInteractive ifTrue: [
				self assert: deferredBlocks size equals: 1.
				OPProjectBrowser stub open will: [
						openCalls := openCalls + 1.
						nil ].
				OPProjectBrowser stub hasOpenSystemWindows willReturn: true.
				deferredBlocks first value.
				self assert: openCalls equals: 0.

				OPProjectBrowser stub hasOpenSystemWindows willReturn: false.
				deferredBlocks first value.
				self assert: openCalls equals: 1 ] ] ensure: [
			SessionManager default recoverFromGHMutation.
			OPProjectBrowser recoverFromGHMutation.
			OPProjectBrowser openOnStartup: originalSetting ]
]

{ #category : 'tests' }
OPProjectBrowserTest >> testTemplateSelectionUpdatesProjectNameInput [

	| template |
	self denyEmpty: browser templatesList items.
	template := browser templatesList items last.
	browser templatesList selectItem: template.
	self assert: browser projectNameInput text equals: template name
]

{ #category : 'tests' }
OPProjectBrowserTest >> testTemplatesListInitialized [

	self assert: browser templatesList class equals: SpTablePresenter.
	self deny: browser templatesList isShowingColumnHeaders description: 'Templates table must hide column headers'.
	self assert: browser templatesList columns size equals: 2.
	self denyEmpty: browser templatesList items
]

{ #category : 'tests' }
OPProjectBrowserTest >> testThemeChangeRefreshesProjectBrowserAndWorldBrandingWithoutTouchingUnrelatedDesktopMorphs [

	| projectBrowser browserWindow lightIconForm darkIconForm afterCloseIconForm lightIconBits darkIconBits previousDesktopLogo opLogoMorph unrelatedMorph lightLogoForm darkLogoForm lightLogoBits darkLogoBits |
	previousDesktopLogo := PolymorphSystemSettings desktopLogo.
	opLogoMorph := nil.
	unrelatedMorph := nil.
	browserWindow := nil.
	[
		OPProjectBrowser initialize.
		self deny: (OPProjectBrowser isOpenPonkDesktopLogoMorph: nil) description: 'Nil morph must not match desktop logo'.

		OPIconThemeAdapter useUITheme: PharoLightTheme new during: [
				OPIcons resetIcons.
				opLogoMorph := OPCoreIcons logo asMorph.
				PolymorphSystemSettings desktopLogo: opLogoMorph.
				lightLogoForm := opLogoMorph form asFormOfDepth: 32.
				lightLogoForm unhibernate.
				lightLogoBits := lightLogoForm bits copy.

				projectBrowser := OPProjectBrowser newApplication: OPApplication current.
				browserWindow := projectBrowser open.
				lightIconForm := browserWindow windowIcon asFormOfDepth: 32.
				lightIconForm unhibernate.
				lightIconBits := lightIconForm bits copy ].

		OPIconThemeAdapter useUITheme: PharoDarkTheme new during: [
				OPDiagramTheme announceThemeChanged.
				darkIconForm := browserWindow windowIcon asFormOfDepth: 32.
				darkIconForm unhibernate.
				darkIconBits := darkIconForm bits copy.
				self deny: darkIconBits equals: lightIconBits.
				darkLogoForm := opLogoMorph form asFormOfDepth: 32.
				darkLogoForm unhibernate.
				darkLogoBits := darkLogoForm bits copy.
				self deny: darkLogoBits equals: lightLogoBits.
				self
					assert: (OPProjectBrowser isOpenPonkDesktopLogoMorph: opLogoMorph)
					description: 'Marked OpenPonk desktop logo morph must remain recognized on subsequent theme changes' ].

		browserWindow close.
		"Unrelated desktop logo morph must never be overwritten, and closed browser must stop reacting"
		unrelatedMorph := ((Form extent: 64 @ 64 depth: 32)
			                   fillColor: Color red;
			                   yourself) asMorph.
		PolymorphSystemSettings desktopLogo: unrelatedMorph.
		OPIconThemeAdapter useUITheme: PharoLightTheme new during: [
				OPDiagramTheme announceThemeChanged.
				self assert: unrelatedMorph form extent equals: 64 @ 64.
				self assert: (unrelatedMorph form colorAt: 10 @ 10) equals: Color red.
				afterCloseIconForm := browserWindow windowIcon asFormOfDepth: 32.
				afterCloseIconForm unhibernate.
				self assert: afterCloseIconForm bits copy equals: darkIconBits ] ] ensure: [
			browserWindow ifNotNil: [ browserWindow isOpen ifTrue: [ browserWindow close ] ].
			PolymorphSystemSettings desktopLogo: previousDesktopLogo.
			OPIcons resetIcons ]
]

{ #category : 'tests' }
OPProjectBrowserTest >> testThemeSubscriptionOnUnopenedWindowIsWeak [

	| subscriptions subscription |
	[
		window := browser asWindow.
		window build.
		subscriptions := OPDiagramTheme announcer subscriptions subscriptions select: [ :each | each subscriber == browser ].
		self assert: subscriptions size equals: 1.
		subscription := subscriptions anyOne.
		self assert: subscription class identicalTo: WeakAnnouncementSubscription.
		self assert: subscription announcementClass identicalTo: OPThemeChanged.
		self assert: subscription subscriber identicalTo: browser.
		self assert: subscription action class identicalTo: WeakMessageSend.
		self assert: subscription action receiver identicalTo: browser.
		self assert: subscription action selector equals: #refreshTheme ] ensure: [ OPDiagramTheme announcer unsubscribe: browser ]
]

{ #category : 'tests' }
OPProjectBrowserTest >> testTopUtilityBarTipsAboveMainWorkspaceLayout [

	| checkBoxBounds settingsBounds userGuideBounds tipsBounds recentLabelBounds quickStartLabelBounds recentListBounds pluginsListBounds openFileBounds createButtonBounds |
	window := browser open.
	checkBoxBounds := browser openOnStartupCheckBox adapter widget bounds.
	settingsBounds := browser settingsButton adapter widget bounds.
	userGuideBounds := browser userGuideButton adapter widget bounds.
	tipsBounds := browser tipsPresenter adapter widget bounds.
	recentLabelBounds := browser recentLabel adapter widget bounds.
	quickStartLabelBounds := browser quickStartLabel adapter widget bounds.
	recentListBounds := browser recentList adapter widget bounds.
	pluginsListBounds := browser pluginsList adapter widget bounds.
	openFileBounds := browser openFromFileButton adapter widget bounds.
	createButtonBounds := browser createProjectButton adapter widget bounds.

	self assert: browser defaultKeyboardFocus identicalTo: browser recentList.
	self
		deny: browser openOnStartupCheckBox adapter widget hasKeyboardFocus
		description: 'Opening the Project Browser must not place initial keyboard focus on the startup checkbox'.
	self
		assert: checkBoxBounds bottom <= tipsBounds top
		description: 'Startup checkbox must sit in the top utility bar above the tips bar'.
	self
		assert: settingsBounds bottom <= tipsBounds top
		description: 'Settings button must sit in the top utility bar above the tips bar'.
	self
		assert: userGuideBounds bottom <= tipsBounds top
		description: 'User Guide button must sit in the top utility bar above the tips bar'.
	self assert: tipsBounds bottom <= recentLabelBounds top description: 'Tips bar must sit above the Recent Projects heading'.
	self assert: tipsBounds bottom <= quickStartLabelBounds top description: 'Tips bar must sit above the Quick Start heading'.
	self
		assert: recentListBounds top - recentLabelBounds bottom <= 8
		description: 'Recent Projects label must stay close to the recent projects list'.
	self
		assert: pluginsListBounds top - quickStartLabelBounds bottom <= 8
		description: 'Quick Start label must stay close to the plugins list'.
	self assert: recentListBounds top equals: pluginsListBounds top.
	self
		assert: openFileBounds top > tipsBounds bottom
		description: 'Open Project from File button must sit below the tips bar at the bottom of the workspace'.
	self
		assert: createButtonBounds top > tipsBounds bottom
		description: 'Create Project button must sit below the tips bar at the bottom of the workspace'.
	self assert: openFileBounds bottom equals: createButtonBounds bottom
]

{ #category : 'tests' }
OPProjectBrowserTest >> testUserGuideButtonOpensUserGuide [

	self assert: browser userGuideButton class identicalTo: SpButtonPresenter.
	self assert: browser userGuideButton label equals: 'User Guide'.
	OPUserGuidePresenter stub open willReturn: nil.
	[
		browser userGuideButton performAction.
		OPUserGuidePresenter should receive open ] ensure: [ OPUserGuidePresenter recoverFromGHMutation ]
]

{ #category : 'tests' }
OPProjectBrowserTest >> testWhitespaceOnlyAndEmptyPrefixProjectNamesDisableCreationAndPreventOpening [

	| openedProjects |
	openedProjects := OrderedCollection new.
	(browser stub openProject: Any) will: [ :passedProject |
			openedProjects add: passedProject.
			nil ].

	browser projectNameInput text: 'Empty '.
	self assert: browser projectName equals: ''.
	self deny: browser createProjectButton isEnabled description: 'Create button must be disabled when only Empty prefix remains'.
	browser createProject.
	self assertEmpty: openedProjects.

	browser projectNameInput text: '   '.
	self assert: browser projectName equals: ''.
	self deny: browser createProjectButton isEnabled description: 'Create button must be disabled for whitespace-only project names'.
	browser createProject.
	self assertEmpty: openedProjects.

	browser projectNameInput text: 'Empty   Trimmed Project  '.
	self assert: browser projectName equals: 'Trimmed Project'.
	self
		assert: browser createProjectButton isEnabled
		description: 'Create button must be enabled when trimmed project name is non-empty'.
	browser createProject.
	self assert: openedProjects size equals: 1.
	self assert: openedProjects first name equals: 'Trimmed Project'
]
