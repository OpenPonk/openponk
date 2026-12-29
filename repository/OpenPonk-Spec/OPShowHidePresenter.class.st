"
Spec presenter that provides a tabbed dialog interface for selectively showing or hiding model elements within the current diagram. 
Manages different filtering strategies via my notebook pages.
"
Class {
	#name : 'OPShowHidePresenter',
	#superclass : 'SpPresenter',
	#instVars : [
		'diagramController',
		'notebook'
	],
	#category : 'OpenPonk-Spec-Dialogs',
	#package : 'OpenPonk-Spec',
	#tag : 'Dialogs'
}

{ #category : 'layout' }
OPShowHidePresenter class >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  add: #notebook;
		  yourself
]

{ #category : 'initialization' }
OPShowHidePresenter >> cherryPickPage [
	^ SpNotebookPage
		title: 'By dependency'
		provider: [ OPCherryPickShowHidePresenter owner: self on: diagramController ]
]

{ #category : 'initialization' }
OPShowHidePresenter >> connectPresenters [
	super connectPresenters.
	notebook
		whenSelectedPageChangedDo: [ :selectedPage | self refreshPage: selectedPage ]
]

{ #category : 'api - focus' }
OPShowHidePresenter >> defaultKeyboardFocus [

	^ notebook selectedPage
		  ifNil: [ self ]
		  ifNotNil: [ :page | page activePresenter ]
]

{ #category : 'event handling' }
OPShowHidePresenter >> handleEditorClosed: anAnnouncement [

	anAnnouncement editor == diagramController editor ifFalse: [ ^ self ].
	self withWindowDo: [ :window | window close ]
]

{ #category : 'event handling' }
OPShowHidePresenter >> handleUndoRedoChanged: anAnnouncement [

	(self shouldRefreshForCommand: anAnnouncement command) ifTrue: [ self refreshCurrentPageSilently ]
]

{ #category : 'initialization' }
OPShowHidePresenter >> initializePresenters [
	notebook := self newNotebook.
	notebook
		addPage: self cherryPickPage;
		addPage: self typesPage
]

{ #category : 'initialization' }
OPShowHidePresenter >> initializeWindow: aWindow [

	super initializeWindow: aWindow.
	aWindow title: (String streamContents: [ :stream |
				 stream nextPutAll: 'Show / Hide Elements in '.
				 stream nextPutAll: (diagramController diagramElement name ifNil: [ '' ]).
				 stream nextPutAll: ' - OpenPonk' ]).
	aWindow whenFocusReceivedDo: [ self refreshCurrentPage ].
	aWindow windowIcon: OPCoreIcons openponkIcon.
	self subscribeToLifecycleEvents.
	aWindow whenClosedDo: [ self unsubscribeFromLifecycleEvents ]
]

{ #category : 'initialization' }
OPShowHidePresenter >> refreshCurrentPage [
	notebook selectedPage
		ifNotNil: [ :selectedPage | self refreshPage: selectedPage ]
]

{ #category : 'updating' }
OPShowHidePresenter >> refreshCurrentPageSilently [

	notebook selectedPage ifNotNil: [ :selectedPage |
		selectedPage activePresenter ifNotNil: [ :presenter | presenter refreshContent ] ]
]

{ #category : 'initialization' }
OPShowHidePresenter >> refreshPage: aPage [

	aPage activePresenter ifNotNil: [ :presenter |
			presenter
				refreshContent;
				takeKeyboardFocus ]
]

{ #category : 'updating' }
OPShowHidePresenter >> refreshTheme [

	self withWindowDo: [ :window | window windowIcon: OPCoreIcons openponkIcon ].
	notebook pages do: [ :eachPage | eachPage activePresenter ifNotNil: [ :presenter | presenter refreshTheme ] ]
]

{ #category : 'accessing - model' }
OPShowHidePresenter >> setModelBeforeInitialization: aDiagramController [
	diagramController := aDiagramController
]

{ #category : 'testing' }
OPShowHidePresenter >> shouldRefreshForCommand: aCommand [

	^ aCommand isNil or: [
		  (aCommand affectsRootModel: diagramController model) or: [
			  aCommand affectsDiagramVisibilityFor: diagramController diagramElement ] ]
]

{ #category : 'initialization' }
OPShowHidePresenter >> subscribeToLifecycleEvents [

	OPDiagramTheme announcer unsubscribe: self.
	OPDiagramTheme announcer weak when: OPThemeChanged send: #refreshTheme to: self.
	self workbenchAnnouncer ifNotNil: [ :activeWorkbenchAnnouncer |
			activeWorkbenchAnnouncer unsubscribe: self.
			activeWorkbenchAnnouncer weak when: OPEditorClosed send: #handleEditorClosed: to: self ].
	self undoManagerAnnouncer ifNotNil: [ :activeUndoManagerAnnouncer |
			activeUndoManagerAnnouncer unsubscribe: self.
			activeUndoManagerAnnouncer weak when: OPUndoRedoChanged send: #handleUndoRedoChanged: to: self ]
]

{ #category : 'initialization' }
OPShowHidePresenter >> typesPage [
	^ SpNotebookPage
		title: 'By type'
		provider: [ OPTypesShowHidePresenter owner: self on: diagramController ]
]

{ #category : 'private' }
OPShowHidePresenter >> undoManagerAnnouncer [

	^ diagramController undoManager ifNotNil: [ :activeUndoManager | activeUndoManager announcer ]
]

{ #category : 'initialization' }
OPShowHidePresenter >> unsubscribeFromLifecycleEvents [

	OPDiagramTheme announcer unsubscribe: self.
	self workbenchAnnouncer ifNotNil: [ :activeWorkbenchAnnouncer | activeWorkbenchAnnouncer unsubscribe: self ].
	self undoManagerAnnouncer ifNotNil: [ :activeUndoManagerAnnouncer | activeUndoManagerAnnouncer unsubscribe: self ]
]

{ #category : 'private' }
OPShowHidePresenter >> workbenchAnnouncer [

	^ diagramController editor ifNotNil: [ :editor | editor workbench ifNotNil: [ :workbench | workbench announcer ] ]
]
