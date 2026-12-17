"
Spec presenter representing the top menu toolbar of the OPWorkbench. 
Dynamically manages project-level menu items and injects editor-specific actions based on the currently focused diagram.
"
Class {
	#name : 'OPWorkbenchToolbar',
	#superclass : 'SpPresenter',
	#instVars : [
		'saveButton',
		'undoButton',
		'undoArrowButton',
		'redoButton',
		'redoArrowButton',
		'undoPopover',
		'redoPopover',
		'lastUndoDismissTimestamp',
		'lastRedoDismissTimestamp',
		'focusedEditor',
		'menu',
		'helpButton'
	],
	#category : 'OpenPonk-Spec-Windows',
	#package : 'OpenPonk-Spec',
	#tag : 'Windows'
}

{ #category : 'menus' }
OPWorkbenchToolbar >> addEditorMenus [
	"Adds Model and Diagram menus to the toolbar menu bar for the currently focused editor."
	| firstGroup modelSubMenu hasModelItems |
	firstGroup := menu menuGroups first.
	firstGroup menuItems removeAllSuchThat: [ :eachMenuItem | 
		#( 'Model' 'Diagram' ) includes: eachMenuItem name ].
	modelSubMenu := self modelMenu.
	hasModelItems := modelSubMenu menuGroups anySatisfy: [ :eachGroup | 
		eachGroup menuItems isNotEmpty ].
	firstGroup
		addItem: [ :modelItem | 
			modelItem
				name: 'Model';
				icon: (self iconNamed: #package);
				enabled: hasModelItems;
				subMenu: modelSubMenu ];
		addItem: [ :diagramItem | 
			diagramItem
				name: 'Diagram';
				icon: (self iconNamed: #objects);
				subMenu: self diagramMenu ].
	self updateMenu
]

{ #category : 'initialization' }
OPWorkbenchToolbar >> connectPresenters [

	menu
		autoRefresh: true;
		addGroup: [ :group | 
			group
				addItem: [ :item | 
					item
						name: 'OpenPonk';
						icon: (self iconNamed: #home);
						subMenu: self openponkMenu ];
				addItem: [ :item | 
					item
						name: 'Project';
						icon: (self iconNamed: #open);
						subMenu: self projectMenu ] ]
]

{ #category : 'api - focus' }
OPWorkbenchToolbar >> defaultKeyboardFocus [
	^ menu
]

{ #category : 'layout' }
OPWorkbenchToolbar >> defaultLayout [

	^ SpBoxLayout newLeftToRight
		  add: saveButton width: 28;
		  add: SpNullPresenter new width: 10;
		  add: undoButton width: 28;
		  add: undoArrowButton width: 16;
		  add: SpNullPresenter new width: 6;
		  add: redoButton width: 28;
		  add: redoArrowButton width: 16;
		  add: SpNullPresenter new width: 8;
		  add: menu;
		  add: helpButton width: 28;
		  yourself
]

{ #category : 'private' }
OPWorkbenchToolbar >> descriptionForCommand: aCommand atIndex: anInteger [
	| commandDescription |
	commandDescription := aCommand description.
	^ anInteger asString , '. ' , commandDescription
]

{ #category : 'menus' }
OPWorkbenchToolbar >> diagramMenu [
	"Answers the menu presenter containing Commander diagram commands."
	| subMenu commanderMenu |
	subMenu := self newMenu.
	commanderMenu := OPDiagramMenuActivation buildMenuInContext: (CmdSimpleToolContext for: focusedEditor canvasPresenter).
	commanderMenu buildSpecMenuOn: subMenu.
	^ subMenu
]

{ #category : 'accessing' }
OPWorkbenchToolbar >> focusedEditor: anEditor [
	"Sets the focused editor and updates toolbar menus accordingly."
	focusedEditor := anEditor.
	focusedEditor
		ifNil: [ self removeEditorMenus ]
		ifNotNil: [ self addEditorMenus ]
]

{ #category : 'accessing' }
OPWorkbenchToolbar >> helpButton [

	^ helpButton
]

{ #category : 'initialization' }
OPWorkbenchToolbar >> initializePresenters [

	super initializePresenters.
	lastUndoDismissTimestamp := 0.
	lastRedoDismissTimestamp := 0.

	menu := self newMenuBar.

	saveButton := self newButton.
	saveButton
		addStyle: 'flat';
		icon: (self iconNamed: #smallSave);
		help: 'Save Project';
		enabled: false;
		action: [ self saveProject ];
		whenBuiltDo: [ :anAdapter | anAdapter widget ifNotNil: [ :aWidget | aWidget layoutInset: 0 @ 0 ] ].

	undoButton := self newButton.
	undoButton
		addStyle: 'flat';
		icon: (self iconNamed: #smallUndo);
		help: 'Undo';
		enabled: false;
		action: [ self undo ];
		whenBuiltDo: [ :anAdapter | anAdapter widget ifNotNil: [ :aWidget | aWidget layoutInset: 0 @ 0 ] ].

	undoArrowButton := self newButton.
	undoArrowButton
		addStyle: 'flat';
		icon: (self iconNamed: #arrowDown);
		help: 'Undo history';
		enabled: false;
		action: [ self toggleUndoPopover ];
		whenBuiltDo: [ :anAdapter | anAdapter widget ifNotNil: [ :aWidget | aWidget layoutInset: 0 @ 0 ] ].

	undoPopover := self newPopover.
	undoPopover
		relativeTo: undoArrowButton;
		bePositionBottom;
		whenClosedDo: [ lastUndoDismissTimestamp := Time millisecondClockValue ].

	redoButton := self newButton.
	redoButton
		addStyle: 'flat';
		icon: (self iconNamed: #smallRedo);
		help: 'Redo';
		enabled: false;
		action: [ self redo ];
		whenBuiltDo: [ :anAdapter | anAdapter widget ifNotNil: [ :aWidget | aWidget layoutInset: 0 @ 0 ] ].

	redoArrowButton := self newButton.
	redoArrowButton
		addStyle: 'flat';
		icon: (self iconNamed: #arrowDown);
		help: 'Redo history';
		enabled: false;
		action: [ self toggleRedoPopover ];
		whenBuiltDo: [ :anAdapter | anAdapter widget ifNotNil: [ :aWidget | aWidget layoutInset: 0 @ 0 ] ].

	redoPopover := self newPopover.
	redoPopover
		relativeTo: redoArrowButton;
		bePositionBottom;
		whenClosedDo: [ lastRedoDismissTimestamp := Time millisecondClockValue ].

	helpButton := self newButton.
	helpButton
		addStyle: 'flat';
		icon: (self iconNamed: #smallHelp);
		help: 'Open User Guide (F1)';
		action: [ self openUserGuide ];
		whenBuiltDo: [ :anAdapter | anAdapter widget ifNotNil: [ :aWidget | aWidget layoutInset: 0 @ 0 ] ].

	self focusOrder
		add: saveButton;
		add: undoButton;
		add: undoArrowButton;
		add: redoButton;
		add: redoArrowButton;
		add: menu;
		add: helpButton
]

{ #category : 'accessing - spec' }
OPWorkbenchToolbar >> menu [
	^ menu
]

{ #category : 'menus' }
OPWorkbenchToolbar >> modelMenu [
	"Answers the menu presenter populated by active Commander 1 model commands for the focused editor."
	| subMenu commanderMenu |
	subMenu := self newMenu.
	commanderMenu := OPModelMenuActivation buildMenuInContext: (CmdSimpleToolContext for: focusedEditor).
	commanderMenu buildSpecMenuOn: subMenu.
	^ subMenu
]

{ #category : 'actions' }
OPWorkbenchToolbar >> openOnlineDocumentation [

	^ OPGuideActionDispatcher new openExternalUrl: OPUserGuideCatalog onlineDocsUrl
]

{ #category : 'actions' }
OPWorkbenchToolbar >> openSettings [
	(StSettingsBrowser newApplication: StPharoApplication current)
		open;
		select: 'openponk'
]

{ #category : 'actions' }
OPWorkbenchToolbar >> openUserGuide [

	^ OPUserGuidePresenter openForPlugin: (focusedEditor ifNotNil: [ :editor | editor plugin ])
]

{ #category : 'menu' }
OPWorkbenchToolbar >> openponkMenu [

	| openponkMenu |
	openponkMenu := self newMenu.
	openponkMenu
		addGroup: [ :firstGroup |
				firstGroup addItem: [ :menuItem |
							menuItem
								name: 'New project';
								icon: OPCoreIcons openponkIcon;
								action: [ OPProjectBrowser open ] ] ];
		addGroup: [ :helpGroup |
				helpGroup
					addItem: [ :menuItem |
							menuItem
								name: 'User Guide';
								icon: (self iconNamed: #smallHelp);
								action: [ self openUserGuide ] ];
					addItem: [ :menuItem |
							menuItem
								name: 'Online Documentation';
								icon: (self iconNamed: #book);
								action: [ self openOnlineDocumentation ] ] ];
		addGroup: [ :settingsGroup |
				settingsGroup
					addItem: [ :menuItem |
							menuItem
								name: 'Settings';
								icon: (self iconNamed: #configuration);
								action: [ self openSettings ] ];
					addItem: [ :menuItem |
							menuItem
								name: 'Check for new version';
								icon: (self iconNamed: #smallUpdate);
								action: [ (OPVersionComparisonInfo newApplication: self application) open ] ] ];
		addGroup: [ :closeGroup |
				closeGroup addItem: [ :menuItem |
						menuItem
							name: 'Close OpenPonk';
							icon: (self iconNamed: #smallQuit);
							action: [ WorldState saveAndQuit ] ] ].
	^ openponkMenu
]

{ #category : 'accessing' }
OPWorkbenchToolbar >> projectController [
	^ self workbench ifNotNil: [ :activeWorkbench | activeWorkbench projectController ]
]

{ #category : 'menus for project' }
OPWorkbenchToolbar >> projectMenu [
	| menu cmdMenu |
	menu := self newMenu.
	cmdMenu := OPWorkbenchActivation buildMenuInContext: (CmdSimpleToolContext for: self).
	cmdMenu buildSpecMenuOn: menu.
	^ menu
]

{ #category : 'actions' }
OPWorkbenchToolbar >> redo [
	self undoManager ifNotNil: [ :activeUndoManager | activeUndoManager redo ]
]

{ #category : 'accessing' }
OPWorkbenchToolbar >> redoArrowButton [
	^ redoArrowButton
]

{ #category : 'accessing' }
OPWorkbenchToolbar >> redoButton [
	^ redoButton
]

{ #category : 'menus' }
OPWorkbenchToolbar >> redoHistoryMenu [
	| historyMenu activeUndoManager recentCommands |
	historyMenu := self newMenu.
	activeUndoManager := self undoManager.
	(activeUndoManager isNil or: [ activeUndoManager canRedo not ]) ifTrue: [ ^ historyMenu ].
	recentCommands := (activeUndoManager redoStack last: (20 min: activeUndoManager redoStack size)) reversed.
	historyMenu addGroup: [ :group |
		recentCommands withIndexDo: [ :command :index |
			group addItem: [ :item |
				item
					name: (self descriptionForCommand: command atIndex: index);
					icon: (self iconNamed: #smallRedo);
					action: [
						redoPopover ifNotNil: #dismiss.
						self redoSteps: index ] ] ] ].
	^ historyMenu
]

{ #category : 'accessing' }
OPWorkbenchToolbar >> redoPopover [
	^ redoPopover
]

{ #category : 'actions' }
OPWorkbenchToolbar >> redoSteps: anInteger [
	| activeUndoManager |
	activeUndoManager := self undoManager.
	activeUndoManager ifNotNil: [
		anInteger timesRepeat: [ activeUndoManager redo ] ]
]

{ #category : 'updating' }
OPWorkbenchToolbar >> refreshIcons [
	"Refreshes toolbar button icons and top menu bar icons in-place for the current UI theme."

	saveButton icon: (self iconNamed: #smallSave).
	undoButton icon: (self iconNamed: #smallUndo).
	undoArrowButton icon: (self iconNamed: #arrowDown).
	redoButton icon: (self iconNamed: #smallRedo).
	redoArrowButton icon: (self iconNamed: #arrowDown).
	helpButton icon: (self iconNamed: #smallHelp).
	menu menuGroups ifNotEmpty: [ :groups |
			| items |
			items := groups first menuItems.
			items ifNotEmpty: [
					items first
						icon: (self iconNamed: #home);
						subMenu: self openponkMenu ].
			items size >= 2 ifTrue: [
					items second
						icon: (self iconNamed: #open);
						subMenu: self projectMenu ] ].
	focusedEditor ifNotNil: [ self addEditorMenus ] ifNil: [ self updateMenu ]
]

{ #category : 'initialization' }
OPWorkbenchToolbar >> registerUndoRedoAnnouncements [
	"Subscribe to project undo manager announcements, ensuring prior subscriptions are cleared."
	self unsubscribeFromUndoManager.
	self undoManager ifNotNil: [ :activeUndoManager |
		activeUndoManager announcer weak
			when: OPUndoRedoChanged
			send: #updateButtons
			to: self ].
	self updateButtons
]

{ #category : 'menus' }
OPWorkbenchToolbar >> removeEditorMenus [
	"Removes Model and Diagram menus from the toolbar menu bar."
	| firstGroup |
	firstGroup := menu menuGroups first.
	firstGroup menuItems removeAllSuchThat: [ :eachMenuItem | 
		#( 'Model' 'Diagram' ) includes: eachMenuItem name ].
	self updateMenu
]

{ #category : 'accessing' }
OPWorkbenchToolbar >> saveButton [
	^ saveButton
]

{ #category : 'actions' }
OPWorkbenchToolbar >> saveProject [
	self workbench saveProject
]

{ #category : 'actions' }
OPWorkbenchToolbar >> toggleRedoPopover [
	| currentClock isVisible |
	currentClock := Time millisecondClockValue.
	isVisible := false.
	redoPopover withAdapterDo: [ :anAdapter |
		anAdapter widget ifNotNil: [ :aWidget |
			isVisible := aWidget isInWorld ] ].
	(isVisible or: [ (currentClock - lastRedoDismissTimestamp) < 250 ])
		ifTrue: [ redoPopover dismiss ]
		ifFalse: [
			redoPopover presenter: self redoHistoryMenu.
			redoPopover popup ]
]

{ #category : 'actions' }
OPWorkbenchToolbar >> toggleUndoPopover [
	| currentClock isVisible |
	currentClock := Time millisecondClockValue.
	isVisible := false.
	undoPopover withAdapterDo: [ :anAdapter |
		anAdapter widget ifNotNil: [ :aWidget |
			isVisible := aWidget isInWorld ] ].
	(isVisible or: [ (currentClock - lastUndoDismissTimestamp) < 250 ])
		ifTrue: [ undoPopover dismiss ]
		ifFalse: [
			undoPopover presenter: self undoHistoryMenu.
			undoPopover popup ]
]

{ #category : 'actions' }
OPWorkbenchToolbar >> undo [
	self undoManager ifNotNil: [ :activeUndoManager | activeUndoManager undo ]
]

{ #category : 'accessing' }
OPWorkbenchToolbar >> undoArrowButton [
	^ undoArrowButton
]

{ #category : 'accessing' }
OPWorkbenchToolbar >> undoButton [
	^ undoButton
]

{ #category : 'menus' }
OPWorkbenchToolbar >> undoHistoryMenu [
	| historyMenu activeUndoManager recentCommands |
	historyMenu := self newMenu.
	activeUndoManager := self undoManager.
	(activeUndoManager isNil or: [ activeUndoManager canUndo not ]) ifTrue: [ ^ historyMenu ].
	recentCommands := (activeUndoManager undoStack last: (20 min: activeUndoManager undoStack size)) reversed.
	historyMenu addGroup: [ :group |
		recentCommands withIndexDo: [ :command :index |
			group addItem: [ :item |
				item
					name: (self descriptionForCommand: command atIndex: index);
					icon: (self iconNamed: #smallUndo);
					action: [
						undoPopover ifNotNil: #dismiss.
						self undoSteps: index ] ] ] ].
	^ historyMenu
]

{ #category : 'accessing' }
OPWorkbenchToolbar >> undoManager [
	^ self projectController ifNotNil: [ :activeProjectController | activeProjectController undoManager ]
]

{ #category : 'accessing' }
OPWorkbenchToolbar >> undoPopover [
	^ undoPopover
]

{ #category : 'actions' }
OPWorkbenchToolbar >> undoSteps: anInteger [
	| activeUndoManager |
	activeUndoManager := self undoManager.
	activeUndoManager ifNotNil: [
		anInteger timesRepeat: [ activeUndoManager undo ] ]
]

{ #category : 'initialization' }
OPWorkbenchToolbar >> unsubscribeFromUndoManager [
	"Explicitly unsubscribe from active undo manager announcer to prevent memory leaks."
	self undoManager ifNotNil: [ :activeUndoManager |
		activeUndoManager announcer unsubscribe: self ]
]

{ #category : 'updating' }
OPWorkbenchToolbar >> updateButtons [
	| activeProjectController activeUndoManager canUndo canRedo |
	activeProjectController := self projectController.
	activeUndoManager := self undoManager.
	canUndo := activeUndoManager isNotNil and: [ activeUndoManager canUndo ].
	canRedo := activeUndoManager isNotNil and: [ activeUndoManager canRedo ].
	saveButton enabled: activeProjectController isNotNil.
	undoButton enabled: canUndo.
	undoArrowButton enabled: canUndo.
	redoButton enabled: canRedo.
	redoArrowButton enabled: canRedo
]

{ #category : 'updating' }
OPWorkbenchToolbar >> updateMenu [
	"Update the docking bar morph in-place to reflect menu item changes without rebuilding the toolbar presenter."
	menu withAdapterDo: [ :menuBarAdapter |
		menuBarAdapter widget ifNotNil: [ :dockingBarMorph |
			dockingBarMorph removeAllMorphs.
			menuBarAdapter menuGroups withIndexDo: [ :eachGroup :groupIndex |
				menuBarAdapter adoptMenuGroupModel: eachGroup first: groupIndex = 1 ] ] ]
]

{ #category : 'menus for project' }
OPWorkbenchToolbar >> updateProjectMenu [
	menu menuGroups first menuItems second subMenu: self projectMenu.
	self updateMenu
]

{ #category : 'accessing' }
OPWorkbenchToolbar >> workbench [
	^ self owner ifNotNil: [ :activeOwner | activeOwner workbench ]
]
