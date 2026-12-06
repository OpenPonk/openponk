"
Abstract Spec presenter providing shared hierarchical tree state, expansion persistence, scroll-position restoration, and project controller access for project-scoped tree views. Subclasses configure tree display, children, context menus, and optional post-refresh hooks.
"
Class {
	#name : 'OPAbstractProjectTree',
	#superclass : 'SpPresenter',
	#instVars : [
		'tree',
		'projectViewModel',
		'expandedViewModels',
		'projectController'
	],
	#category : 'OpenPonk-Spec-Windows',
	#package : 'OpenPonk-Spec',
	#tag : 'Windows'
}

{ #category : 'menu' }
OPAbstractProjectTree >> buildContextMenu [

	self subclassResponsibility
]

{ #category : 'private' }
OPAbstractProjectTree >> captureExpandedViewModels [

	| capturedViewModels |
	tree roots ifEmpty: [ ^ self ].
	capturedViewModels := IdentitySet new.
	tree roots withIndexDo: [ :eachRootItem :rootIndex |
		self captureExpandedViewModelsOf: eachRootItem atPath: { rootIndex } into: capturedViewModels ].
	expandedViewModels := capturedViewModels
]

{ #category : 'private' }
OPAbstractProjectTree >> captureExpandedViewModelsOf: anItem atPath: aPath into: anIdentitySet [

	(tree isExpanded: aPath) ifFalse: [ ^ self ].
	anIdentitySet add: anItem.
	(tree childrenFor: anItem) withIndexDo: [ :eachChildItem :childIndex |
		self captureExpandedViewModelsOf: eachChildItem atPath: (aPath copyWith: childIndex) into: anIdentitySet ]
]

{ #category : 'private' }
OPAbstractProjectTree >> currentShowIndex [
	"Answer the index of the first visible row in the tree widget, or nil if the widget is not built."

	^ tree adapter ifNotNil: [ :treeAdapter | treeAdapter widget ifNotNil: [ :tableWidget | tableWidget showIndex ] ]
]

{ #category : 'layout' }
OPAbstractProjectTree >> defaultLayout [
	"Answers the default layout containing the tree presenter wrapped in a box layout under a tab."

	^ SpTabLayout new
		  add: (SpBoxLayout newTopToBottom
				   add: tree;
				   yourself)
		  label: self class title;
		  yourself
]

{ #category : 'private' }
OPAbstractProjectTree >> expandItem: anItem atPath: aPath currentDepth: currentDepthInteger maxDepth: maxDepthInteger [

	currentDepthInteger <= maxDepthInteger ifFalse: [ ^ self ].
	tree expandPath: aPath.
	self expandedViewModels add: anItem.
	currentDepthInteger < maxDepthInteger ifTrue: [
			(tree childrenFor: anItem) withIndexDo: [ :eachChildItem :childIndex |
					self
						expandItem: eachChildItem
						atPath: (aPath copyWith: childIndex)
						currentDepth: currentDepthInteger + 1
						maxDepth: maxDepthInteger ] ]
]

{ #category : 'actions' }
OPAbstractProjectTree >> expandToDepth: maxDepthInteger [

	tree roots withIndexDo: [ :eachRootItem :rootIndex |
			self
				expandItem: eachRootItem
				atPath: { rootIndex }
				currentDepth: 2
				maxDepth: maxDepthInteger "depth 1 is the root - expanding the root expands to level 2" ]
]

{ #category : 'accessing' }
OPAbstractProjectTree >> expandedViewModels [
	"Answer the set of currently expanded tree items."

	^ expandedViewModels
]

{ #category : 'event handling' }
OPAbstractProjectTree >> handleExpandChanged: anAnnouncement [

	anAnnouncement expanded
		ifTrue: [ self expandedViewModels add: anAnnouncement item ]
		ifFalse: [ self expandedViewModels remove: anAnnouncement item ifAbsent: [ ] ]
]

{ #category : 'initialization' }
OPAbstractProjectTree >> initialize [

	super initialize.
	expandedViewModels := IdentitySet new
]

{ #category : 'initialization' }
OPAbstractProjectTree >> initializePresenters [

	self initializeTree
]

{ #category : 'initialization' }
OPAbstractProjectTree >> initializeTree [

	self subclassResponsibility
]

{ #category : 'opening' }
OPAbstractProjectTree >> openOn: aProjectViewModel [

	projectViewModel := aProjectViewModel.
	expandedViewModels := IdentitySet new.
	self subscribeToProjectEvents.
	self refresh
]

{ #category : 'private' }
OPAbstractProjectTree >> postRefresh [
	"Hook for subclasses to perform actions after refreshing the tree."

	
]

{ #category : 'accessing' }
OPAbstractProjectTree >> projectController [
	"Answer the active project controller for this tree."

	^ projectController ifNil: [ owner ifNotNil: [ :activeOwner | activeOwner projectController ] ]
]

{ #category : 'accessing' }
OPAbstractProjectTree >> projectController: aProjectController [
	"Set the active project controller for this tree."

	projectController := aProjectController
]

{ #category : 'accessing' }
OPAbstractProjectTree >> projectViewModel [
	"Answer the project view model currently displayed in this tree."

	^ projectViewModel
]

{ #category : 'actions' }
OPAbstractProjectTree >> refresh [

	| savedShowIndex |
	projectViewModel ifNil: [ ^ self ].
	savedShowIndex := self currentShowIndex.
	self captureExpandedViewModels.
	tree roots: { projectViewModel }.
	self expandedViewModels ifEmpty: [ self expandToDepth: 3 ] ifNotEmpty: [ self restoreExpansion ].
	self restoreShowIndex: savedShowIndex.
	self postRefresh
]

{ #category : 'actions' }
OPAbstractProjectTree >> restoreExpansion [

	tree roots withIndexDo: [ :eachRootItem :rootIndex | self restoreExpansionOf: eachRootItem atPath: { rootIndex } ]
]

{ #category : 'private' }
OPAbstractProjectTree >> restoreExpansionOf: anItem atPath: aPath [

	(self expandedViewModels includes: anItem) ifFalse: [ ^ self ].
	tree expandPath: aPath.
	(tree childrenFor: anItem) withIndexDo: [ :eachChildItem :childIndex |
		self restoreExpansionOf: eachChildItem atPath: (aPath copyWith: childIndex) ]
]

{ #category : 'private' }
OPAbstractProjectTree >> restoreShowIndex: aRowIndex [
	"Restore the viewport so that aRowIndex becomes the first visible row, if the widget is built."

	(aRowIndex isNil or: [ aRowIndex <= 1 ]) ifTrue: [ ^ self ].
	tree adapter ifNotNil: [ :treeAdapter |
			treeAdapter widget ifNotNil: [ :tableWidget |
					| targetRowIndex |
					targetRowIndex := (aRowIndex min: tableWidget numberOfRows) max: 1.
					targetRowIndex > 1 ifTrue: [ tableWidget moveShowIndexTo: targetRowIndex ] ] ]
]

{ #category : 'private' }
OPAbstractProjectTree >> selectedItem [

	^ tree selectedItem
]

{ #category : 'private' }
OPAbstractProjectTree >> subscribeToProjectEvents [
	"Hook for subclasses to subscribe to project or undo announcements when opened."

	
]

{ #category : 'accessing - spec' }
OPAbstractProjectTree >> tree [

	^ tree
]

{ #category : 'event handling' }
OPAbstractProjectTree >> undoRedoChanged: anAnnouncement [
	"Refresh tree content only when the recorded command affects the domain model."

	(anAnnouncement command isNil or: [ anAnnouncement command affectsModel ]) ifTrue: [ self refresh ]
]

{ #category : 'accessing' }
OPAbstractProjectTree >> viewModelRegistry [

	^ self projectController viewModelRegistry
]

{ #category : 'accessing - spec' }
OPAbstractProjectTree >> workbench [

	^ owner ifNotNil: [ :activeOwner | activeOwner workbench ]
]
