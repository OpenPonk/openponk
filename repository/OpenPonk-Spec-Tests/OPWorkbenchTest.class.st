"
Tests top-level workbench initialization, window layout, and active editor coordination.
"
Class {
	#name : 'OPWorkbenchTest',
	#superclass : 'OPAbstractUITest',
	#instVars : [
		'workbench'
	],
	#category : 'OpenPonk-Spec-Tests-Windows',
	#package : 'OpenPonk-Spec-Tests',
	#tag : 'Windows'
}

{ #category : 'running' }
OPWorkbenchTest >> setUp [
	super setUp.
	OPPluginRegistry setDefaultForTesting.
	workbench := OPWorkbench new
]

{ #category : 'running' }
OPWorkbenchTest >> tearDown [
	workbench ifNotNil: [
		workbench close.
		workbench := nil ].
	OPPluginRegistry resetDefault.
	super tearDown
]

{ #category : 'tests' }
OPWorkbenchTest >> testClassQueriesDevelopmentModeAndSettings [

	| originalDevMode settingsBuilder devSettingsBuilder |
	self assert: OPWorkbench initialSidePaneWidth equals: 250.
	self assert: OPWorkbench initialListsWidth equals: 250.
	self assert: OPWorkbench initialFormWidth equals: 250.
	self assert: OPWorkbench initialWidth equals: OPWorkbench initialExtent x.

	settingsBuilder := SettingTreeBuilder new.
	OPWorkbench settingsOn: settingsBuilder.
	self assert: settingsBuilder nodeList size equals: 1.
	self assert: settingsBuilder nodeList first item name equals: #openponk.

	devSettingsBuilder := SettingTreeBuilder new.
	OPWorkbench developerSettingsOn: devSettingsBuilder.
	self assert: devSettingsBuilder nodeList size equals: 2.

	originalDevMode := OPWorkbench isDevelopmentMode.
	[
		OPWorkbench instVarNamed: #isDevelopmentMode put: nil.
		self deny: OPWorkbench isDevelopmentMode description: 'isDevelopmentMode should default to false when nil'.
		OPWorkbench isDevelopmentMode: true.
		self assert: OPWorkbench isDevelopmentMode description: 'isDevelopmentMode should be true after setting'.
		OPWorkbench isDevelopmentMode: false.
		self deny: OPWorkbench isDevelopmentMode description: 'isDevelopmentMode should be false after resetting' ] ensure: [
		OPWorkbench isDevelopmentMode: originalDevMode ]
]

{ #category : 'tests' }
OPWorkbenchTest >> testClosingUnfocusedTabPreservesTopToolbarMenusAndHandlesNoShape [

	| project model diag1 diag2 diag3 editor1 menuNames unboundEditor |
	project := OPProject named: 'Unfocused Close Test'.
	model := OPTestContainerModel new
		         name: 'RootPkg';
		         yourself.
	diag1 := (OPOpenPonkDiagram forModelElement: model)
		         name: 'Main';
		         isOpen: true;
		         isSelected: true;
		         yourself.
	diag2 := (OPOpenPonkDiagram forModelElement: model)
		         name: 'Secondary';
		         isOpen: false;
		         isSelected: false;
		         yourself.
	diag3 := (OPOpenPonkDiagram forModelElement: model)
		         name: 'LazyUnfocused';
		         isOpen: true;
		         isSelected: false;
		         yourself.
	project addModel: model.
	project addDiagram: diag1.
	project addDiagram: diag2.
	project addDiagram: diag3.

	workbench openProject: project.
	editor1 := workbench focusedEditor.
	self assert: editor1 diagramController diagram identicalTo: diag1.

	workbench openEditorOnDiagram: diag2.
	workbench focusEditorOf: diag1.
	self assert: workbench focusedEditor identicalTo: editor1.

	workbench closeEditorOfDiagram: diag2.

	self assert: workbench focusedEditor identicalTo: editor1.
	menuNames := workbench topToolbar menu menuGroups first menuItems collect: #name.
	self assertCollection: menuNames includesAll: #( 'Model' 'Diagram' ).

	workbench closeEditorOfDiagram: diag3.
	self assert: workbench focusedEditor identicalTo: editor1.
	menuNames := workbench topToolbar menu menuGroups first menuItems collect: #name.
	self assertCollection: menuNames includesAll: #( 'Model' 'Diagram' ).

	workbench pageRemoved: workbench newNotebookPage.
	self assert: workbench focusedEditor identicalTo: editor1.

	unboundEditor := OPEditor on: OPTestPlugin new.
	unboundEditor workbench: workbench.
	unboundEditor openEmptyModel: model.
	self assert: unboundEditor diagramController diagramElement isNoShape description: 'Unbound controller must hold OPNoShape'.
	workbench instVarNamed: #focusedEditor put: unboundEditor.
	workbench focusEditorOf: diag1.
	self assert: workbench focusedEditor identicalTo: editor1.
	workbench closedTabOfEditor: unboundEditor whileClosingWorkbench: false.
	self assert: workbench focusedEditor identicalTo: editor1
]

{ #category : 'tests' }
OPWorkbenchTest >> testDeleteDiagramUndoRedoReopensOnlyPreviouslyOpenTab [

	| project model openDiagram closedDiagram secondRegistry |
	secondRegistry := OPPluginRegistry new
		                  add: OPTestPlugin new;
		                  yourself.
	workbench pluginRegistry: secondRegistry.

	project := OPProject named: 'Diagram Undo Test'.
	model := OPTestContainerModel new
		         name: 'RootPkg';
		         yourself.
	openDiagram := (OPOpenPonkDiagram forModelElement: model)
		               name: 'OpenDiagram';
		               isOpen: true;
		               isSelected: true;
		               yourself.
	closedDiagram := (OPOpenPonkDiagram forModelElement: model)
		                 name: 'ClosedDiagram';
		                 isOpen: false;
		                 isSelected: false;
		                 yourself.
	project addModel: model.
	project addDiagram: openDiagram.
	project addDiagram: closedDiagram.

	workbench openProject: project.
	self assert: (workbench pageFor: openDiagram) isNotNil description: 'Open diagram must have an editor tab'.
	self assert: (workbench pageFor: closedDiagram) identicalTo: nil.

	workbench deleteDiagram: openDiagram.
	self denyCollection: project diagrams includesAny: { openDiagram }.
	self assert: (workbench pageFor: openDiagram) identicalTo: nil.
	self assert: workbench projectController canUndo description: 'Deleting a diagram must be undoable'.

	workbench projectController undo.
	self assertCollection: project diagrams includesAll: { openDiagram }.
	self assert: (workbench pageFor: openDiagram) isNotNil description: 'Undoing deletion of an open diagram must reopen its tab'.

	workbench projectController redo.
	self denyCollection: project diagrams includesAny: { openDiagram }.
	self assert: (workbench pageFor: openDiagram) identicalTo: nil.

	workbench projectController undo.
	workbench deleteDiagram: closedDiagram.
	self denyCollection: project diagrams includesAny: { closedDiagram }.

	workbench projectController undo.
	self assertCollection: project diagrams includesAll: { closedDiagram }.
	self assert: (workbench pageFor: closedDiagram) identicalTo: nil
]

{ #category : 'tests' }
OPWorkbenchTest >> testF1ShortcutIsRegisteredAndOpensUserGuideForFocusedPlugin [

	| windowPresenter helpAction testPlugin testEditor |
	workbench := OPWorkbench new.
	windowPresenter := workbench asWindow.
	(OPUserGuidePresenter stub openForPlugin: Any) willReturn: nil.
	[
		helpAction := windowPresenter actions allCommands
			              detect: [ :eachAction | eachAction shortcutKey = KeyboardKey F1 asKeyCombination ]
			              ifNone: [ nil ].
		self assert: helpAction class identicalTo: SpAction.
		self assert: helpAction shortcutKey equals: KeyboardKey F1 asKeyCombination.

		helpAction execute.
		OPUserGuidePresenter should receive openForPlugin: nil.

		testPlugin := OPTestPlugin new.
		testEditor := OPEditor on: testPlugin.
		workbench instVarNamed: #focusedEditor put: testEditor.
		helpAction execute.
		OPUserGuidePresenter should receive openForPlugin: testPlugin ] ensure: [
			OPUserGuidePresenter recoverFromGHMutation.
			OPDiagramTheme announcer unsubscribe: workbench.
			windowPresenter close ]
]

{ #category : 'tests' }
OPWorkbenchTest >> testInitialKeyboardFocusIsOnMenuBar [
	| window activeFocusMorph menuBarMorph mockProjectController mockProject |
	mockProjectController := Mock new.
	mockProject := Mock new.
	mockProjectController stub project willReturn: mockProject.
	workbench instVarNamed: 'projectController' put: mockProjectController.
	window := workbench open.
	activeFocusMorph := window adapter widget activeHand keyboardFocus.
	menuBarMorph := workbench topToolbar menu adapter widget.
	self assert: activeFocusMorph equals: menuBarMorph.
	self deny: activeFocusMorph equals: workbench topToolbar saveButton adapter widget
]

{ #category : 'tests' }
OPWorkbenchTest >> testOpenProjectAndTabTitlesHandleNilModelAndDiagramNames [

	| project model diagram secondRegistry |
	secondRegistry := OPPluginRegistry new
		                  add: OPTestPlugin new;
		                  yourself.
	workbench pluginRegistry: secondRegistry.

	project := OPProject new
		           name: nil;
		           yourself.
	model := OPTestContainerModel new.
	model stub name willReturn: nil.
	project addModel: model.
	project ensureModelsHaveDiagrams.
	diagram := project diagrams first.

	workbench openProject: project.
	self assert: workbench title equals: 'OpenPonk'.
	self assert: (workbench pageFor: diagram) title equals: '[] '.

	project storageFile: FileSystem memory root / 'nil-title.opp'.
	workbench updateTitle.
	self assert: workbench title equals: project storageFile path pathString , ' - OpenPonk'.

	workbench updateTabTitles.
	self assert: (workbench pageFor: diagram) title equals: '[] '
]

{ #category : 'tests' }
OPWorkbenchTest >> testOpenProjectEditorsLifecycleTabUpdatesAndDeletion [

	| project model diag1 diag2 secondRegistry editor1 editor2 page1 updatedProject updatedDiagram |
	self assert: workbench title equals: 'OpenPonk'.
	self assert: workbench projectController identicalTo: nil.
	self assert: workbench focusedEditor identicalTo: nil.

	secondRegistry := OPPluginRegistry new
		                  add: OPTestPlugin new;
		                  yourself.
	workbench pluginRegistry: secondRegistry.
	self assert: workbench pluginRegistry identicalTo: secondRegistry.

	project := OPProject named: 'Workbench Test Project'.
	model := OPTestContainerModel new
		         name: 'RootPkg';
		         yourself.
	diag1 := (OPOpenPonkDiagram forModelElement: model)
		         name: 'MainDiagram';
		         isOpen: true;
		         isSelected: true;
		         yourself.
	diag2 := (OPOpenPonkDiagram forModelElement: model)
		         name: 'SecondDiagram';
		         isOpen: false;
		         isSelected: false;
		         yourself.
	project addModel: model.
	project addDiagram: diag1.
	project addDiagram: diag2.

	workbench openProject: project.
	self assert: workbench workbench identicalTo: workbench.
	self assert: workbench project identicalTo: project.
	self assert: workbench title equals: 'Workbench Test Project - OpenPonk'.

	project storageFile: FileSystem memory root / 'wb-test.opp'.
	workbench updateTitle.
	self assert: workbench title equals: ('{1} - Workbench Test Project - OpenPonk' format: { project storageFile path pathString }).

	editor1 := workbench focusedEditor.
	self assert: editor1 class identicalTo: OPEditor.
	self assert: editor1 diagramController diagram identicalTo: diag1.
	page1 := workbench pageFor: diag1.
	self assert: page1 class identicalTo: SpNotebookPage.
	self assert: page1 presenterProvider value identicalTo: editor1.
	self assert: (workbench pageFor: diag2) identicalTo: nil.

	workbench openEditorOn: model.
	self assert: workbench focusedEditor identicalTo: editor1.

	editor2 := workbench openEditorOnDiagram: diag2.
	self assert: workbench focusedEditor identicalTo: editor2.
	workbench focusEditorOf: diag1.
	self assert: workbench focusedEditor identicalTo: editor1.

	diag1 name: 'RenamedDiagram'.
	workbench updateTabTitle.
	self assert: page1 title equals: '[RenamedDiagram] RootPkg'.

	workbench openFormOn: editor1 diagramController.
	workbench openFormOn: nil.

	workbench closeEditorOfDiagram: diag2.
	self assert: (workbench pageFor: diag2) identicalTo: nil.

	workbench deleteDiagram: diag2.
	self denyCollection: project diagrams includesAny: { diag2 }.

	updatedProject := false.
	updatedDiagram := false.
	workbench when: OPEditorClosed do: [ updatedDiagram := true ] for: self.
	workbench closeEditorOfDiagram: diag1.
	self assert: updatedDiagram description: 'Closing editor tab should announce OPEditorClosed'
]

{ #category : 'tests' }
OPWorkbenchTest >> testPanesRetainWidthOnWorkbenchResize [

	| window initialTreeWidth initialFormWidth mockProjectController mockProject |
	mockProjectController := Mock new.
	mockProject := Mock new.
	mockProjectController stub project willReturn: mockProject.
	workbench instVarNamed: 'projectController' put: mockProjectController.
	window := workbench open.
	window adapter widget extent: 1000 @ 700.
	window adapter widget fullBounds.

	initialTreeWidth := workbench projectTree adapter widget width.
	initialFormWidth := workbench form adapter widget width.

	self assert: initialTreeWidth equals: OPWorkbench initialListsWidth.
	self assert: initialFormWidth equals: OPWorkbench initialFormWidth - 10.

	window adapter widget extent: 1400 @ 700.
	window adapter widget fullBounds.

	self assert: workbench projectTree adapter widget width equals: initialTreeWidth.

	self assert: workbench form adapter widget width equals: initialFormWidth
]

{ #category : 'tests' }
OPWorkbenchTest >> testRedoShortcutDelegatesToUndoManager [

	| mockProjectController mockUndoManager windowPresenter redoAction |
	workbench := OPWorkbench new.
	mockProjectController := Mock new.
	mockUndoManager := Mock new.
	mockProjectController stub undoManager willReturn: mockUndoManager.
	mockUndoManager stub canRedo willReturn: true.
	mockUndoManager stub redo willReturn: nil.
	workbench instVarNamed: 'projectController' put: mockProjectController.

	windowPresenter := workbench asWindow.
	[
		redoAction := windowPresenter actions allCommands
			              detect: [ :eachAction |
			              eachAction shortcutKey = $y actionModifier or: [ eachAction shortcutKey = $z shift actionModifier ] ]
			              ifNone: [ nil ].

		self assert: redoAction class identicalTo: SpAction.
		self
			assertCollection: {
					$y actionModifier.
					$z shift actionModifier }
			includesAll: { redoAction shortcutKey }.
		self assert: redoAction canBeExecuted description: 'Redo action must be enabled when canRedo is true'.
		redoAction execute.
		mockUndoManager should receive redo ] ensure: [ windowPresenter close ]
]

{ #category : 'tests' }
OPWorkbenchTest >> testRenameProjectDialogAndOpenModelAndOpenFromFile [

	| project model openedWb mockRequest capturedAccept mockOpenPresenter capturedOpenBlock archiveFile sourceProject sourceCtrl openedFromFileWb |
	capturedAccept := nil.
	capturedOpenBlock := nil.
	project := OPProject named: 'Before Rename'.
	model := OPTestContainerModel new
		         name: 'ModelA';
		         yourself.
	project addModel: model.
	workbench openProject: project.

	mockRequest := Mock new.
	SpRequestDialog stub new willReturn: mockRequest.
	mockRequest stub title: Any.
	mockRequest stub message: Any.
	mockRequest stub text: Any.
	mockRequest stub validateAnswer: Any.
	mockRequest stub onAccept: [ :block | capturedAccept := block ].
	mockRequest stub openDialog.
	mockRequest stub text willReturn: '  After Rename  '.

	workbench renameProject.
	capturedAccept value.
	self assert: project name equals: 'After Rename'.

	openedWb := OPWorkbench openModel: (OPTestContainerModel new
			             name: 'StandaloneModel';
			             yourself).
	[
		self assert: openedWb project name equals: 'New Project'.
		self assert: openedWb project models size equals: 1 ] ensure: [ openedWb ifNotNil: [ openedWb close ] ].

	sourceProject := OPProject named: 'FromFile Project'.
	sourceProject addModel: (OPTestContainerModel new
			 name: 'FileModel';
			 yourself).
	sourceProject ensureModelsHaveDiagrams.
	sourceCtrl := OPProjectController forProject: sourceProject.
	archiveFile := FileSystem memory root / 'wb-open-from-file.opp'.
	sourceCtrl saveProjectTo: archiveFile.

	mockOpenPresenter := Mock new.
	StOpenFilePresenter stub new willReturn: mockOpenPresenter.
	mockOpenPresenter stub title: Any.
	mockOpenPresenter stub extensions: Any named: Any.
	mockOpenPresenter stub okAction: [ :block | capturedOpenBlock := block ].
	mockOpenPresenter stub open.

	OPProjectController openFromFile.
	openedFromFileWb := capturedOpenBlock value: archiveFile.
	[ self assert: openedFromFileWb project name equals: 'FromFile Project' ] ensure: [
		openedFromFileWb ifNotNil: [ openedFromFileWb close ] ]
]

{ #category : 'tests' }
OPWorkbenchTest >> testReopeningTabDeduplicatesSubscriptionsHandlesNilModelNameAndCloseUnsubscribesUndoManager [

	| project model diagram modelViewModel closedDiagramController tabTitleSubscriptions undoSubscriptions |
	project := OPProject named: 'Subscription Hygiene Test'.
	model := OPTestContainerModel new.
	diagram := (OPOpenPonkDiagram forModelElement: model)
		           name: 'Main';
		           isOpen: true;
		           isSelected: true;
		           yourself.
	project addModel: model.
	project addDiagram: diagram.

	model stub name willReturn: nil.
	[
		workbench openProject: project.
		self assert: (workbench pageFor: diagram) title equals: '[Main] '.
		modelViewModel := workbench projectController viewModelRegistry viewModelFor: model.

		3 timesRepeat: [
				workbench closeEditorOfDiagram: diagram.
				workbench openEditorOnDiagram: diagram ].

		tabTitleSubscriptions := modelViewModel announcer subscriptions subscriptions select: [ :each | each subscriber == workbench ].
		self assert: tabTitleSubscriptions size equals: 1.

		closedDiagramController := workbench focusedEditor diagramController.
		workbench close.

		undoSubscriptions := workbench projectController undoManager announcer subscriptions subscriptions select: [ :each |
			                     each subscriber == closedDiagramController ].
		self assertEmpty: undoSubscriptions.
		tabTitleSubscriptions := modelViewModel announcer subscriptions subscriptions select: [ :each | each subscriber == workbench ].
		self assertEmpty: tabTitleSubscriptions ] ensure: [ model recoverFromGHMutation ]
]

{ #category : 'tests' }
OPWorkbenchTest >> testSaveProjectDelegatesToProjectController [

	| mockProjectController windowPresenter saveAction |
	workbench := OPWorkbench new.

	"Verify that saving without a controller fails explicitly"
	self should: [ workbench saveProject ] raise: AssertionFailure.

	mockProjectController := OPWorkbenchMockProjectController new.
	workbench instVarNamed: 'projectController' put: mockProjectController.

	windowPresenter := workbench asWindow.
	[
		saveAction := windowPresenter actions allCommands
			              detect: [ :eachAction | eachAction shortcutKey = $s actionModifier ]
			              ifNone: [ nil ].

		self assert: saveAction class identicalTo: SpAction.
		self assert: saveAction shortcutKey equals: $s actionModifier.
		self assert: saveAction canBeExecuted description: 'Save action should be enabled when projectController is present'.

		saveAction execute.
		self assert: mockProjectController isSaved description: 'Executing save action must delegate to projectController saveProject' ]
		ensure: [ windowPresenter close ]
]

{ #category : 'tests' }
OPWorkbenchTest >> testSaveProjectShortcutIsRegistered [

	| windowPresenter saveAction |
	workbench := OPWorkbench new.
	windowPresenter := workbench asWindow.
	[
		saveAction := windowPresenter actions allCommands
			              detect: [ :eachAction | eachAction shortcutKey = $s actionModifier ]
			              ifNone: [ nil ].

		self assert: saveAction class identicalTo: SpAction.
		self assert: saveAction shortcutKey equals: $s actionModifier.
		self deny: saveAction canBeExecuted description: 'Save action must be disabled when projectController is nil' ] ensure: [
		windowPresenter close ]
]

{ #category : 'tests' }
OPWorkbenchTest >> testShiftZRedoShortcutShowAllWithSmallCanvasAndTabTitleEdgeCases [

	| project model diagram editor mockProjectController mockUndoManager windowPresenter shiftZRedoAction mockRequest capturedValidator editorsDict orphanDiagram missingPageDiagram dummyPage |
	mockProjectController := Mock new.
	mockUndoManager := Mock new.
	mockProjectController stub undoManager willReturn: mockUndoManager.
	mockUndoManager stub canRedo willReturn: true.
	mockUndoManager stub redo willReturn: nil.
	workbench instVarNamed: #projectController put: mockProjectController.

	windowPresenter := workbench asWindow.
	[
		shiftZRedoAction := windowPresenter actions allCommands detect: [ :eachAction |
			                    eachAction shortcutKey = $z shift actionModifier ].
		self assert: shiftZRedoAction canBeExecuted description: 'Shift+Cmd/Ctrl+Z redo shortcut must be enabled when canRedo is true'.
		shiftZRedoAction execute.
		mockUndoManager should receive redo ] ensure: [ windowPresenter close ].

	workbench := OPWorkbench new.
	project := OPProject named: 'EdgeCases'.
	model := OPTestContainerModel new
		         name: 'Root';
		         yourself.
	model add: OPTestEntityModel new.
	diagram := (OPOpenPonkDiagram forModelElement: model)
		           name: 'Main';
		           yourself.
	project addModel: model.
	project addDiagram: diagram.
	workbench openProject: project.
	editor := workbench focusedEditor.
	editor diagramController canvas extent: 300 @ 300.
	workbench showAllElementsInAllDiagrams.
	editor diagramController canvas announce: (RSExtentChangedEvent new
			 canvas: editor diagramController canvas;
			 yourself).
	editor diagramController canvas announce: (RSExtentChangedEvent new
			 canvas: editor diagramController canvas;
			 yourself).
	self assertEmpty: workbench projectController undoManager undoStack.

	capturedValidator := nil.
	mockRequest := Mock new.
	SpRequestDialog stub new willReturn: mockRequest.
	mockRequest stub title: Any.
	mockRequest stub message: Any.
	mockRequest stub text: Any.
	(mockRequest stub validateAnswer: Any) will: [ :validatorBlock | capturedValidator := validatorBlock ].
	mockRequest stub onAccept: Any.
	mockRequest stub openDialog.
	[
		workbench renameProject.
		self deny: (capturedValidator value: nil) description: 'Nil project name must be rejected'.
		self deny: (capturedValidator value: '   ') description: 'Blank project name must be rejected'.
		self assert: (capturedValidator value: 'Valid') description: 'Non-blank project name must be accepted' ] ensure: [
		SpRequestDialog recoverFromGHMutation ].

	editorsDict := workbench instVarNamed: #editors.
	orphanDiagram := (OPOpenPonkDiagram forModelElement: nil)
		                 name: 'Orphan';
		                 yourself.
	missingPageDiagram := OPOpenPonkDiagram forModelElement: nil.
	dummyPage := workbench newNotebookPage.
	editorsDict at: orphanDiagram put: (Dictionary with: #page -> dummyPage).
	editorsDict at: missingPageDiagram put: Dictionary new.
	[
		workbench updateTabTitles.
		self assert: dummyPage title equals: '[Orphan] ' ] ensure: [
			editorsDict removeKey: orphanDiagram ifAbsent: [ ].
			editorsDict removeKey: missingPageDiagram ifAbsent: [ ] ].

	workbench closedTabOfEditor: editor whileClosingWorkbench: false.
	workbench closedTabOfEditor: editor whileClosingWorkbench: false
]

{ #category : 'tests' }
OPWorkbenchTest >> testShowAllElementsClearsUndoManager [

	| testProject testProjectController activeUndoManager log testCommand |
	testProject := OPProject named: 'Workbench Clear Undo Test'.
	testProjectController := OPProjectController forProject: testProject.
	testProjectController workbench: workbench.
	workbench instVarNamed: 'projectController' put: testProjectController.

	activeUndoManager := testProjectController undoManager.
	log := OrderedCollection new.
	testCommand := OPUndoTestLoggingCommand log: log value: 1.

	activeUndoManager inTransaction: [ activeUndoManager execute: testCommand ].

	self assert: log asArray equals: #( 'execute:1' ).
	self assert: activeUndoManager undoStack size equals: 1.
	self assert: activeUndoManager canUndo description: 'UndoManager should contain commands before showAll'.

	workbench showAllElementsInAllDiagrams.

	self assertEmpty: activeUndoManager undoStack.
	self assertEmpty: activeUndoManager redoStack.
	self deny: activeUndoManager canUndo description: 'UndoManager must be cleared after showAllElementsInAllDiagrams'
]

{ #category : 'tests' }
OPWorkbenchTest >> testThemeAndViewModelSubscriptionsAreWeakAndCloseDetachesProjectState [

	| unopenedWorkbench unopenedWindow project model entity diagram editor canvasPresenter projectViewModel modelViewModel themeSubscriptions titleSubscriptions tabTitleSubscriptions |
	unopenedWorkbench := OPWorkbench new.
	[
		unopenedWindow := unopenedWorkbench asWindow.
		unopenedWindow build.
		themeSubscriptions := OPDiagramTheme announcer subscriptions subscriptions select: [ :each |
			                      each subscriber == unopenedWorkbench ].
		self assert: themeSubscriptions size equals: 1.
		self assert: themeSubscriptions anyOne class identicalTo: WeakAnnouncementSubscription.
		self assert: themeSubscriptions anyOne announcementClass identicalTo: OPThemeChanged.
		self assert: themeSubscriptions anyOne action class identicalTo: WeakMessageSend.
		self assert: themeSubscriptions anyOne action receiver identicalTo: unopenedWorkbench.
		self assert: themeSubscriptions anyOne action selector equals: #refreshTheme ] ensure: [
		OPDiagramTheme announcer unsubscribe: unopenedWorkbench ].

	project := OPProject named: 'Weak Subscription Workbench Project'.
	model := OPTestContainerModel new
		         name: 'RootModel';
		         yourself.
	entity := OPTestEntityModel new
		          name: 'EntityA';
		          yourself.
	model add: entity.
	diagram := (OPOpenPonkDiagram forModelElement: model)
		           name: 'Main';
		           isOpen: true;
		           isSelected: true;
		           yourself.
	project addModel: model.
	project addDiagram: diagram.

	workbench openProject: project.
	editor := workbench focusedEditor.
	canvasPresenter := editor canvasPresenter.
	editor diagramController showInDiagramModel: entity.
	projectViewModel := workbench projectController viewModel.
	modelViewModel := projectViewModel registry viewModelFor: model.

	themeSubscriptions := OPDiagramTheme announcer subscriptions subscriptions select: [ :each | each subscriber == workbench ].
	self assert: themeSubscriptions size equals: 1.
	self assert: themeSubscriptions anyOne class identicalTo: WeakAnnouncementSubscription.

	titleSubscriptions := projectViewModel announcer subscriptions subscriptions select: [ :each | each subscriber == workbench ].
	self assert: titleSubscriptions size equals: 1.
	self assert: titleSubscriptions anyOne class identicalTo: WeakAnnouncementSubscription.
	self assert: titleSubscriptions anyOne action class identicalTo: WeakMessageSend.
	self assert: titleSubscriptions anyOne action selector equals: #updateTitle.

	tabTitleSubscriptions := modelViewModel announcer subscriptions subscriptions select: [ :each | each subscriber == workbench ].
	self assert: tabTitleSubscriptions size equals: 1.
	self assert: tabTitleSubscriptions anyOne class identicalTo: WeakAnnouncementSubscription.
	self assert: tabTitleSubscriptions anyOne action class identicalTo: WeakMessageSend.
	self assert: tabTitleSubscriptions anyOne action selector equals: #updateTabTitle.

	workbench close.

	self assert: diagram roassalShape identicalTo: nil.
	self
		assert: (diagram ownedElements allSatisfy: [ :eachElement | eachElement roassalShape isNil ])
		description: 'Closing workbench must clear Roassal shapes from diagram elements'.
	self assertEmpty: (OPDiagramTheme announcer subscriptions subscriptions select: [ :each |
			 each subscriber == workbench or: [ each subscriber == canvasPresenter ] ]).
	self assertEmpty: (project announcer subscriptions subscriptions select: [ :each | each subscriber == workbench diagramsTree ])
]

{ #category : 'tests' }
OPWorkbenchTest >> testThemeChangeRefreshesWorkbenchToolbarZoomAndEditorsInPlaceAndUnsubscribesOnClose [

	| project container diagram themeWorkbench workbenchWindow editor originalCanvas originalToolbar originalPalette lightIconForm darkIconForm lightIconBits darkIconBits |
	OPPluginRegistry setDefault: (OPPluginRegistry new
			 add: OPTestPlugin new;
			 yourself).
	[
		project := OPProject named: 'Theme Refresh Test'.
		container := OPTestContainerModel new.
		project addModel: container.
		diagram := OPOpenPonkDiagram forModelElement: container.
		project addDiagram: diagram.

		OPIconThemeAdapter useUITheme: PharoLightTheme new during: [
				OPDiagramTheme use: OPDiagramTheme light during: [
						OPIcons resetIcons.
						themeWorkbench := OPWorkbench newApplication: OPApplication current.
						themeWorkbench openProject: project.
						workbenchWindow := themeWorkbench window.
						editor := themeWorkbench focusedEditor.
						originalCanvas := editor canvasPresenter canvas.
						originalToolbar := themeWorkbench topToolbar.
						originalPalette := editor palette.
						lightIconForm := workbenchWindow windowIcon asFormOfDepth: 32.
						lightIconForm unhibernate.
						lightIconBits := lightIconForm bits copy ] ].
		[
			OPIconThemeAdapter useUITheme: PharoDarkTheme new during: [
					OPDiagramTheme use: OPDiagramTheme dark during: [
							OPDiagramTheme announceThemeChanged.
							self assert: editor canvasPresenter canvas identicalTo: originalCanvas.
							self assert: themeWorkbench topToolbar identicalTo: originalToolbar.
							self assert: editor palette identicalTo: originalPalette.
							self assert: originalCanvas color equals: OPDiagramTheme dark canvasColor.
							darkIconForm := workbenchWindow windowIcon asFormOfDepth: 32.
							darkIconForm unhibernate.
							darkIconBits := darkIconForm bits copy.
							self deny: darkIconBits equals: lightIconBits ] ].

			workbenchWindow close.
			OPDiagramTheme use: OPDiagramTheme light during: [
					OPDiagramTheme announceThemeChanged.
					self assert: originalCanvas color equals: OPDiagramTheme dark canvasColor ] ] ensure: [
			workbenchWindow isOpen ifTrue: [ workbenchWindow close ] ] ] ensure: [
			OPPluginRegistry resetDefault.
			OPIcons resetIcons ]
]

{ #category : 'tests' }
OPWorkbenchTest >> testThemeSettingsRegisteredUnderOpenPonk [

	| method pragma builder settingNode choiceValues |
	self
		assert: (OPWorkbench class includesSelector: #themeSettingsOn:)
		description: 'OPWorkbench class must define #themeSettingsOn:'.
	method := OPWorkbench class >> #themeSettingsOn:.
	pragma := method pragmaAt: #systemsettings.
	self assert: pragma selector equals: #systemsettings.
	builder := SettingTreeBuilder new.
	OPWorkbench themeSettingsOn: builder.
	self assert: builder nodeList size equals: 1.
	settingNode := builder nodeList first.
	self assert: settingNode parentName equals: #openponk.
	self assert: settingNode item name equals: #uiThemeClass.
	self assert: settingNode item target identicalTo: PolymorphSystemSettings.
	self
		assert: settingNode item isTransient
		description: 'Mirrored UI theme setting under #openponk must be transient to avoid duplicate startup actions'.
	choiceValues := settingNode item domainValues collect: [ :each | each label -> each realValue ].
	self assertCollection: choiceValues hasSameElements: PolymorphSystemSettings uiThemeClassChoices
]

{ #category : 'tests' }
OPWorkbenchTest >> testThemeSwitchRefreshesEditorCanvasOnlyOnce [

	| project model diagram editor canvasPresenter refreshCount |
	project := OPProject named: 'Single Refresh Test'.
	model := OPTestContainerModel new
		         name: 'Root';
		         yourself.
	diagram := (OPOpenPonkDiagram forModelElement: model)
		           name: 'Main';
		           isOpen: true;
		           isSelected: true;
		           yourself.
	project addModel: model.
	project addDiagram: diagram.
	workbench openProject: project.
	editor := workbench focusedEditor.
	canvasPresenter := editor canvasPresenter.
	refreshCount := 0.
	canvasPresenter stub refreshTheme will: [ refreshCount := refreshCount + 1 ].
	[
		OPDiagramTheme announceThemeChanged.
		canvasPresenter canvas announce: RSThemeChangedEvent new.
		self assert: refreshCount equals: 1 ] ensure: [ canvasPresenter recoverFromGHMutation ]
]

{ #category : 'tests' }
OPWorkbenchTest >> testUndoRedoShortcutsAreRegisteredOnWindow [
	| windowPresenter windowMorph windowKeymaps registeredShortcuts |
	workbench := OPWorkbench new.
	windowPresenter := workbench asWindow.
	windowMorph := windowPresenter build.

	windowKeymaps := windowMorph kmDispatcher directKeymaps.
	registeredShortcuts := windowKeymaps keymaps collect: #shortcut.

	[
		self assert: (registeredShortcuts anySatisfy: [ :eachShortcut |
			eachShortcut matches: { (KeyboardEvent new
				setType: #keyDown
				buttons: (OSPlatform current isMacOS ifTrue: [ 64 ] ifFalse: [ 16 ])
				position: 0 @ 0
				keyValue: $z asciiValue
				charCode: $z asciiValue
				hand: self currentWorld activeHand
				stamp: 0;
				key: (KeyboardKey fromCharacter: $z);
				yourself) } ])
			description: 'Undo shortcut Ctrl+Z must be installed into SpWindowMorph key dispatcher'.

		self assert: (registeredShortcuts anySatisfy: [ :eachShortcut |
			eachShortcut matches: { (KeyboardEvent new
				setType: #keyDown
				buttons: (OSPlatform current isMacOS ifTrue: [ 64 ] ifFalse: [ 16 ])
				position: 0 @ 0
				keyValue: $s asciiValue
				charCode: $s asciiValue
				hand: self currentWorld activeHand
				stamp: 0;
				key: (KeyboardKey fromCharacter: $s);
				yourself) } ])
			description: 'Save shortcut Ctrl+S must be installed into SpWindowMorph key dispatcher'.

		self assert: (registeredShortcuts anySatisfy: [ :eachShortcut |
			eachShortcut matches: { (KeyboardEvent new
				setType: #keyDown
				buttons: (OSPlatform current isMacOS ifTrue: [ 64 ] ifFalse: [ 16 ])
				position: 0 @ 0
				keyValue: $y asciiValue
				charCode: $y asciiValue
				hand: self currentWorld activeHand
				stamp: 0;
				key: (KeyboardKey fromCharacter: $y);
				yourself) } ])
			description: 'Redo shortcut Ctrl+Y must be installed into SpWindowMorph key dispatcher'
	] ensure: [ windowPresenter close ]
]

{ #category : 'tests' }
OPWorkbenchTest >> testUndoShortcutDelegatesToUndoManager [

	| mockProjectController mockUndoManager windowPresenter undoAction |
	workbench := OPWorkbench new.
	mockProjectController := Mock new.
	mockUndoManager := Mock new.
	mockProjectController stub undoManager willReturn: mockUndoManager.
	mockUndoManager stub canUndo willReturn: true.
	mockUndoManager stub undo willReturn: nil.
	workbench instVarNamed: 'projectController' put: mockProjectController.

	windowPresenter := workbench asWindow.
	[
		undoAction := windowPresenter actions allCommands
			              detect: [ :eachAction | eachAction shortcutKey = $z actionModifier ]
			              ifNone: [ nil ].

		self assert: undoAction class identicalTo: SpAction.
		self assert: undoAction shortcutKey equals: $z actionModifier.
		self assert: undoAction canBeExecuted description: 'Undo action must be enabled when canUndo is true'.
		undoAction execute.
		mockUndoManager should receive undo ] ensure: [ windowPresenter close ]
]

{ #category : 'tests' }
OPWorkbenchTest >> testUndoShortcutOnWindowExecutesUndoManager [
	| windowPresenter windowMorph mockProjectController mockUndoManager keyEvent |
	workbench := OPWorkbench new.
	mockProjectController := Mock new.
	mockUndoManager := Mock new.
	mockProjectController stub undoManager willReturn: mockUndoManager.
	mockUndoManager stub canUndo willReturn: true.
	mockUndoManager stub undo willReturn: nil.
	workbench instVarNamed: 'projectController' put: mockProjectController.

	windowPresenter := workbench asWindow.
	windowMorph := windowPresenter build.

	keyEvent := KeyboardEvent new
		setType: #keyDown
		buttons: (OSPlatform current isMacOS ifTrue: [ 64 ] ifFalse: [ 16 ])
		position: 0 @ 0
		keyValue: $z asciiValue
		charCode: $z asciiValue
		hand: self currentWorld activeHand
		stamp: 0;
		key: (KeyboardKey fromCharacter: $z);
		yourself.

	[
		windowMorph handleKeyDown: keyEvent.
		mockUndoManager should receive undo
	] ensure: [ windowPresenter close ]
]

{ #category : 'tests' }
OPWorkbenchTest >> testWorkbenchWindowIsMaximizedWhenOpened [

	| windowPresenter mockProjectController mockProject |
	mockProjectController := Mock new.
	mockProject := Mock new.
	mockProjectController stub project willReturn: mockProject.
	workbench instVarNamed: 'projectController' put: mockProjectController.
	windowPresenter := workbench open.
	self assert: windowPresenter isMaximized description: 'Workbench window must be maximized upon opening'
]

{ #category : 'tests' }
OPWorkbenchTest >> testZoomerSettingsRegisteredUnderOpenPonk [

	| method pragma builder settingNode |
	self
		assert: (OPWorkbench class includesSelector: #zoomerSettingsOn:)
		description: 'OPWorkbench class must define #zoomerSettingsOn:'.
	method := OPWorkbench class >> #zoomerSettingsOn:.
	pragma := method pragmaAt: #systemsettings.
	self assert: pragma selector equals: #systemsettings.
	builder := SettingTreeBuilder new.
	OPWorkbench zoomerSettingsOn: builder.
	self assert: builder nodeList size equals: 1.
	settingNode := builder nodeList first.
	self assert: settingNode parentName equals: #openponk.
	self assert: settingNode item name equals: #open.
	self assert: settingNode item target identicalTo: OPZoomer
]
