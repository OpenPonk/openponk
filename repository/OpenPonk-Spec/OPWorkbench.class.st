"
Core Spec presenter serving as the main workbench window for an opened OpenPonk project. 
Orchestrates the layout containing the project tree, dynamic property forms, the diagram editor notebook, and the top toolbar.
"
Class {
	#name : 'OPWorkbench',
	#superclass : 'SpPresenter',
	#instVars : [
		'pluginRegistry',
		'projectController',
		'projectTree',
		'editors',
		'focusedEditor',
		'notebook',
		'form',
		'topToolbar',
		'diagramsTree',
		'subscribedModelViewModels'
	],
	#classInstVars : [
		'isDevelopmentMode'
	],
	#category : 'OpenPonk-Spec-Windows',
	#package : 'OpenPonk-Spec',
	#tag : 'Windows'
}

{ #category : 'layout' }
OPWorkbench class >> defaultLayout [
	^ SpBoxLayout newTopToBottom
		add: #topToolbar height: 34;
		add: (SpPanedLayout newLeftToRight
			add: (SpPanedLayout newLeftToRight
				add: (SpPanedLayout newTopToBottom
					add: #projectTree;
					positionOfSlider: 0.75;
					add: #diagramsTree;
					yourself);
				positionOfSlider: self initialListsWidth;
				add: (SpBoxLayout newTopToBottom
					add: #notebook;
					yourself);
				yourself);
			positionOfSlider: self initialFormWidth negated;
			add: (SpTabLayout new
				add: (SpScrollableLayout with: #form) label: 'Properties';
				yourself);
			yourself);
		yourself
]

{ #category : 'settings' }
OPWorkbench class >> developerSettingsOn: aBuilder [

	<systemsettings>
	(aBuilder group: #'op-dev')
		label: 'OpenPonk Development';
		parent: #openponk;
		order: 100.
	(aBuilder setting: #isDevelopmentMode)
		parent: #'op-dev';
		target: self;
		label: 'Enable Development Mode';
		description: 'Add extra options useful for developers.'
]

{ #category : 'api' }
OPWorkbench class >> initialExtent [

	| barsHeight |
	barsHeight := (self currentWorld submorphs detect: [ :each | each isMenubar ] ifFound: [ :bar | bar height ] ifNone: [ 18 ])
	              + (self currentWorld submorphs detect: [ :each | each isTaskbar ] ifFound: [ :bar | bar height ] ifNone: [ 29 ]).
	^ self currentWorld extent * 0.9 - (0 @ barsHeight)
]

{ #category : 'api' }
OPWorkbench class >> initialFormWidth [

	^ self initialSidePaneWidth
]

{ #category : 'api' }
OPWorkbench class >> initialListsWidth [

	^ self initialSidePaneWidth
]

{ #category : 'api' }
OPWorkbench class >> initialSidePaneWidth [

	^ 250
]

{ #category : 'api' }
OPWorkbench class >> initialWidth [

	^ self initialExtent x
]

{ #category : 'settings' }
OPWorkbench class >> isDevelopmentMode [
	^ isDevelopmentMode ifNil: [ false ]
]

{ #category : 'settings' }
OPWorkbench class >> isDevelopmentMode: aBoolean [
	isDevelopmentMode := aBoolean
]

{ #category : 'instance creation' }
OPWorkbench class >> openModel: aModel [

	| project |
	project := OPProject new.
	project name: 'New Project'.
	project addModel: aModel.
	^ self openProject: project
]

{ #category : 'instance creation' }
OPWorkbench class >> openProject: aProject [

	^ (self newApplication: OPApplication current)
		  openProject: aProject;
		  yourself
]

{ #category : 'settings' }
OPWorkbench class >> settingsOn: aBuilder [

	<systemsettings>
	(aBuilder group: #openponk) label: 'OpenPonk'
]

{ #category : 'settings' }
OPWorkbench class >> themeSettingsOn: aBuilder [

	<systemsettings>
	(aBuilder pickOne: #uiThemeClass)
		parent: #openponk;
		order: 10;
		target: PolymorphSystemSettings;
		isTransient: true;
		label: 'User interface theme';
		description: 'Choose the visual theme for the OpenPonk user interface.';
		default: PolymorphSystemSettings defaultTheme;
		domainValues: PolymorphSystemSettings uiThemeClassChoices
]

{ #category : 'settings' }
OPWorkbench class >> zoomerSettingsOn: aBuilder [

	<systemsettings>
	(aBuilder button: #open)
		parent: #openponk;
		order: 25;
		target: OPZoomer;
		isTransient: true;
		label: 'Display zoom / scaling tool';
		description: 'Open utility to adjust SDL2 display scaling factor and DPI.';
		buttonLabel: 'Open scaling tool'
]

{ #category : 'closing' }
OPWorkbench >> close [
	"Closes the underlying workbench window."

	self withWindowDo: [ :activeWindow | activeWindow close ]
]

{ #category : 'opening' }
OPWorkbench >> closeEditorOfDiagram: aDiagram [

	editors
		at: aDiagram
		ifPresent: [ :editorInfo | 
		notebook removePage: (editorInfo at: #page) ]
]

{ #category : 'opening' }
OPWorkbench >> closedTabOfEditor: anEditor [

	self closedTabOfEditor: anEditor whileClosingWorkbench: false
]

{ #category : 'opening' }
OPWorkbench >> closedTabOfEditor: anEditor whileClosingWorkbench: discardChanges [

	focusedEditor = anEditor ifTrue: [
			focusedEditor := nil.
			topToolbar focusedEditor: nil.
			self announce: (OPEditorUnfocused on: anEditor) ].
	anEditor diagramController ifNotNil: [ :activeDiagramController |
		activeDiagramController diagramElement ifExists: [ :activeDiagram | editors removeKey: activeDiagram ifAbsent: [ ] ] ].
	anEditor tabClosedWhileClosingWorkbench: discardChanges.
	self announce: (OPEditorClosed on: anEditor)
]

{ #category : 'initialization' }
OPWorkbench >> connectDiagramsTree [

	self whenWindowClosedDo: [
			self project announcer unsubscribe: diagramsTree.
			self announcer unsubscribe: diagramsTree ].
	self project announcer weak
		when: OPDiagramAdded send: #refresh to: diagramsTree;
		when: OPDiagramRemoved send: #refresh to: diagramsTree;
		when: OPDiagramRenamed send: #refresh to: diagramsTree;
		when: OPModelAdded send: #refresh to: diagramsTree;
		when: OPModelRemoved send: #refresh to: diagramsTree;
		when: OPProjectRenamed send: #refresh to: diagramsTree.
	self announcer when: OPEditorUnfocused send: #diagramUnfocused to: diagramsTree.
	self announcer when: OPEditorFocused send: #diagramFocused to: diagramsTree.
	self projectController undoManager announcer weak when: OPUndoRedoChanged send: #undoRedoChanged: to: diagramsTree.
	diagramsTree selectActiveDiagram
]

{ #category : 'initialization' }
OPWorkbench >> connectPresenters [

	super connectPresenters.
	notebook
		whenSelectedPageChangedDo: [ :newPage |
			self focusEditorOf: (editors associations detect: [ :pair | (pair value at: #page) = newPage ]) key ];
		whenPageRemovedDo: [ :page | self pageRemoved: page ].

	self whenBuiltDo: [ self connectDiagramsTree ]
]

{ #category : 'api - focus' }
OPWorkbench >> defaultKeyboardFocus [
	^ topToolbar defaultKeyboardFocus
]

{ #category : 'accessing - spec' }
OPWorkbench >> deleteDiagram: aDiagram [

	self projectController removeDiagram: aDiagram
]

{ #category : 'accessing - spec' }
OPWorkbench >> diagramsTree [
	^ diagramsTree
]

{ #category : 'opening' }
OPWorkbench >> focusEditorOf: aDiagram [

	| editorTabInfo |
	(focusedEditor isNotNil and: [ focusedEditor diagramController diagramElement = aDiagram ]) ifTrue: [ ^ self ].
	editorTabInfo := editors at: aDiagram.
	notebook selectedPage = (editorTabInfo at: #page) ifFalse: [ ^ notebook selectPage: (editorTabInfo at: #page) ].

	focusedEditor ifNotNil: [
			focusedEditor diagramController diagramElement ifExists: [ :oldDiagram |
					self projectController updateDiagram: oldDiagram.
					oldDiagram isSelected: false ].
			self announce: (OPEditorUnfocused on: focusedEditor) ].
	focusedEditor := editorTabInfo at: #editor.
	aDiagram isSelected: true.
	self announce: (OPEditorFocused on: focusedEditor).
	topToolbar focusedEditor: focusedEditor.
	focusedEditor diagramController diagramElement: aDiagram.
	focusedEditor diagramController diagramFocused
]

{ #category : 'accessing' }
OPWorkbench >> focusedEditor [
	^ focusedEditor
]

{ #category : 'accessing - spec' }
OPWorkbench >> form [
	^ form
]

{ #category : 'initialization' }
OPWorkbench >> initialize [

	pluginRegistry := OPPluginRegistry default.
	editors := IdentityDictionary new.
	subscribedModelViewModels := IdentitySet new.
	super initialize
]

{ #category : 'initialization' }
OPWorkbench >> initializePresenters [
	topToolbar := self instantiate: OPWorkbenchToolbar.
	projectTree := self instantiate: OPProjectTree.
	diagramsTree := self instantiate: OPDiagramsTree.
	notebook := self newNotebook.
	form := self instantiate: OPPropertiesForm.
	self focusOrder
		add: topToolbar;
		add: projectTree;
		add: diagramsTree;
		add: notebook;
		add: form
]

{ #category : 'initialization' }
OPWorkbench >> initializeWindow: aWindow [

	super initializeWindow: aWindow.
	OPDiagramTheme announcer unsubscribe: self.
	OPDiagramTheme announcer weak when: OPThemeChanged send: #refreshTheme to: self.
	aWindow
		windowIcon: OPCoreIcons openponkIcon;
		title: self title;
		initialExtent: self class initialExtent;
		whenOpenedDo: [
				aWindow maximize.
				self defaultKeyboardFocus takeKeyboardFocus ];
		whenClosedDo: [
				OPDiagramTheme announcer unsubscribe: self.
				subscribedModelViewModels do: [ :eachViewModel | eachViewModel announcer unsubscribe: self ].
				subscribedModelViewModels removeAll.
				topToolbar unsubscribeFromUndoManager.
				editors values copy do: [ :eachEditorInfo | self closedTabOfEditor: (eachEditorInfo at: #editor) whileClosingWorkbench: true ] ].
	self initializeWindowShortcuts: aWindow
]

{ #category : 'initialization' }
OPWorkbench >> initializeWindowShortcuts: aWindow [
	"Register global shortcuts directly on the window so that they are active regardless of inner focus."

	aWindow addShortcutWith: [ :action |
			action
				shortcutKey: $s actionModifier;
				action: [ self saveProject ];
				actionEnabled: [ projectController isNotNil ] ].
	aWindow addShortcutWith: [ :action |
			action
				shortcutKey: $z actionModifier;
				action: [ projectController undoManager undo ];
				actionEnabled: [
					projectController isNotNil and: [ projectController undoManager isNotNil and: [ projectController undoManager canUndo ] ] ] ].
	aWindow addShortcutWith: [ :action |
			action
				shortcutKey: $y actionModifier;
				action: [ projectController undoManager redo ];
				actionEnabled: [
					projectController isNotNil and: [ projectController undoManager isNotNil and: [ projectController undoManager canRedo ] ] ] ].
	aWindow addShortcutWith: [ :action |
			action
				shortcutKey: $z shift actionModifier;
				action: [ projectController undoManager redo ];
				actionEnabled: [
					projectController isNotNil and: [ projectController undoManager isNotNil and: [ projectController undoManager canRedo ] ] ] ].
	aWindow addShortcutWith: [ :action |
			action
				shortcutKey: KeyboardKey F1 asKeyCombination;
				action: [ self openUserGuide ] ]
]

{ #category : 'accessing - spec' }
OPWorkbench >> notebook [
	^ notebook
]

{ #category : 'opening' }
OPWorkbench >> openEditorOn: aModel [

	self openEditorOnDiagram:
		(self project diagrams detect: [ :each | each modelElement = aModel ])
]

{ #category : 'opening' }
OPWorkbench >> openEditorOnDiagram: aDiagram [

	| editor notebookPage plugin model viewModel |
	(self projectController hasDiagram: aDiagram) ifTrue: [ ^ self focusEditorOf: aDiagram ].
	model := aDiagram modelElement.
	plugin := pluginRegistry pluginFor: model.
	editor := OPEditor on: plugin.
	editor workbench: self.
	notebookPage := self newNotebookPage.
	notebookPage beCloseable.
	editors at: aDiagram put: {
			(#editor -> editor).
			(#page -> notebookPage) } asDictionary.
	editor owner: notebook.
	editor openEmptyModel: model.
	editor diagramController diagramElement: aDiagram.

	viewModel := self projectController viewModel registry viewModelFor: model.
	viewModel announcer unsubscribe: self.
	viewModel announcer weak when: OPModelChanged send: #updateTabTitle to: self.
	subscribedModelViewModels add: viewModel.

	editor palette rebuildWidget.
	notebookPage
		title: (String streamContents: [ :stream |
						 stream nextPut: $[.
						 stream nextPutAll: (aDiagram name ifNil: [ '' ]).
						 stream nextPutAll: '] '.
						 stream nextPutAll: (model name ifNil: [ '' ]) ]);
		icon: plugin icon;
		presenterProvider: [ editor ].
	self announce: (OPEditorCreated on: editor).
	notebook addPage: notebookPage.
	self focusEditorOf: aDiagram.
	^ editor
]

{ #category : 'opening' }
OPWorkbench >> openFormOn: anObjectWithViewModel [
	"Opens the dynamic form on the view model of the given controller or directly on the view model."
	| targetViewModel |
	targetViewModel := anObjectWithViewModel ifNotNil: [ anObjectWithViewModel asViewModel ].
	form viewModel: targetViewModel
]

{ #category : 'opening' }
OPWorkbench >> openProject: aProject [
	"Registers the project, wires controllers, and injects undoManager into dynamic form."

	| projectViewModel |
	(projectController := aProject controllerClass forProject: aProject) workbench: self.
	topToolbar updateProjectMenu.
	topToolbar registerUndoRedoAnnouncements.
	form undoManager: projectController undoManager.
	projectViewModel := projectController viewModel.
	self whenWindowClosedUnsubscribeFrom: projectViewModel.
	projectViewModel announcer weak when: OPModelChanged send: #updateTitle to: self.
	self whenWindowClosedUnsubscribeFrom: projectController undoManager.
	projectController undoManager announcer weak when: OPUndoRedoChanged send: #updateTabTitles to: self.
	diagramsTree projectController: projectController.
	diagramsTree openOn: projectViewModel.
	projectTree projectController: projectController.
	projectTree openOn: projectViewModel.
	projectController openDiagrams.
	self hasWindow ifFalse: [ self open ].
	self updateTitle
]

{ #category : 'actions' }
OPWorkbench >> openUserGuide [

	^ OPUserGuidePresenter openForPlugin: (focusedEditor ifNotNil: [ :editor | editor plugin ])
]

{ #category : 'accessing' }
OPWorkbench >> pageFor: aDiagram [
	^ (editors at: aDiagram ifAbsent: [ ^ nil ]) at: #page
]

{ #category : 'opening' }
OPWorkbench >> pageRemoved: aPage [

	| editor |
	editor := aPage activePresenter ifNil: [
			          editors values
				          detect: [ :eachEditorInfo | (eachEditorInfo at: #page) = aPage ]
				          ifFound: [ :eachEditorInfo | eachEditorInfo at: #editor ]
				          ifNone: [ nil ] ].
	editor ifNotNil: [ self closedTabOfEditor: editor ]
]

{ #category : 'accessing' }
OPWorkbench >> pluginRegistry [
	^ pluginRegistry
]

{ #category : 'accessing' }
OPWorkbench >> pluginRegistry: aPluginRegistry [

	pluginRegistry := aPluginRegistry
]

{ #category : 'accessing' }
OPWorkbench >> project [

	^ projectController project
]

{ #category : 'accessing' }
OPWorkbench >> projectController [
	^ projectController
]

{ #category : 'accessing - spec' }
OPWorkbench >> projectTree [
	^ projectTree
]

{ #category : 'updating' }
OPWorkbench >> refreshTheme [

	self withWindowDo: [ :window | window windowIcon: OPCoreIcons openponkIcon ].
	topToolbar refreshIcons.
	projectTree refresh.
	diagramsTree refresh.
	form refreshTheme.
	editors valuesDo: [ :eachEditorInfo |
			| eachEditor eachPage |
			eachEditor := eachEditorInfo at: #editor.
			eachPage := eachEditorInfo at: #page.
			eachPage icon: eachEditor plugin icon.
			eachEditor refreshTheme ]
]

{ #category : 'actions' }
OPWorkbench >> renameProject [

	| requestDialog |
	requestDialog := SpRequestDialog new.
	requestDialog
		title: 'Rename Project';
		message: 'Project name:';
		text: self project name;
		validateAnswer: [ :anAnswer | anAnswer isNotNil and: [ anAnswer trim isNotEmpty ] ];
		onAccept: [ self projectController renameProjectTo: requestDialog text asString trim ];
		openDialog
]

{ #category : 'actions' }
OPWorkbench >> saveProject [
	"Save the currently opened project via its controller.
	Fail explicitly if invoked in an invalid state without an active project."
	self assert: projectController isNotNil description: 'Cannot save when no project is open'.
	^ projectController saveProject
]

{ #category : 'actions' }
OPWorkbench >> showAllElementsInAllDiagrams [
	self projectController controllers do: [ :eachDiagramController | 
		eachDiagramController
			showAllElements;
			applyDefaultLayout.
		eachDiagramController canvas extent max <= 500 ifTrue: [ 
			eachDiagramController canvasPresenter whenExtentChangedDo: [ :anExtentEvent | 
				eachDiagramController zoomToFit.
				eachDiagramController canvasPresenter whenExtentChangedDo: [ :anIgnoredEvent | ] ] ] ].
	self projectController controllers do: #zoomToFit.
	self projectController undoManager ifNotNil: [ :activeUndoManager | 
		activeUndoManager clear ]
]

{ #category : 'accessing - deprecated' }
OPWorkbench >> title [

	| projectName |
	self projectController ifNil: [ ^ 'OpenPonk' ].
	projectName := self project name ifNil: [ '' ].
	self project storageFile ifNil: [ ^ projectName ifEmpty: [ 'OpenPonk' ] ifNotEmpty: [ projectName , ' - OpenPonk' ] ].
	^ String streamContents: [ :stream |
			  stream nextPutAll: self project storageFile path pathString.
			  projectName ifNotEmpty: [
					  stream nextPutAll: ' - '.
					  stream nextPutAll: projectName ].
			  stream nextPutAll: ' - OpenPonk' ]
]

{ #category : 'accessing - spec' }
OPWorkbench >> topToolbar [
	^ topToolbar
]

{ #category : 'updating' }
OPWorkbench >> updateTabTitle [
	self updateTabTitles
]

{ #category : 'updating' }
OPWorkbench >> updateTabTitles [

	editors keysAndValuesDo: [ :diagram :dict |
			| page model |
			page := dict at: #page ifAbsent: [ nil ].
			page ifNotNil: [
					model := diagram modelElement.
					page title: (String streamContents: [ :stream |
								 stream nextPut: $[.
								 stream nextPutAll: (diagram name ifNil: [ '' ]).
								 stream nextPutAll: '] '.
								 stream nextPutAll: (model ifNotNil: [ :activeModel | activeModel name ifNil: [ '' ] ] ifNil: [ '' ]) ]) ] ]
]

{ #category : 'protocol' }
OPWorkbench >> updateTitle [

	^ self withWindowDo: [ :window | window title: self title ]
]

{ #category : 'protocol' }
OPWorkbench >> when: anEvent do: aBlock for: aSubscriber [

	^ self announcer when: anEvent do: aBlock for: aSubscriber
]

{ #category : 'accessing - spec' }
OPWorkbench >> workbench [
	^ self
]
