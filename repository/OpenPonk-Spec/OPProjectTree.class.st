"
Spec presenter that displays the domain model entities and diagram views of the current project in a hierarchical tree structure. 
Interacts with the OPViewModelRegistry to build the tree and provides context menus for model manipulation.
"
Class {
	#name : 'OPProjectTree',
	#superclass : 'OPAbstractProjectTree',
	#category : 'OpenPonk-Spec-Windows',
	#package : 'OpenPonk-Spec',
	#tag : 'Windows'
}

{ #category : 'specs' }
OPProjectTree class >> title [
	^ 'Project Tree'
]

{ #category : 'menu' }
OPProjectTree >> buildContextMenu [

	| rootGroup |
	self selectedItem ifNil: [ ^ nil ].

	rootGroup := CmCommandGroup forSpec.
	rootGroup beRoot.

	(OPProjectTreeCommand allSubclasses reject: [ :each |
		 each isAbstract ]) do: [ :cmdClass |
			| cmd |
			cmd := cmdClass new.
			cmd context: self.
			cmd canBeExecuted ifTrue: [ rootGroup register: cmd asSpecCommand ] ].
	^ rootGroup asMenuPresenter
]

{ #category : 'initialization' }
OPProjectTree >> initializeTree [

	tree := self newTree.
	tree
		roots: #(  );
		contextMenu: [ self buildContextMenu ];
		display: [ :aViewModel | aViewModel modelDisplayString ];
		children: [ :aViewModel |
				aViewModel children sorted: [ :childViewModelA :childViewModelB |
						childViewModelA modelDisplayString <= childViewModelB modelDisplayString ] ];
		displayIcon: [ :aViewModel | aViewModel icon ].
	tree whenExpandChangedDo: [ :anAnnouncement | self handleExpandChanged: anAnnouncement ]
]

{ #category : 'initialization' }
OPProjectTree >> initializeWindow: aWindow [

	super initializeWindow: aWindow.
	aWindow initialExtent: 600 @ 800
]

{ #category : 'private' }
OPProjectTree >> subscribeToProjectEvents [

	self projectController ifNotNil: [ :controller |
			controller project ifNotNil: [ :activeProject |
					activeProject announcer weak
						when: OPModelAdded send: #refresh to: self;
						when: OPModelRemoved send: #refresh to: self;
						when: OPProjectRenamed send: #refresh to: self ].
			controller undoManager announcer weak when: OPUndoRedoChanged send: #undoRedoChanged: to: self ]
]
