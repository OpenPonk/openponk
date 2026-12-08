"
Spec presenter acting as a container and manager for palette tools within an OpenPonk editor. 
Coordinates the selection and instantiation of element creation tools, connection tools, and the default selection tool.

!! Responsibility
Serve as a container for palette entries.
Manage state changes and focus between active tools.

!! Collaborators
OPPaletteTool
OPEditor
"
Class {
	#name : 'OPPalette',
	#superclass : 'SpPresenter',
	#instVars : [
		'selectedTool',
		'selectedItem',
		'diagramController',
		'items'
	],
	#category : 'OpenPonk-Spec-Palettes',
	#package : 'OpenPonk-Spec',
	#tag : 'Palettes'
}

{ #category : 'layout' }
OPPalette class >> defaultLayout [

	^ SpBoxLayout newTopToBottom
]

{ #category : 'widget API' }
OPPalette class >> initialWidth [

	^ 180
]

{ #category : 'widget API' }
OPPalette class >> minWidth [

	^ 120
]

{ #category : 'private' }
OPPalette >> addEntry [
	| entry |
	entry := self instantiate: OPPaletteEntry.
	items add: entry.
	^ entry
]

{ #category : 'protocol' }
OPPalette >> createPaletteFor: aDiagramController [

	diagramController := aDiagramController.
	self removeAll.
	OPPaletteInitializer
		addAllToPalette: self
		forController: diagramController.
	self selectSelectionTool.
	diagramController whenAllDeselectedDo: [ self selectSelectionTool ] for: self
]

{ #category : 'accessing' }
OPPalette >> diagramController [
	^ diagramController
]

{ #category : 'accessing' }
OPPalette >> editor [
	^ self owner
]

{ #category : 'accessing' }
OPPalette >> entries [

	^ self items select: [ :each | each isKindOf: OPPaletteEntry ]
]

{ #category : 'initialization' }
OPPalette >> initialize [

	items := OrderedCollection new.
	super initialize.
	self
		bindKeyCombination: Character escape
		toAction: [ self selectSelectionTool ]
]

{ #category : 'building widgets' }
OPPalette >> initializeLayout [

	| itemsLayout |
	itemsLayout := self class defaultLayout.
	itemsLayout spacing: 2.
	items do: [ :each | itemsLayout add: each expand: false ].
	self layout: itemsLayout
]

{ #category : 'initialization' }
OPPalette >> initializePresenters [
	self newSelectionTool.
	self newSeparator
]

{ #category : 'accessing' }
OPPalette >> items [
	^ items
]

{ #category : 'creating - entries' }
OPPalette >> newConnectionCreationEntry: aFactoryBlock [

	^ self newEntryWithTool: OPConnectionCreationTool new factory: aFactoryBlock
]

{ #category : 'creating - entries' }
OPPalette >> newConnectionCreationTool: aFactoryBlock [

	^ self newTool: OPConnectionCreationTool new factory: aFactoryBlock
]

{ #category : 'creating - entries' }
OPPalette >> newConnectionCreationTool: aLabel factory: aBlock icon: anIcon [

	self
		newTool: OPConnectionCreationTool new
		label: aLabel
		factory: aBlock
		icon: anIcon
]

{ #category : 'creating - entries' }
OPPalette >> newCreationEntry: aFactoryBlock [

	^ self newEntryWithTool: OPNodeCreationTool new factory: aFactoryBlock
]

{ #category : 'creating - entries' }
OPPalette >> newCreationTool: aFactoryBlock [

	^ self newTool: OPNodeCreationTool new factory: aFactoryBlock
]

{ #category : 'creating - entries' }
OPPalette >> newCreationTool: aLabel factory: aBlock icon: anIcon [

	self
		newTool: OPNodeCreationTool new
		label: aLabel
		factory: aBlock
		icon: anIcon
]

{ #category : 'private' }
OPPalette >> newEntryWithTool: aTool factory: aFactoryBlock [

	| entry |
	entry := self addEntry.
	entry tool: (aTool palette: self).
	entry factory: aFactoryBlock.
	^ entry
]

{ #category : 'private' }
OPPalette >> newSelectionTool [

	| item tool |
	item := self addEntry.
	(tool := OPSelectionTool new) palette: self.
	item
		label: 'Select';
		action: [ self selectItem: item tool: tool ];
		shortcut: Character escape asKeyCombination;
		iconBlock: [ OPCoreIcons opSelectIcon ]
]

{ #category : 'protocol' }
OPPalette >> newSeparator [
	| item |
	item := self newLabel.
	items add: item
]

{ #category : 'private' }
OPPalette >> newTool: aTool factory: aFactoryBlock [

	| item |
	item := self addEntry.
	aTool
		palette: self;
		factory: aFactoryBlock.
	item action: [ self selectItem: item tool: aTool ].
	^ item
]

{ #category : 'private' }
OPPalette >> newTool: aTool label: aLabel factory: aBlock icon: anIcon [

	| item |
	item := self newTool: aTool factory: aBlock.
	item
		label: aLabel;
		icon: anIcon
]

{ #category : 'building widgets' }
OPPalette >> rebuildWidget [

	self initializeLayout
]

{ #category : 'updating' }
OPPalette >> refreshIcons [

	| collectedIcons |
	self entries do: #refreshIcon.
	diagramController ifNil: [ ^ self ].
	collectedIcons := OPPaletteIconCollector collectIconsFor: diagramController palette: self.
	self entries do: [ :eachEntry |
		eachEntry iconBlock ifNil: [ collectedIcons at: eachEntry label ifPresent: [ :freshIcon | eachEntry icon: freshIcon ] ] ]
]

{ #category : 'removing' }
OPPalette >> removeAll [
	items := OrderedCollection new.
	self initializePresenters
]

{ #category : 'private' }
OPPalette >> selectEntry: anEntry [

	selectedTool ifNotNil: [ selectedTool deselect ].
	selectedItem ifNotNil: [ selectedItem state: false ].
	selectedTool := anEntry tool.
	selectedItem := anEntry.
	anEntry select
]

{ #category : 'private' }
OPPalette >> selectItem: anItem tool: aTool [

	selectedTool ifNotNil: [ selectedTool deselect ].
	selectedItem ifNotNil: [ selectedItem state: false ].
	(selectedTool := aTool) select.
	(selectedItem := anItem) state: true
]

{ #category : 'private' }
OPPalette >> selectSelectionTool [
	items first performAction
]

{ #category : 'private' }
OPPalette >> selectTool: aTool [

	selectedTool ifNotNil: [
			selectedTool deselect.
			selectedItem ifNotNil: [
					selectedItem state: false.
					selectedItem := nil ] ].
	(selectedTool := aTool) select
]

{ #category : 'private' }
OPPalette >> selectedTool [
	^ selectedTool
]

{ #category : 'accessing' }
OPPalette >> workbench [
	^ self editor workbench
]
