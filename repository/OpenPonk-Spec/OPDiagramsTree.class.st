"
Spec presenter displaying the project, its root domain models, and their associated diagram views in a three-level hierarchical tree. Provides context menus for diagram and model operations and synchronizes selection with the active workbench editor.
"
Class {
	#name : 'OPDiagramsTree',
	#superclass : 'OPAbstractProjectTree',
	#category : 'OpenPonk-Spec-Windows',
	#package : 'OpenPonk-Spec',
	#tag : 'Windows'
}

{ #category : 'specs' }
OPDiagramsTree class >> title [
	^ 'Diagrams'
]

{ #category : 'actions' }
OPDiagramsTree >> activateItem: anItem [
	(anItem isNotNil and: [ anItem isDiagramElement ]) ifFalse: [ ^ self ].
	self openDiagram: anItem
]

{ #category : 'menu' }
OPDiagramsTree >> buildContextMenu [
	| selectedNode |
	selectedNode := self selectedItem.
	selectedNode ifNil: [ ^ nil ].
	selectedNode isDiagramElement ifTrue: [
		^ self contextMenuForDiagram: selectedNode ].
	^ self contextMenuForViewModel: selectedNode
]

{ #category : 'private' }
OPDiagramsTree >> childrenForNode: aNode [

	aNode ifNil: [ ^ #(  ) ].
	aNode isDiagramElement ifTrue: [ ^ #(  ) ].
	aNode = projectViewModel ifTrue: [
			^ aNode children sorted: [ :childViewModelA :childViewModelB |
				  childViewModelA modelDisplayString <= childViewModelB modelDisplayString ] ].
	^ (self project diagramsOf: aNode model) asArray
]

{ #category : 'menu' }
OPDiagramsTree >> contextMenuForDiagram: aDiagram [
	^ self newMenu
		addGroup: [ :group |
			group
				addItem: [ :item |
					item
						name: 'Open diagram';
						action: [ self openDiagram: aDiagram ];
						iconName: #glamorousOpen ];
				addItem: [ :item |
					item
						name: 'Copy diagram...';
						action: [ self copyDiagram: aDiagram ];
						iconName: #smallCopy ];
				addItem: [ :item |
					item
						name: 'Rename diagram';
						action: [ self renameDiagram: aDiagram ];
						iconName: #glamorousEdit ] ];
		addGroup: [ :group |
			group addItem: [ :item |
				item
					name: 'Delete diagram';
					action: [ self deleteDiagram: aDiagram ];
					iconName: #glamorousTrash;
					enabled: [ self isDeleteAllowedFor: aDiagram ] ] ];
		addGroup: [ :group |
			group addItem: [ :item |
				item
					name: 'Inspect Diagram';
					action: [ aDiagram inspect ];
					iconName: #glamorousInspect ] ];
		yourself
]

{ #category : 'menu' }
OPDiagramsTree >> contextMenuForViewModel: aViewModel [

	| rootGroup menuPresenter |
	rootGroup := CmCommandGroup forSpec.
	rootGroup beRoot.
	(OPProjectTreeCommand allSubclasses reject: [ :eachClass | eachClass isAbstract ]) do: [ :commandClass |
			| command |
			command := commandClass new.
			command context: self.
			command canBeExecuted ifTrue: [ rootGroup register: command asSpecCommand ] ].
	menuPresenter := rootGroup asMenuPresenter.
	^ menuPresenter
]

{ #category : 'actions' }
OPDiagramsTree >> copyDiagram: aDiagram [

	| newName newDiagram |
	newName := nil.
	[
		newName := UIManager default
			           request: ('Copy {1}. New name: ' format: { (self displayForNode: aDiagram) })
			           initialAnswer: 'Copy of ' , aDiagram name
			           title: 'Copy' ] doWhileTrue: [ newName isNotNil and: [ newName trimBoth isEmpty or: [ newName = aDiagram name ] ] ].
	newName ifNil: [ ^ self ].
	self projectController updateDiagrams.
	newDiagram := self project copyDiagram: aDiagram named: newName.
	self project announcer announce: (OPDiagramAdded diagram: newDiagram).
	self workbench ifNotNil: [ :activeWorkbench | activeWorkbench openEditorOnDiagram: newDiagram ]
]

{ #category : 'actions' }
OPDiagramsTree >> deleteDiagram: aDiagram [

	(UIManager default confirm: 'Delete ' , (self displayForNode: aDiagram) , '?' label: 'Delete') ifFalse: [ ^ self ].
	self workbench deleteDiagram: aDiagram.
	self refresh
]

{ #category : 'event handling' }
OPDiagramsTree >> diagramFocused [

	self refresh
]

{ #category : 'event handling' }
OPDiagramsTree >> diagramUnfocused [

	tree unselectAll
]

{ #category : 'private' }
OPDiagramsTree >> displayForNode: aNode [

	aNode isDiagramElement ifTrue: [ ^ aNode name , ' (Diagram)' ].
	^ aNode modelDisplayString
]

{ #category : 'private' }
OPDiagramsTree >> iconForNode: aNode [
	aNode isDiagramElement ifTrue: [
		^ (self viewModelRegistry viewModelFor: aNode modelElement) icon ].
	^ aNode icon
]

{ #category : 'initialization' }
OPDiagramsTree >> initializeTree [
	tree := self newTree.
	tree
		roots: #();
		contextMenu: [ self buildContextMenu ];
		display: [ :aNode | self displayForNode: aNode ];
		children: [ :aNode | self childrenForNode: aNode ];
		displayIcon: [ :aNode | self iconForNode: aNode ];
		whenActivatedDo: [ :selection | self activateItem: selection selectedItem ];
		whenExpandChangedDo: [ :anAnnouncement | self handleExpandChanged: anAnnouncement ]
]

{ #category : 'testing' }
OPDiagramsTree >> isDeleteAllowedFor: aDiagram [
	^ self project isNotNil and: [
		(self project diagramsOf: aDiagram modelElement) size > 1 ]
]

{ #category : 'actions' }
OPDiagramsTree >> openDiagram: aDiagram [
	UIManager default showWaitCursorWhile: [
		self workbench openEditorOnDiagram: aDiagram ]
]

{ #category : 'private' }
OPDiagramsTree >> postRefresh [

	self selectActiveDiagram
]

{ #category : 'accessing' }
OPDiagramsTree >> project [
	^ self projectController ifNotNil: [ :controller | controller project ]
]

{ #category : 'actions' }
OPDiagramsTree >> renameDiagram: aDiagram [

	| diagramName |
	diagramName := nil.
	[
	diagramName := UIManager default
		               request: 'Rename ' , (self displayForNode: aDiagram)
		               initialAnswer: aDiagram name
		               title: 'Rename' ] doWhileTrue: [
		diagramName isNotNil and: [ diagramName trimBoth isEmpty or: [ diagramName = aDiagram name ] ] ].
	diagramName ifNil: [ ^ self ].
	self renameDiagram: aDiagram to: diagramName
]

{ #category : 'actions' }
OPDiagramsTree >> renameDiagram: aDiagram to: aNewName [
	self projectController renameDiagram: aDiagram to: aNewName
]

{ #category : 'private' }
OPDiagramsTree >> selectActiveDiagram [
	self project ifNil: [ ^ self ].
	self project diagrams
		detect: [ :eachDiagram | eachDiagram isSelected ]
		ifFound: [ :selectedDiagram | tree selectItem: selectedDiagram ]
]
