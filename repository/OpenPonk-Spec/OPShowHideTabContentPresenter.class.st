"
Abstract base Spec presenter for the individual tab pages within OPShowHidePresenter. 
Manages a tree view with checkboxes to track which diagram elements are selected for visibility.
"
Class {
	#name : 'OPShowHideTabContentPresenter',
	#superclass : 'SpPresenter',
	#instVars : [
		'diagramController',
		'tree',
		'selectedItems',
		'viewModelRegistry'
	],
	#category : 'OpenPonk-Spec-Dialogs',
	#package : 'OpenPonk-Spec',
	#tag : 'Dialogs'
}

{ #category : 'layout' }
OPShowHideTabContentPresenter class >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  add: #tree;
		  yourself
]

{ #category : 'private' }
OPShowHideTabContentPresenter >> captureExpandedItemsFrom: aTreeItem into: aSet [

	aTreeItem children do: [ :eachChild |
			eachChild isExpanded ifTrue: [
					aSet add: eachChild data.
					self captureExpandedItemsFrom: eachChild into: aSet ] ]
]

{ #category : 'hooks' }
OPShowHideTabContentPresenter >> childrenFor: anItem [
	^ self subclassResponsibility
]

{ #category : 'initialization' }
OPShowHideTabContentPresenter >> connectPresenters [

	self whenSelectionChangedDo: [ self updateSelectedItems ]
]

{ #category : 'initialization' }
OPShowHideTabContentPresenter >> expandInitialItemsIn: aRootItem [

	aRootItem expandAll
]

{ #category : 'updating' }
OPShowHideTabContentPresenter >> findSelectedItems [
	^ self subclassResponsibility
]

{ #category : 'testing' }
OPShowHideTabContentPresenter >> hasIcon [
	^ self class includesSelector: #iconFor:
]

{ #category : 'hooks' }
OPShowHideTabContentPresenter >> iconFor: anItem [

	^ self subclassResponsibility
]

{ #category : 'hooks' }
OPShowHideTabContentPresenter >> initialRoots [
	^ self subclassResponsibility
]

{ #category : 'initialization' }
OPShowHideTabContentPresenter >> initializePresenters [

	| mainColumn |
	tree := self newTreeTable.
	mainColumn := SpCompositeTableColumn new.
	mainColumn addColumn: ((OPTriStateCheckBoxTableColumn evaluated: [ :modelObject | self selectionStateFor: modelObject ])
			 width: 20;
			 onActivation: [ :modelObject | self processAndUpdateSelected: modelObject ];
			 onDeactivation: [ :modelObject | self processAndUpdateUnselected: modelObject ];
			 yourself).
	self hasIcon ifTrue: [
			mainColumn addColumn: ((SpImageTableColumn evaluated: [ :modelObject | self iconFor: modelObject ])
					 width: 20;
					 yourself) ].
	mainColumn addColumn: (SpStringTableColumn evaluated: [ :modelObject | self nameFor: modelObject ]).
	tree
		addColumn: mainColumn;
		roots: self initialRoots;
		hideColumnHeaders;
		children: [ :item | self childrenFor: item ];
		whenBuiltDo: [ :buildWidget | self expandInitialItemsIn: buildWidget widget dataSource rootItem ];
		searchMatching: [ :item :pattern | (self nameFor: item) asString trimBoth asLowercase includesSubstring: pattern asLowercase ]
]

{ #category : 'testing' }
OPShowHideTabContentPresenter >> isSelected: anItem [

	^ (self selectionStateFor: anItem) = #checked
]

{ #category : 'hooks' }
OPShowHideTabContentPresenter >> nameFor: anItem [
	^ self subclassResponsibility
]

{ #category : 'accessing' }
OPShowHideTabContentPresenter >> processAndUpdateSelected: anAddedItem [
	| addedElements |
	addedElements := self selected: anAddedItem.
	self announcer
		announce: (OPShowHideElementsSelected elements: addedElements)
]

{ #category : 'accessing' }
OPShowHideTabContentPresenter >> processAndUpdateUnselected: aRemovedItem [
	| removedElements |
	removedElements := self unselected: aRemovedItem.
	self announcer
		announce: (OPShowHideElementsUnselected elements: removedElements)
]

{ #category : 'updating' }
OPShowHideTabContentPresenter >> refreshContent [

	| expandedItems |
	selectedItems := self findSelectedItems.
	expandedItems := Set new.
	tree withAdapterDo: [ :treeAdapter | self captureExpandedItemsFrom: treeAdapter widget dataSource rootItem into: expandedItems ].
	tree roots: self initialRoots.
	tree withAdapterDo: [ :treeAdapter | self restoreExpandedItems: expandedItems in: treeAdapter widget dataSource rootItem ].
	tree refresh
]

{ #category : 'updating' }
OPShowHideTabContentPresenter >> refreshTheme [

	self refreshContent
]

{ #category : 'private' }
OPShowHideTabContentPresenter >> restoreExpandedItems: anExpandedSet in: aTreeItem [

	aTreeItem children do: [ :eachChild |
			(anExpandedSet includes: eachChild data) ifTrue: [
					eachChild expand.
					self restoreExpandedItems: anExpandedSet in: eachChild ] ]
]

{ #category : 'hooks' }
OPShowHideTabContentPresenter >> selected: anAddedItem [
	^ self subclassResponsibility
]

{ #category : 'accessing' }
OPShowHideTabContentPresenter >> selectedItems [
	^ selectedItems ifNil: [ self updateSelectedItems ]
]

{ #category : 'testing' }
OPShowHideTabContentPresenter >> selectionStateFor: anItem [

	^ self selectionStateForItem: anItem
]

{ #category : 'testing' }
OPShowHideTabContentPresenter >> selectionStateForElements: aCollection [

	| shownCount |
	aCollection ifEmpty: [ ^ #unchecked ].
	shownCount := aCollection count: [ :eachElement | self selectedItems includes: (viewModelRegistry viewModelFor: eachElement) ].
	shownCount = 0 ifTrue: [ ^ #unchecked ].
	shownCount = aCollection size ifTrue: [ ^ #checked ].
	^ #partial
]

{ #category : 'testing' }
OPShowHideTabContentPresenter >> selectionStateForItem: anItem [

	^ (self selectedItems includes: anItem)
		  ifTrue: [ #checked ]
		  ifFalse: [ #unchecked ]
]

{ #category : 'accessing - model' }
OPShowHideTabContentPresenter >> setModelBeforeInitialization: aDiagramController [
    diagramController := aDiagramController.
    viewModelRegistry := diagramController editor workbench projectController viewModelRegistry
]

{ #category : 'hooks' }
OPShowHideTabContentPresenter >> unselected: aRemovedItem [

	^ self subclassResponsibility
]

{ #category : 'updating' }
OPShowHideTabContentPresenter >> updateSelectedItems [

	selectedItems := self findSelectedItems.
	tree refresh.
	^ selectedItems
]

{ #category : 'enumerating' }
OPShowHideTabContentPresenter >> whenSelectionChangedDo: aBlock [

	^ self announcer
		  when: OPShowHideSelectionChanged
		  do: aBlock
		  for: (aBlock receiver ifNil: [ self ])
]
