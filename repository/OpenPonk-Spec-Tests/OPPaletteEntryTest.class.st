"
Tests tool palette entry creation, icon bindings, and active tool switching in the diagram editor.
"
Class {
	#name : 'OPPaletteEntryTest',
	#superclass : 'OPAbstractUITest',
	#category : 'OpenPonk-Spec-Tests-Palettes',
	#package : 'OpenPonk-Spec-Tests',
	#tag : 'Palettes'
}

{ #category : 'tests' }
OPPaletteEntryTest >> testDefaultActionSelectsEntryInPalette [

	| palette entry |
	palette := OPPalette new.
	entry := palette newCreationEntry: [ OPTestEntityController new ].

	self assert: entry palette identicalTo: palette.
	entry performAction.

	self assert: palette selectedTool identicalTo: entry tool.
	self assert: entry state description: 'Default action should select the palette entry'
]

{ #category : 'tests' }
OPPaletteEntryTest >> testPaletteIconCollectorCoversAllPaletteBuilderMethodsAndUpdatesIconsInPlace [

	| palette controller collector iconsByLabel entryA entryB emptyPalette |
	emptyPalette := OPPalette newApplication: OPApplication current.
	emptyPalette refreshIcons.

	palette := OPPalette newApplication: OPApplication current.
	controller := OPTestDiagramController new.
	controller canvasPresenter: OPHeadlessCanvasPresenter new.
	collector := OPPaletteIconCollector new
		             palette: palette;
		             yourself.
	(collector newCreationEntry: [ OPTestEntityController new ])
		label: 'EntryA';
		icon: OPCoreIcons opDiagramIcon;
		shortcut: $a asShortcut;
		whenCreated: [ :created | created ].
	(collector newCreationTool: [ OPTestEntityController new ])
		label: 'ToolB';
		icon: (collector iconNamed: #checkBoxOff).
	collector newCreationTool: 'DirectNode' factory: [ OPTestEntityController new ] icon: OPCoreIcons opShowLabelsIcon.
	collector newSeparator.
	(collector newConnectionCreationEntry: [ OPTestRelationController new ])
		label: 'ConnEntry';
		icon: OPCoreIcons opHideLabelsIcon.
	(collector newConnectionCreationTool: [ OPTestRelationController new ])
		label: 'ConnTool';
		icon: OPCoreIcons opHideSomeLabelsIcon.
	collector newConnectionCreationTool: 'DirectConn' factory: [ OPTestRelationController new ] icon: OPCoreIcons openponkIcon.

	iconsByLabel := collector iconsByLabel.
	self assertCollection: iconsByLabel keys hasSameElements: #( 'EntryA' 'ToolB' 'DirectNode' 'ConnEntry' 'ConnTool' 'DirectConn' ).

	OPIconThemeAdapter useUITheme: PharoLightTheme new during: [
			OPIcons resetIcons.
			palette createPaletteFor: controller.
			entryA := palette newCreationEntry: [ OPTestEntityController new ].
			entryA
				label: 'Entity';
				icon: OPCoreIcons opDiagramIcon.
			entryB := palette entries detect: [ :each | each label = 'Select' ].
			self assert: entryB iconBlock isNotNil description: 'Select entry must use an iconBlock' ].

	OPIconThemeAdapter useUITheme: PharoDarkTheme new during: [
			OPIcons resetIcons.
			palette refreshIcons.
			self assert: entryB icon equals: OPCoreIcons opSelectIcon ]
]

{ #category : 'tests' }
OPPaletteEntryTest >> testRefreshIconsUpdatesExistingPaletteEntriesInPlaceWithoutRebuildingLayout [

	| palette diagramController originalEntries originalSelectEntry originalBoundaryEntry originalEntityEntry lightForm darkForm lightBoundaryBits darkBoundaryBits |
	palette := OPPalette newApplication: OPApplication current.
	diagramController := OPTestDiagramController new.
	diagramController canvasPresenter: OPHeadlessCanvasPresenter new.
	(diagramController stub initializePalette: Any) will: [ :aPalette |
			(aPalette newCreationEntry: [ OPTestEntityController new ])
				label: 'Entity';
				icon: OPCoreIcons opDiagramIcon ].

	OPIconThemeAdapter useUITheme: PharoLightTheme new during: [
			OPIcons resetIcons.
			palette createPaletteFor: diagramController.
			originalEntries := palette entries copy.
			originalSelectEntry := originalEntries detect: [ :each | each label = 'Select' ].
			originalBoundaryEntry := originalEntries detect: [ :each | each label = 'Boundary' ].
			originalEntityEntry := originalEntries detect: [ :each | each label = 'Entity' ].
			lightForm := originalBoundaryEntry icon asFormOfDepth: 32.
			lightForm unhibernate.
			lightBoundaryBits := lightForm bits copy ].

	OPIconThemeAdapter useUITheme: PharoDarkTheme new during: [
			OPIcons resetIcons.
			palette refreshIcons.
			self assert: palette entries size equals: originalEntries size.
			self assert: (palette entries detect: [ :each | each label = 'Select' ]) identicalTo: originalSelectEntry.
			self assert: (palette entries detect: [ :each | each label = 'Boundary' ]) identicalTo: originalBoundaryEntry.
			self assert: (palette entries detect: [ :each | each label = 'Entity' ]) identicalTo: originalEntityEntry.
			self assert: originalEntityEntry icon identicalTo: OPCoreIcons opDiagramIcon.
			darkForm := originalBoundaryEntry icon asFormOfDepth: 32.
			darkForm unhibernate.
			darkBoundaryBits := darkForm bits copy.
			self deny: darkBoundaryBits equals: lightBoundaryBits ]
]

{ #category : 'tests' }
OPPaletteEntryTest >> testRegisterShortcutRespectsFormKeyboardFocus [

	| existingWindows project workbench window editor palette entry otherEntry textInput keymap event |
	existingWindows := (self currentWorld submorphs select: [ :each | each isSystemWindow ]) asIdentitySet.
	window := nil.
	[
		project := OPProject named: 'ShortcutTest'.
		workbench := OPWorkbench new.
		workbench openProject: project.
		window := workbench window.
		editor := OPEditor new.
		editor owner: workbench.
		editor instVarNamed: #workbench put: workbench.
		workbench instVarNamed: #focusedEditor put: editor.
		palette := OPPalette new.
		palette owner: editor.
		entry := palette newCreationEntry: [ OPTestEntityController new ].
		otherEntry := palette newCreationEntry: [ OPTestEntityController new ].

		textInput := workbench form addTextInput: 'Name'.
		workbench form rebuildWidget.
		self currentWorld doOneCycle.

		entry registerShortcut: nil.
		entry registerShortcut: $n asKeyCombination.
		keymap := workbench contextKeyBindings keymaps detect: [ :each | each shortcut = $n asKeyCombination ].

		event := KeyboardEvent new.
		event wasHandled: true.
		keymap action value: nil value: nil value: event.
		self assert: palette selectedTool identicalTo: entry tool.

		palette selectEntry: otherEntry.
		textInput takeKeyboardFocus.
		self currentWorld doOneCycle.

		event := KeyboardEvent new.
		event wasHandled: true.
		keymap action value: nil value: nil value: event.
		self deny: event wasHandled description: 'Shortcut must be ignored when a form text input has keyboard focus'.
		self assert: palette selectedTool identicalTo: otherEntry tool ] ensure: [
			window ifNotNil: [ window close ].
			self currentWorld submorphs
				select: [ :each | each isSystemWindow and: [ (existingWindows includes: each) not ] ]
				thenDo: #delete ]
]

{ #category : 'tests' }
OPPaletteEntryTest >> testShouldIgnoreEventReturnsTrueWhenFocusedEditorIsNilOrDifferent [

	| workbench editor otherEditor palette entry mockWindow |
	workbench := OPWorkbench new.
	editor := OPEditor new.
	editor instVarNamed: #workbench put: workbench.
	otherEditor := OPEditor new.
	otherEditor instVarNamed: #workbench put: workbench.
	palette := OPPalette new.
	palette owner: editor.
	entry := OPPaletteEntry new.
	entry owner: palette.
	mockWindow := Mock new.
	mockWindow stub presenter willReturn: workbench.

	self assert: (entry shouldIgnoreEvent: mockWindow) description: 'Shortcut must be ignored when workbench has no focused editor'.

	workbench instVarNamed: #focusedEditor put: otherEditor.
	self assert: (entry shouldIgnoreEvent: mockWindow) description: 'Shortcut must be ignored when another editor is focused'
]

{ #category : 'tests' }
OPPaletteEntryTest >> testWhenCreatedSetupFocusesForm [
	"Verify that creation tool completes and focuses the dynamic form without modal dialogs."
	| paletteEntry creationTool dummyController dummyDiagramController formSpy |
	paletteEntry := OPPaletteEntry new.
	creationTool := OPNodeCreationTool new.
	paletteEntry tool: creationTool.

	formSpy := OPPropertiesFormFocusSpy new.
	formSpy addTextInput: 'Name'.

	dummyDiagramController := Mock new.
	dummyDiagramController stub form willReturn: formSpy.

	dummyController := Mock new.
	dummyController stub diagramController willReturn: dummyDiagramController.

	creationTool instVarNamed: #controller put: dummyController.
	creationTool doOnCompleteActions.

	self
		assert: formSpy focusTaken
		description: 'Completing creation tool should focus first input on properties form'
]

{ #category : 'tests' }
OPPaletteEntryTest >> testWhenCreatedSetupWithoutDiagramController [
	"Verify that creation tool safely executes completion for headless controllers without a diagram controller."
	| paletteEntry creationTool dummyController callbackExecuted |
	callbackExecuted := false.
	paletteEntry := OPPaletteEntry new.
	creationTool := OPNodeCreationTool new.
	paletteEntry tool: creationTool.
	paletteEntry whenCreated: [ :ctrl | callbackExecuted := true ].

	dummyController := Mock new.
	dummyController stub diagramController willReturn: nil.

	creationTool instVarNamed: #controller put: dummyController.
	creationTool doOnCompleteActions.

	self
		assert: callbackExecuted
		description: 'whenCreated: callback should execute even when diagramController is nil'
]
