"
Main Spec 2 window for the offline interactive OpenPonk user guide. Combines a searchable plugin-filtered table of contents tree, browsing history and sequential navigation controls, dynamic in-place quick-setup widget embedding, theme-reactive Microdown rendering, and external online documentation access.
"
Class {
	#name : 'OPUserGuidePresenter',
	#superclass : 'SpPresenter',
	#instVars : [
		'catalog',
		'actionDispatcher',
		'searchInput',
		'tocTree',
		'backButton',
		'forwardButton',
		'previousButton',
		'nextButton',
		'onlineDocsButton',
		'contentPresenter',
		'widgetContainerLayout',
		'quickSetupPresenter',
		'isQuickSetupMounted',
		'currentTopic',
		'history',
		'historyIndex',
		'isUpdatingSelection'
	],
	#category : 'OpenPonk-Spec-Guide',
	#package : 'OpenPonk-Spec',
	#tag : 'Guide'
}

{ #category : 'accessing' }
OPUserGuidePresenter class >> existingOpenPresenter [

	^ self allInstances detect: [ :each | each hasWindow and: [ each window isOpen ] ] ifNone: [ nil ]
]

{ #category : 'accessing' }
OPUserGuidePresenter class >> initialExtent [

	| available |
	available := self currentWorld extent - (80 @ 100).
	^ (960 @ 640 min: available) max: 640 @ 420
]

{ #category : 'world menu' }
OPUserGuidePresenter class >> menuCommandOn: aBuilder [

	<worldMenu>
	(aBuilder item: #'OpenPonk User Guide')
		parent: #Help;
		order: 0.5;
		action: [ self open ];
		icon: OPCoreIcons openponkIcon;
		help: 'Open the offline interactive OpenPonk User Guide.';
		withSeparatorAfter
]

{ #category : 'instance creation' }
OPUserGuidePresenter class >> open [

	<script>
	^ self openForPlugin: nil
]

{ #category : 'instance creation' }
OPUserGuidePresenter class >> openForPlugin: aPluginOrNil [

	| presenter targetTopic |
	presenter := self existingOpenPresenter.
	presenter ifNotNil: [
			targetTopic := presenter catalog topicForPlugin: aPluginOrNil.
			targetTopic ifNotNil: [ presenter navigateToTopic: targetTopic ].
			presenter window withAdapterDo: [ :adapter | adapter widget ifNotNil: [ :morph | morph activate ] ].
			^ presenter ].
	presenter := self newApplication: OPApplication current model: OPUserGuideCatalog default.
	presenter open.
	aPluginOrNil ifNotNil: [
		(presenter catalog topicForPlugin: aPluginOrNil) ifNotNil: [ :topic | presenter navigateToTopic: topic ] ].
	^ presenter
]

{ #category : 'instance creation' }
OPUserGuidePresenter class >> openTopicId: aTopicId [

	| presenter |
	presenter := self open.
	(presenter catalog topicWithId: aTopicId) ifNotNil: [ :topic | presenter navigateToTopic: topic ].
	^ presenter
]

{ #category : 'private' }
OPUserGuidePresenter >> applyQuickSetupVisibility [

	widgetContainerLayout adapter ifNil: [ ^ self ].
	widgetContainerLayout adapter widget ifNotNil: [ :containerMorph |
			containerMorph submorphs do: [ :eachPanel | eachPanel vResizing: #shrinkWrap ].
			isQuickSetupMounted
				ifTrue: [
						containerMorph
							disableTableLayout: false;
							visible: true;
							vResizing: #shrinkWrap.
						quickSetupPresenter relayoutContainerHierarchy ]
				ifFalse: [
						containerMorph
							visible: false;
							disableTableLayout: true;
							vResizing: #rigid;
							height: 0 ].
			containerMorph owner ifNotNil: [ :parentMorph | parentMorph layoutChanged ] ]
]

{ #category : 'private' }
OPUserGuidePresenter >> applySearchQuery: aQueryString [

	| trimmed |
	trimmed := aQueryString trimBoth.
	trimmed
		ifEmpty: [
				tocTree children: [ :eachTopic | eachTopic children ].
				self populateTreeRoots: catalog rootTopics.
				tocTree expandAll ]
		ifNotEmpty: [
				tocTree children: [ :eachTopic | #(  ) ].
				self populateTreeRoots: (catalog searchTopicsMatching: trimmed) ].
	currentTopic ifNotNil: [ self syncTreeSelectionTo: currentTopic ]
]

{ #category : 'private' }
OPUserGuidePresenter >> availableContentWidth [

	contentPresenter withAdapterDo: [ :contentAdapter |
		contentAdapter widget ifNotNil: [ :textMorph | ^ textMorph width rounded - 36 max: 620 ] ].
	^ 620
]

{ #category : 'accessing - spec' }
OPUserGuidePresenter >> backButton [

	^ backButton
]

{ #category : 'accessing' }
OPUserGuidePresenter >> catalog [

	^ catalog
]

{ #category : 'initialization' }
OPUserGuidePresenter >> connectPresenters [

	super connectPresenters.
	searchInput whenTextChangedDo: [ :query | self applySearchQuery: query ].
	tocTree whenSelectionChangedDo: [ :selection |
		isUpdatingSelection ifFalse: [ selection selectedItem ifNotNil: [ :topic | self navigateToTopic: topic ] ] ].
	self populateTreeRoots: catalog rootTopics.
	tocTree expandAll.
	catalog defaultTopic ifNotNil: [ :initialTopic | self navigateToTopic: initialTopic ]
]

{ #category : 'accessing - spec' }
OPUserGuidePresenter >> contentPresenter [

	^ contentPresenter
]

{ #category : 'private' }
OPUserGuidePresenter >> currentContentScrollValue [

	contentPresenter withAdapterDo: [ :contentAdapter |
			contentAdapter widget ifNotNil: [ :textMorph |
					| scrollPane |
					scrollPane := textMorph scrollPane.
					^ scrollPane hScrollbarValue @ scrollPane vScrollbarValue ] ].
	^ 0 @ 0
]

{ #category : 'accessing' }
OPUserGuidePresenter >> currentTopic [

	^ currentTopic
]

{ #category : 'layout' }
OPUserGuidePresenter >> defaultLayout [

	| topBar leftColumn rightColumn mainArea |
	topBar := SpBoxLayout newLeftToRight
		          spacing: 4;
		          vAlignCenter;
		          add: backButton width: 28;
		          add: forwardButton width: 28;
		          add: SpNullPresenter new width: 8;
		          add: previousButton width: (self widthForButton: previousButton);
		          add: nextButton width: (self widthForButton: nextButton);
		          add: SpNullPresenter new;
		          add: onlineDocsButton width: (self widthForButton: onlineDocsButton);
		          yourself.
	leftColumn := SpBoxLayout newTopToBottom
		              spacing: 6;
		              add: searchInput expand: false;
		              add: tocTree;
		              yourself.
	rightColumn := SpBoxLayout newTopToBottom
		               spacing: 6;
		               add: contentPresenter;
		               add: widgetContainerLayout expand: false;
		               yourself.
	mainArea := SpPanedLayout newLeftToRight
		            positionOfSlider: 0.28;
		            add: leftColumn;
		            add: rightColumn;
		            yourself.
	^ SpBoxLayout newTopToBottom
		  borderWidth: 6;
		  spacing: 6;
		  add: topBar expand: false;
		  add: mainArea;
		  yourself
]

{ #category : 'private' }
OPUserGuidePresenter >> deferSyncTreeSelectionTo: aTopic [

	self currentWorld defer: [ currentTopic = aTopic ifTrue: [ self syncTreeSelectionTo: aTopic ] ]
]

{ #category : 'private' }
OPUserGuidePresenter >> displayTopic: aTopic [

	currentTopic := aTopic.
	self syncTreeSelectionTo: aTopic.
	self updateQuickSetupFor: aTopic.
	self renderTopicContent: aTopic.
	self updateNavigationButtons
]

{ #category : 'accessing - spec' }
OPUserGuidePresenter >> forwardButton [

	^ forwardButton
]

{ #category : 'navigation' }
OPUserGuidePresenter >> goBack [

	historyIndex > 1 ifFalse: [ ^ self ].
	historyIndex := historyIndex - 1.
	self displayTopic: (history at: historyIndex)
]

{ #category : 'navigation' }
OPUserGuidePresenter >> goForward [

	historyIndex < history size ifFalse: [ ^ self ].
	historyIndex := historyIndex + 1.
	self displayTopic: (history at: historyIndex)
]

{ #category : 'navigation' }
OPUserGuidePresenter >> goToNextTopic [

	| flat currentIndex |
	flat := catalog flatTopics.
	currentIndex := flat indexOf: currentTopic.
	(currentIndex > 0 and: [ currentIndex < flat size ]) ifTrue: [ self navigateToTopic: (flat at: currentIndex + 1) ]
]

{ #category : 'navigation' }
OPUserGuidePresenter >> goToPreviousTopic [

	| flat currentIndex |
	flat := catalog flatTopics.
	currentIndex := flat indexOf: currentTopic.
	currentIndex > 1 ifTrue: [ self navigateToTopic: (flat at: currentIndex - 1) ]
]

{ #category : 'initialization' }
OPUserGuidePresenter >> initializePresenters [

	super initializePresenters.
	catalog ifNil: [ catalog := OPUserGuideCatalog default ].
	actionDispatcher := OPGuideActionDispatcher forPluginRegistry: catalog pluginRegistry.
	history := OrderedCollection new.
	historyIndex := 0.
	isQuickSetupMounted := false.
	isUpdatingSelection := false.
	backButton := self newButton
		              addStyle: 'flat';
		              icon: (self iconNamed: #back);
		              help: 'Back';
		              enabled: false;
		              action: [ self goBack ];
		              yourself.
	forwardButton := self newButton
		                 addStyle: 'flat';
		                 icon: (self iconNamed: #forward);
		                 help: 'Forward';
		                 enabled: false;
		                 action: [ self goForward ];
		                 yourself.
	previousButton := self newButton
		                  addStyle: 'flat';
		                  label: 'Previous';
		                  enabled: false;
		                  action: [ self goToPreviousTopic ];
		                  yourself.
	nextButton := self newButton
		              addStyle: 'flat';
		              label: 'Next';
		              enabled: false;
		              action: [ self goToNextTopic ];
		              yourself.
	onlineDocsButton := self newButton
		                    addStyle: 'flat';
		                    icon: (self iconNamed: #book);
		                    label: 'Open Online Docs';
		                    action: [ actionDispatcher openExternalUrl: catalog onlineDocsUrl ];
		                    yourself.
	searchInput := self newTextInput
		               placeholder: 'Search guide...';
		               yourself.
	tocTree := self newTree
		           display: #title;
		           children: [ :eachTopic | eachTopic children ];
		           yourself.
	quickSetupPresenter := self instantiate: OPGuideQuickSetupPresenter.
	widgetContainerLayout := SpBoxLayout newTopToBottom
		                         add: quickSetupPresenter expand: false;
		                         yourself.
	contentPresenter := self instantiate: MicTextPresenter.
	self whenBuiltDo: [ :anAdapter |
			self applyQuickSetupVisibility.
			self refreshSearchInputColors ]
]

{ #category : 'initialization' }
OPUserGuidePresenter >> initializeWindow: aWindow [

	super initializeWindow: aWindow.
	OPDiagramTheme announcer unsubscribe: self.
	OPDiagramTheme announcer weak when: OPThemeChanged send: #refreshTheme to: self.
	aWindow
		windowIcon: OPCoreIcons openponkIcon;
		title: 'OpenPonk User Guide';
		initialExtent: self class initialExtent;
		whenClosedDo: [ OPDiagramTheme announcer unsubscribe: self ]
]

{ #category : 'accessing' }
OPUserGuidePresenter >> isQuickSetupMounted [

	^ isQuickSetupMounted
]

{ #category : 'navigation' }
OPUserGuidePresenter >> navigateToRelativePath: aRelativePath [

	(catalog topicForRelativePath: aRelativePath fromTopic: currentTopic) ifNotNil: [ :targetTopic |
		self navigateToTopic: targetTopic ]
]

{ #category : 'navigation' }
OPUserGuidePresenter >> navigateToTopic: aTopic [

	| resolvedTopic |
	aTopic ifNil: [ ^ self ].
	resolvedTopic := aTopic hasContent
		                 ifTrue: [ aTopic ]
		                 ifFalse: [ aTopic allTopics detect: #hasContent ifNone: [ ^ self ] ].
	currentTopic = resolvedTopic ifTrue: [
			aTopic = resolvedTopic ifFalse: [ self deferSyncTreeSelectionTo: resolvedTopic ].
			^ self ].
	historyIndex < history size ifTrue: [ history := history copyFrom: 1 to: historyIndex ].
	history add: resolvedTopic.
	historyIndex := history size.
	self displayTopic: resolvedTopic.
	aTopic = resolvedTopic ifFalse: [ self deferSyncTreeSelectionTo: resolvedTopic ]
]

{ #category : 'accessing - spec' }
OPUserGuidePresenter >> nextButton [

	^ nextButton
]

{ #category : 'accessing - spec' }
OPUserGuidePresenter >> onlineDocsButton [

	^ onlineDocsButton
]

{ #category : 'private' }
OPUserGuidePresenter >> pathToTopic: aTopic in: aTopicCollection [

	aTopicCollection do: [ :eachTopic |
			eachTopic = aTopic ifTrue: [ ^ OrderedCollection with: eachTopic ].
			(self pathToTopic: aTopic in: eachTopic children) ifNotEmpty: [ :childPath |
					childPath addFirst: eachTopic.
					^ childPath ] ].
	^ OrderedCollection new
]

{ #category : 'private' }
OPUserGuidePresenter >> populateTreeRoots: aTopicCollection [

	isUpdatingSelection := true.
	[ tocTree roots: aTopicCollection asOrderedCollection ] ensure: [ isUpdatingSelection := false ]
]

{ #category : 'accessing - spec' }
OPUserGuidePresenter >> previousButton [

	^ previousButton
]

{ #category : 'private' }
OPUserGuidePresenter >> refreshSearchInputColors [

	searchInput withAdapterDo: [ :anAdapter |
			anAdapter widget ifNotNil: [ :textFieldMorph |
					textFieldMorph textArea color: Color transparent.
					textFieldMorph ghostTextRuler ifNotNil: [ :ruler |
							ruler ghostText color: Color transparent.
							ruler textColor: self theme ghostTextColor ] ] ]
]

{ #category : 'updating' }
OPUserGuidePresenter >> refreshTheme [

	self withWindowDo: [ :activeWindow | activeWindow windowIcon: OPCoreIcons openponkIcon ].
	backButton icon: (self iconNamed: #back).
	forwardButton icon: (self iconNamed: #forward).
	onlineDocsButton icon: (self iconNamed: #book).
	self refreshSearchInputColors.
	quickSetupPresenter refreshFromSettings.
	self applyQuickSetupVisibility.
	currentTopic ifNotNil: [ :topic | self renderTopicContent: topic resetScroll: false ]
]

{ #category : 'private' }
OPUserGuidePresenter >> renderTopicContent: aTopic [

	self renderTopicContent: aTopic resetScroll: true
]

{ #category : 'private' }
OPUserGuidePresenter >> renderTopicContent: aTopic resetScroll: shouldResetScroll [

	| effectiveRoot currentDirectory composer markdown renderedText scrollValue |
	effectiveRoot := aTopic effectiveDocsRootIn: catalog docsRoot.
	currentDirectory := (effectiveRoot isNotNil and: [ aTopic filePath isNotNil ])
		                    ifTrue: [ (effectiveRoot resolve: aTopic filePath) parent ]
		                    ifFalse: [ effectiveRoot ].
	composer := OPGuideRichTextComposer new
		            docsRoot: effectiveRoot;
		            currentDirectory: currentDirectory;
		            actionDispatcher: actionDispatcher;
		            navigationBlock: [ :relativePath | self navigateToRelativePath: relativePath ];
		            maxFigureWidth: self availableContentWidth;
		            yourself.
	markdown := catalog markdownForTopic: aTopic.
	renderedText := composer asRichText: markdown.
	scrollValue := shouldResetScroll
		               ifTrue: [ 0 @ 0 ]
		               ifFalse: [ self currentContentScrollValue ].
	contentPresenter text: '' asText.
	contentPresenter text: renderedText.
	contentPresenter withAdapterDo: [ :contentAdapter | contentAdapter setScrollValue: scrollValue ]
]

{ #category : 'accessing - spec' }
OPUserGuidePresenter >> searchInput [

	^ searchInput
]

{ #category : 'accessing - model' }
OPUserGuidePresenter >> setModelBeforeInitialization: aCatalog [

	catalog := aCatalog
]

{ #category : 'private' }
OPUserGuidePresenter >> syncTreeSelectionTo: aTopic [

	| itemPath |
	isUpdatingSelection := true.
	[
		itemPath := self pathToTopic: aTopic in: tocTree roots.
		itemPath ifNotEmpty: [ tocTree selectPathByItems: itemPath scrollToSelection: true ] ] ensure: [ isUpdatingSelection := false ]
]

{ #category : 'accessing - spec' }
OPUserGuidePresenter >> tocTree [

	^ tocTree
]

{ #category : 'private' }
OPUserGuidePresenter >> updateNavigationButtons [

	| flat currentIndex |
	backButton enabled: historyIndex > 1.
	forwardButton enabled: historyIndex < history size.
	flat := catalog flatTopics.
	currentIndex := flat indexOf: currentTopic.
	previousButton enabled: currentIndex > 1.
	nextButton enabled: (currentIndex > 0 and: [ currentIndex < flat size ])
]

{ #category : 'private' }
OPUserGuidePresenter >> updateQuickSetupFor: aTopic [

	isQuickSetupMounted := aTopic widget = 'quick-setup'.
	isQuickSetupMounted ifTrue: [ quickSetupPresenter refreshFromSettings ].
	self applyQuickSetupVisibility
]

{ #category : 'private' }
OPUserGuidePresenter >> widthForButton: aButton [

	^ (StandardFonts defaultFont widthOfString: aButton label) + (aButton icon ifNil: [ 24 ] ifNotNil: [ 42 ])
]
