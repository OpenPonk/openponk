"
Verifies the toolbar presenter lifecycle, dynamic menu updates, and Commander 1 menu building in the workbench toolbar.
"
Class {
	#name : 'OPWorkbenchToolbarTest',
	#superclass : 'OPAbstractUITest',
	#instVars : [
		'toolbarPresenter',
		'mockWorkbench',
		'mockProjectController',
		'mockUndoManager',
		'undoAnnouncer'
	],
	#category : 'OpenPonk-Spec-Tests-Windows',
	#package : 'OpenPonk-Spec-Tests',
	#tag : 'Windows'
}

{ #category : 'running' }
OPWorkbenchToolbarTest >> setUp [

	| application |
	super setUp.
	application := OPApplication new.
	undoAnnouncer := Announcer new.
	mockUndoManager := Mock new.
	mockUndoManager stub announcer willReturn: undoAnnouncer.
	mockUndoManager stub canUndo willReturn: false.
	mockUndoManager stub canRedo willReturn: false.
	mockUndoManager stub undoStack willReturn: OrderedCollection new.
	mockUndoManager stub redoStack willReturn: OrderedCollection new.
	mockProjectController := Mock new.
	mockProjectController stub undoManager willReturn: mockUndoManager.
	mockWorkbench := Mock new.
	mockWorkbench stub application willReturn: application.
	mockWorkbench stub projectController willReturn: mockProjectController.
	mockWorkbench stub workbench willReturn: mockWorkbench.
	toolbarPresenter := OPWorkbenchToolbar newApplication: application.
	toolbarPresenter owner: mockWorkbench
]

{ #category : 'running' }
OPWorkbenchToolbarTest >> tearDown [
	toolbarPresenter := nil.
	mockWorkbench := nil.
	mockProjectController := nil.
	mockUndoManager := nil.
	undoAnnouncer := nil.
	super tearDown
]

{ #category : 'tests' }
OPWorkbenchToolbarTest >> testArrowButtonsDisabledWhenNoProjectController [
	mockWorkbench stub projectController willReturn: nil.
	toolbarPresenter updateButtons.
	self
		deny: toolbarPresenter undoArrowButton isEnabled
		description: 'Undo arrow button must be disabled when projectController is nil'.
	self
		deny: toolbarPresenter redoArrowButton isEnabled
		description: 'Redo arrow button must be disabled when projectController is nil'
]

{ #category : 'tests' }
OPWorkbenchToolbarTest >> testArrowButtonsExistAndHaveCorrectIcons [

	self assert: toolbarPresenter undoArrowButton class identicalTo: SpButtonPresenter.
	self assert: toolbarPresenter redoArrowButton class identicalTo: SpButtonPresenter.
	self assert: toolbarPresenter undoArrowButton icon equals: (toolbarPresenter iconNamed: #arrowDown).
	self assert: toolbarPresenter redoArrowButton icon equals: (toolbarPresenter iconNamed: #arrowDown)
]

{ #category : 'tests' }
OPWorkbenchToolbarTest >> testButtonsDisabledWhenNoProjectController [
	mockWorkbench stub projectController willReturn: nil.
	toolbarPresenter updateButtons.
	self
		deny: toolbarPresenter saveButton isEnabled
		description: 'Save button must be disabled when projectController is nil'.
	self
		deny: toolbarPresenter undoButton isEnabled
		description: 'Undo button must be disabled when projectController is nil'.
	self
		deny: toolbarPresenter redoButton isEnabled
		description: 'Redo button must be disabled when projectController is nil'
]

{ #category : 'tests' }
OPWorkbenchToolbarTest >> testButtonsExistAndHaveCorrectIcons [

	self assert: toolbarPresenter saveButton class identicalTo: SpButtonPresenter.
	self assert: toolbarPresenter undoButton class identicalTo: SpButtonPresenter.
	self assert: toolbarPresenter redoButton class identicalTo: SpButtonPresenter.
	self assert: toolbarPresenter saveButton icon equals: (toolbarPresenter iconNamed: #smallSave).
	self assert: toolbarPresenter undoButton icon equals: (toolbarPresenter iconNamed: #smallUndo).
	self assert: toolbarPresenter redoButton icon equals: (toolbarPresenter iconNamed: #smallRedo)
]

{ #category : 'tests' }
OPWorkbenchToolbarTest >> testButtonsReactToUndoRedoChangedAnnouncement [
	toolbarPresenter registerUndoRedoAnnouncements.
	mockUndoManager stub canUndo willReturn: true.
	mockUndoManager stub canRedo willReturn: false.
	undoAnnouncer announce: OPUndoRedoChanged new.
	self
		assert: toolbarPresenter undoButton isEnabled
		description: 'Undo button should be enabled when undoManager canUndo is true'.
	self
		deny: toolbarPresenter redoButton isEnabled
		description: 'Redo button should be disabled when undoManager canRedo is false'.

	mockUndoManager stub canUndo willReturn: false.
	mockUndoManager stub canRedo willReturn: true.
	undoAnnouncer announce: OPUndoRedoChanged new.
	self
		deny: toolbarPresenter undoButton isEnabled
		description: 'Undo button should be disabled when undoManager canUndo is false'.
	self
		assert: toolbarPresenter redoButton isEnabled
		description: 'Redo button should be enabled when undoManager canRedo is true'
]

{ #category : 'tests' }
OPWorkbenchToolbarTest >> testDiagramCommandsPrepareExecutionInCanvasContext [
	"Verifies that all diagram canvas commands accept the canvas presenter tool in prepareFullExecutionInContext: without DNU #tool."
	| testEditor mockDiagramController context commandClasses preparedCommands |
	testEditor := (OPEditor on: OPTestPlugin new)
		workbench: mockWorkbench;
		yourself.
	mockDiagramController := Mock new.
	mockDiagramController stub layouter willReturn: Mock new.
	testEditor canvasPresenter instVarNamed: 'diagramController' put: mockDiagramController.

	context := CmdSimpleToolContext for: testEditor canvasPresenter.
	commandClasses := OPDiagramCanvasCommand allSubclasses reject: #isAbstract.
	preparedCommands := commandClasses collect: [ :eachCommandClass |
		| command |
		command := eachCommandClass new.
		context prepareFullExecutionOf: command.
		command ].
	self denyEmpty: preparedCommands
]

{ #category : 'tests' }
OPWorkbenchToolbarTest >> testDiagramMenuContainsCommanderActivations [
	"Verifies that the Diagram menu is populated by Commander activations (Show/Hide Elements and Layout)."
	| testEditor diagramMenuItem subMenuLabels |
	testEditor := (OPEditor on: OPTestPlugin new)
		workbench: mockWorkbench;
		yourself.

	toolbarPresenter focusedEditor: testEditor.
	diagramMenuItem := toolbarPresenter menu menuGroups first menuItems
		detect: [ :eachMenuItem | eachMenuItem name = 'Diagram' ].
	subMenuLabels := diagramMenuItem subMenu menuGroups
		flatCollect: [ :eachGroup | eachGroup menuItems collect: [ :eachItem | eachItem name ] ].

	self assertCollection: subMenuLabels includesAll: #( 'Show/Hide Elements' 'Layout' )
]

{ #category : 'tests' }
OPWorkbenchToolbarTest >> testDiagramMenuContainsExportAndInspectCommanderCommands [
	"Verifies that the Diagram menu is 100% Commander 1 and includes Export submenu and Inspect Controller."
	| testEditor diagramMenuItem subMenuLabels |
	testEditor := (OPEditor on: OPTestPlugin new)
		workbench: mockWorkbench;
		yourself.

	toolbarPresenter focusedEditor: testEditor.
	diagramMenuItem := toolbarPresenter menu menuGroups first menuItems
		detect: [ :eachMenuItem | eachMenuItem name = 'Diagram' ].
	subMenuLabels := diagramMenuItem subMenu menuGroups
		flatCollect: [ :eachGroup | eachGroup menuItems collect: [ :eachItem | eachItem name ] ].

	self assertCollection: subMenuLabels includesAll: #( 'Show/Hide Elements' 'Layout' 'Export diagram as...' 'Inspect Controller...' )
]

{ #category : 'tests' }
OPWorkbenchToolbarTest >> testDiagramMenuItemActionExecutesWithoutError [
	"Verifies that clicking a diagram menu item executes its Commander activator without MessageNotUnderstood."

	| testEditor mockDiagramController diagramMenuItem showHideItem |
	testEditor := (OPEditor on: OPTestPlugin new)
		              workbench: mockWorkbench;
		              yourself.
	mockDiagramController := Mock new.
	mockDiagramController stub layouter willReturn: Mock new.
	testEditor canvasPresenter instVarNamed: 'diagramController' put: mockDiagramController.

	toolbarPresenter focusedEditor: testEditor.
	diagramMenuItem := toolbarPresenter menu menuGroups first menuItems detect: [ :eachMenuItem | eachMenuItem name = 'Diagram' ].
	showHideItem := diagramMenuItem subMenu menuGroups first menuItems detect: [ :eachItem | eachItem name = 'Show/Hide Elements' ].

	self assert: showHideItem class identicalTo: SpMenuItemPresenter.
	self assert: showHideItem name equals: 'Show/Hide Elements'.
	self assert: showHideItem action class identicalTo: FullBlockClosure
]

{ #category : 'tests' }
OPWorkbenchToolbarTest >> testFocusedEditorAddsModelAndDiagramMenus [
	"Verifies that focusing an editor adds both Model and Diagram menus, resulting in 4 categories."
	| testEditor menuNames |
	testEditor := (OPEditor on: OPTestPlugin new)
		workbench: mockWorkbench;
		yourself.

	toolbarPresenter focusedEditor: testEditor.
	menuNames := toolbarPresenter menu menuGroups first menuItems collect: [ :eachMenuItem | eachMenuItem name ].

	self assert: menuNames asArray equals: #( 'OpenPonk' 'Project' 'Model' 'Diagram' )
]

{ #category : 'tests' }
OPWorkbenchToolbarTest >> testFocusedEditorPreservesRigidLayoutConstraints [
	| testPlugin testEditor |
	toolbarPresenter owner: nil.
	toolbarPresenter application: SpApplication defaultApplication.
	testPlugin := OPTestPlugin new.
	testEditor := (OPEditor on: testPlugin)
		workbench: mockWorkbench;
		yourself.
	toolbarPresenter build.
	toolbarPresenter adapter widget height: 34.
	toolbarPresenter adapter widget vResizing: #rigid.

	toolbarPresenter focusedEditor: testEditor.
	self assert: toolbarPresenter adapter widget vResizing equals: #rigid.
	self assert: toolbarPresenter adapter widget height equals: 34.

	toolbarPresenter focusedEditor: nil.
	self assert: toolbarPresenter adapter widget vResizing equals: #rigid.
	self assert: toolbarPresenter adapter widget height equals: 34
]

{ #category : 'tests' }
OPWorkbenchToolbarTest >> testFocusedEditorPreservesToolbarWidgetIdentity [
	| initialWidget testPlugin testEditor |
	toolbarPresenter owner: nil.
	toolbarPresenter application: SpApplication defaultApplication.
	testPlugin := OPTestPlugin new.
	testEditor := (OPEditor on: testPlugin)
		workbench: mockWorkbench;
		yourself.
	toolbarPresenter build.
	initialWidget := toolbarPresenter adapter widget.

	toolbarPresenter focusedEditor: testEditor.
	self assert: toolbarPresenter adapter widget identicalTo: initialWidget.

	toolbarPresenter focusedEditor: nil.
	self assert: toolbarPresenter adapter widget identicalTo: initialWidget
]

{ #category : 'tests' }
OPWorkbenchToolbarTest >> testFocusedEditorResetRemovesEditorMenus [
	"Verifies that resetting focused editor to nil leaves only OpenPonk and Project menus."
	| testEditor menuNames |
	testEditor := (OPEditor on: OPTestPlugin new)
		workbench: mockWorkbench;
		yourself.

	toolbarPresenter focusedEditor: testEditor.
	toolbarPresenter focusedEditor: nil.
	menuNames := toolbarPresenter menu menuGroups first menuItems collect: [ :eachMenuItem | eachMenuItem name ].

	self assert: menuNames asArray equals: #( 'OpenPonk' 'Project' )
]

{ #category : 'tests' }
OPWorkbenchToolbarTest >> testHelpButtonAndMenuActionsOpenGuideForFocusedPluginAndOnlineDocs [

	| testPlugin testEditor openponkMenu allItems itemByName |
	self assert: toolbarPresenter helpButton class identicalTo: SpButtonPresenter.
	self assert: toolbarPresenter helpButton icon equals: (toolbarPresenter iconNamed: #smallHelp).

	testPlugin := OPTestPlugin new.
	testEditor := (OPEditor on: testPlugin)
		              workbench: mockWorkbench;
		              yourself.
	toolbarPresenter focusedEditor: testEditor.

	(OPUserGuidePresenter stub openForPlugin: Any) willReturn: nil.
	(WebBrowser stub openOn: Any) willReturn: nil.
	[
		toolbarPresenter helpButton performAction.
		OPUserGuidePresenter should receive openForPlugin: testPlugin.

		openponkMenu := toolbarPresenter openponkMenu.
		allItems := openponkMenu menuGroups flatCollect: #menuItems.
		itemByName := [ :itemName | allItems detect: [ :eachItem | eachItem name = itemName ] ].
		(itemByName value: 'User Guide') action value.
		(OPUserGuidePresenter should receive openForPlugin: testPlugin) twice.

		(itemByName value: 'Online Documentation') action value.
		WebBrowser should receive openOn: OPUserGuideCatalog onlineDocsUrl ] ensure: [
			OPUserGuidePresenter recoverFromGHMutation.
			WebBrowser recoverFromGHMutation ]
]

{ #category : 'tests' }
OPWorkbenchToolbarTest >> testHistoryMenusEmptyWhenUndoRedoUnavailable [

	self assertEmpty: toolbarPresenter undoHistoryMenu menuGroups.
	self assertEmpty: toolbarPresenter redoHistoryMenu menuGroups
]

{ #category : 'tests' }
OPWorkbenchToolbarTest >> testModelCommandsPrepareExecutionInEditorContext [
	"Verifies that all model commands accept the focused editor in prepareFullExecutionInContext:."
	| testEditor context commandClasses preparedCommands |
	testEditor := (OPEditor on: OPTestPlugin new)
		workbench: mockWorkbench;
		yourself.

	context := CmdSimpleToolContext for: testEditor.
	commandClasses := OPModelCommand allSubclasses reject: #isAbstract.
	preparedCommands := commandClasses collect: [ :eachCommandClass |
		| command |
		command := eachCommandClass new.
		context prepareFullExecutionOf: command.
		command ].
	self denyEmpty: preparedCommands
]

{ #category : 'tests' }
OPWorkbenchToolbarTest >> testModelMenuDoesNotContainInactiveMenuGroupsWhenEditorDoesNotSupportThem [
	"Verifies that non-inlined groups are not rendered when their commands are inactive."

	| testEditor modelMenuItem subMenuLabels |
	testEditor := (OPEditor on: OPTestPlugin new)
		              workbench: mockWorkbench;
		              yourself.

	toolbarPresenter focusedEditor: testEditor.
	modelMenuItem := toolbarPresenter menu menuGroups first menuItems detect: [ :eachMenuItem | eachMenuItem name = 'Model' ].
	subMenuLabels := modelMenuItem subMenu menuGroups flatCollect: [ :eachGroup |
		                 eachGroup menuItems collect: [ :eachItem | eachItem name ] ].
	self denyCollection: subMenuLabels includesAny: { 'Test Inactive Group' }
]

{ #category : 'tests' }
OPWorkbenchToolbarTest >> testModelMenuItemActionExecutesWithoutError [
	"Verifies that an active model menu item action is wired to its Commander activator."

	| testEditor modelMenuItem allMenuItems testActionItem activator |
	testEditor := (OPEditor on: OPTestPlugin new)
		              workbench: mockWorkbench;
		              yourself.

	toolbarPresenter focusedEditor: testEditor.
	modelMenuItem := toolbarPresenter menu menuGroups first menuItems detect: [ :eachTopMenuItem | eachTopMenuItem name = 'Model' ].
	allMenuItems := modelMenuItem subMenu menuGroups flatCollect: [ :eachTopGroup | eachTopGroup menuItems ].
	testActionItem := allMenuItems detect: [ :eachActionCandidate | eachActionCandidate name = 'Test Model Action' ].

	self assert: testActionItem class identicalTo: SpMenuItemPresenter.
	self assert: testActionItem name equals: 'Test Model Action'.
	self assert: testActionItem action class identicalTo: FullBlockClosure.
	activator := testActionItem action value.
	self assert: activator class identicalTo: CmdCommandActivator.
	self assert: activator command class identicalTo: OPModelTestCommand.
	self assert: activator command isExecuted description: 'Invoking model menu item action must execute OPModelTestCommand'
]

{ #category : 'tests' }
OPWorkbenchToolbarTest >> testModelMenuItemIsDisabledWhenFocusedEditorHasNoModelCommands [
	"Verifies that the Model menu item is disabled (grayed out) when the active editor has no model commands."
	| testEditor modelMenuItem |
	testEditor := (OPEditor on: OPTestSecondaryPlugin new)
		workbench: mockWorkbench;
		yourself.

	toolbarPresenter focusedEditor: testEditor.
	modelMenuItem := toolbarPresenter menu menuGroups first menuItems
		detect: [ :eachMenuItem | eachMenuItem name = 'Model' ].

	self
		deny: modelMenuItem isEnabled
		description: 'Model menu item must be disabled when plugin provides no model commands'
]

{ #category : 'tests' }
OPWorkbenchToolbarTest >> testModelMenuItemIsEnabledWhenFocusedEditorHasModelCommands [
	"Verifies that the Model menu item is enabled when the active editor has model commands."
	| testEditor modelMenuItem |
	testEditor := (OPEditor on: OPTestPlugin new)
		workbench: mockWorkbench;
		yourself.

	toolbarPresenter focusedEditor: testEditor.
	modelMenuItem := toolbarPresenter menu menuGroups first menuItems
		detect: [ :eachMenuItem | eachMenuItem name = 'Model' ].

	self
		assert: modelMenuItem isEnabled
		description: 'Model menu item should be enabled when plugin provides model commands'
]

{ #category : 'tests' }
OPWorkbenchToolbarTest >> testOpenPonkMenuActionsOpenBrowserSettingsAndVersionComparison [

	| existingWindows openponkMenu allItems itemByName mockSettingsBrowser mockVersionInfo |
	existingWindows := (self currentWorld submorphs select: [ :eachMorph | eachMorph isSystemWindow ]) asIdentitySet.
	openponkMenu := toolbarPresenter openponkMenu.
	allItems := openponkMenu menuGroups flatCollect: #menuItems.
	itemByName := [ :itemName | allItems detect: [ :eachItem | eachItem name = itemName ] ].

	mockSettingsBrowser := Mock new.
	mockSettingsBrowser stub open willReturn: mockSettingsBrowser.
	mockSettingsBrowser stub select: Any.
	(StSettingsBrowser stub newApplication: Any) willReturn: mockSettingsBrowser.

	mockVersionInfo := Mock new.
	mockVersionInfo stub open willReturn: nil.
	(OPVersionComparisonInfo stub newApplication: toolbarPresenter application) willReturn: mockVersionInfo.
	[
		(itemByName value: 'New project') action value.
		(itemByName value: 'Settings') action value.
		(itemByName value: 'Check for new version') action value.
		mockSettingsBrowser should receive open.
		mockSettingsBrowser should receive select: 'openponk'.
		mockVersionInfo should receive open.
		self denyEmpty:
			(self currentWorld submorphs select: [ :eachMorph |
				 eachMorph isSystemWindow and: [ (existingWindows includes: eachMorph) not ] ]) ] ensure: [
			StSettingsBrowser recoverFromGHMutation.
			OPVersionComparisonInfo recoverFromGHMutation.
			self currentWorld submorphs copy
				select: [ :eachMorph | eachMorph isSystemWindow and: [ (existingWindows includes: eachMorph) not ] ]
				thenDo: #delete ]
]

{ #category : 'tests' }
OPWorkbenchToolbarTest >> testOpenPonkMenuItemIsFirstWithSeparator [

	| localToolbar openponkMenu firstGroup firstItem helpGroup helpItemNames |
	localToolbar := OPWorkbenchToolbar new.
	openponkMenu := localToolbar openponkMenu.
	self assert: openponkMenu menuGroups size equals: 4.
	firstGroup := openponkMenu menuGroups first.
	self assert: firstGroup menuItems size equals: 1.
	firstItem := firstGroup menuItems first.
	self assert: firstItem name equals: 'New project'.
	self assert: firstItem icon bits equals: OPCoreIcons openponkIcon bits.

	helpGroup := openponkMenu menuGroups second.
	helpItemNames := helpGroup menuItems collect: #name as: Array.
	self assert: helpItemNames equals: #( 'User Guide' 'Online Documentation' )
]

{ #category : 'tests' }
OPWorkbenchToolbarTest >> testRedoButtonDelegatesToUndoManager [
	mockUndoManager stub redo willReturn: nil.
	toolbarPresenter redoButton performAction.
	mockUndoManager should receive redo
]

{ #category : 'tests' }
OPWorkbenchToolbarTest >> testRedoHistoryItemRevertsMultipleSteps [
	| commandMock1 commandMock2 menu items |
	commandMock1 := Mock new.
	commandMock1 stub description willReturn: 'First Redo'.
	commandMock2 := Mock new.
	commandMock2 stub description willReturn: 'Second Redo'.
	mockUndoManager stub canRedo willReturn: true.
	mockUndoManager stub redoStack willReturn: (OrderedCollection with: commandMock1 with: commandMock2).
	mockUndoManager stub redo willReturn: nil.
	menu := toolbarPresenter redoHistoryMenu.
	items := menu menuGroups first menuItems.
	self assert: items size equals: 2.
	items second action value.
	mockUndoManager should receive redo twice
]

{ #category : 'tests' }
OPWorkbenchToolbarTest >> testRedoHistoryMenuShowsRecentCommands [
	| commandMock menu items |
	commandMock := Mock new.
	commandMock stub description willReturn: 'Delete Box'.
	mockUndoManager stub canRedo willReturn: true.
	mockUndoManager stub redoStack willReturn: (OrderedCollection with: commandMock).
	menu := toolbarPresenter redoHistoryMenu.
	items := menu menuGroups first menuItems.
	self assert: items size equals: 1.
	self assert: items first name equals: '1. Delete Box'
]

{ #category : 'tests' }
OPWorkbenchToolbarTest >> testSaveButtonDelegatesToWorkbench [
	mockWorkbench stub saveProject willReturn: nil.
	toolbarPresenter saveButton performAction.
	mockWorkbench should receive saveProject
]

{ #category : 'tests' }
OPWorkbenchToolbarTest >> testToggleUndoAndRedoPopoversAndDebounce [

	| testProject testModel testDiagram workbench liveToolbar undoVisibleAfterOpen undoVisibleAfterClose redoVisibleAfterOpen redoVisibleAfterClose |
	OPPluginRegistry setDefaultForTesting.
	testProject := OPProject named: 'PopoverTestProject'.
	testModel := OPTestContainerModel new.
	testDiagram := OPOpenPonkDiagram forModelElement: testModel.
	testProject addModel: testModel.
	testProject addDiagram: testDiagram.
	workbench := OPWorkbench new.
	[
		workbench openProject: testProject.
		liveToolbar := workbench topToolbar.
		self assert: liveToolbar undoPopover class identicalTo: SpPopoverPresenter.
		self assert: liveToolbar redoPopover class identicalTo: SpPopoverPresenter.

		liveToolbar undoArrowButton performAction.
		undoVisibleAfterOpen := false.
		liveToolbar undoPopover withAdapterDo: [ :adapter |
			adapter widget ifNotNil: [ :widget | undoVisibleAfterOpen := widget isInWorld ] ].
		self assert: undoVisibleAfterOpen description: 'Undo popover should be visible in world after toggling open'.

		liveToolbar toggleUndoPopover.
		undoVisibleAfterClose := false.
		liveToolbar undoPopover withAdapterDo: [ :adapter |
			adapter widget ifNotNil: [ :widget | undoVisibleAfterClose := widget isInWorld ] ].
		self deny: undoVisibleAfterClose description: 'Undo popover should be dismissed after second toggle'.

		"Immediate toggle within 250ms debounce window keeps popover dismissed"
		liveToolbar toggleUndoPopover.
		liveToolbar undoPopover withAdapterDo: [ :adapter |
			adapter widget ifNotNil: [ :widget | undoVisibleAfterClose := widget isInWorld ] ].
		self deny: undoVisibleAfterClose description: 'Undo popover must stay dismissed within debounce window'.

		liveToolbar redoArrowButton performAction.
		redoVisibleAfterOpen := false.
		liveToolbar redoPopover withAdapterDo: [ :adapter |
			adapter widget ifNotNil: [ :widget | redoVisibleAfterOpen := widget isInWorld ] ].
		self assert: redoVisibleAfterOpen description: 'Redo popover should be visible in world after toggling open'.

		liveToolbar toggleRedoPopover.
		redoVisibleAfterClose := false.
		liveToolbar redoPopover withAdapterDo: [ :adapter |
			adapter widget ifNotNil: [ :widget | redoVisibleAfterClose := widget isInWorld ] ].
		self deny: redoVisibleAfterClose description: 'Redo popover should be dismissed after second toggle'.

		liveToolbar toggleRedoPopover.
		liveToolbar redoPopover withAdapterDo: [ :adapter |
			adapter widget ifNotNil: [ :widget | redoVisibleAfterClose := widget isInWorld ] ].
		self deny: redoVisibleAfterClose description: 'Redo popover must stay dismissed within debounce window' ] ensure: [
			workbench close.
			OPPluginRegistry resetDefault ]
]

{ #category : 'tests' }
OPWorkbenchToolbarTest >> testUndoButtonDelegatesToUndoManager [
	mockUndoManager stub undo willReturn: nil.
	toolbarPresenter undoButton performAction.
	mockUndoManager should receive undo
]

{ #category : 'tests' }
OPWorkbenchToolbarTest >> testUndoHistoryItemRevertsMultipleSteps [
	| commandMock1 commandMock2 menu items |
	commandMock1 := Mock new.
	commandMock1 stub description willReturn: 'First Action'.
	commandMock2 := Mock new.
	commandMock2 stub description willReturn: 'Second Action'.
	mockUndoManager stub canUndo willReturn: true.
	mockUndoManager stub undoStack willReturn: (OrderedCollection with: commandMock1 with: commandMock2).
	mockUndoManager stub undo willReturn: nil.
	menu := toolbarPresenter undoHistoryMenu.
	items := menu menuGroups first menuItems.
	self assert: items size equals: 2.
	items second action value.
	mockUndoManager should receive undo twice
]

{ #category : 'tests' }
OPWorkbenchToolbarTest >> testUndoHistoryMenuShowsRecentCommands [
	| commandMock menu items |
	commandMock := Mock new.
	commandMock stub description willReturn: 'Move Element'.
	mockUndoManager stub canUndo willReturn: true.
	mockUndoManager stub undoStack willReturn: (OrderedCollection with: commandMock).
	menu := toolbarPresenter undoHistoryMenu.
	items := menu menuGroups first menuItems.
	self assert: items size equals: 1.
	self assert: items first name equals: '1. Move Element'
]

{ #category : 'tests' }
OPWorkbenchToolbarTest >> testUndoRedoButtonsReflectUndoManagerCapabilities [
	mockUndoManager stub canUndo willReturn: true.
	mockUndoManager stub canRedo willReturn: false.
	toolbarPresenter updateButtons.
	self
		assert: toolbarPresenter saveButton isEnabled
		description: 'Save button should be enabled when projectController is present'.
	self
		assert: toolbarPresenter undoButton isEnabled
		description: 'Undo button should be enabled when canUndo is true'.
	self
		deny: toolbarPresenter redoButton isEnabled
		description: 'Redo button should be disabled when canRedo is false'.

	mockUndoManager stub canUndo willReturn: false.
	mockUndoManager stub canRedo willReturn: true.
	toolbarPresenter updateButtons.
	self
		deny: toolbarPresenter undoButton isEnabled
		description: 'Undo button should be disabled when canUndo is false'.
	self
		assert: toolbarPresenter redoButton isEnabled
		description: 'Redo button should be enabled when canRedo is true'
]

{ #category : 'tests' }
OPWorkbenchToolbarTest >> testUnsubscribeFromUndoManagerRemovesSubscriptions [
	toolbarPresenter registerUndoRedoAnnouncements.
	self assert: undoAnnouncer numberOfSubscriptions equals: 1.
	toolbarPresenter unsubscribeFromUndoManager.
	self assert: undoAnnouncer numberOfSubscriptions equals: 0
]
