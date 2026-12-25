"
Unit and UI integration tests for the in-Pharo OpenPonk user guide window, navigation history, search, in-place quick setup mounting, plugin jump, theme refresh, and Help world menu registration.
"
Class {
	#name : 'OPUserGuidePresenterTest',
	#superclass : 'OPAbstractUITest',
	#instVars : [
		'registry',
		'catalog',
		'guide',
		'window'
	],
	#category : 'OpenPonk-Spec-Tests-Guide',
	#package : 'OpenPonk-Spec-Tests',
	#tag : 'Guide'
}

{ #category : 'running' }
OPUserGuidePresenterTest >> setUp [

	| memoryRoot |
	super setUp.
	memoryRoot := FileSystem memory root / 'user-guide'.
	(memoryRoot / 'notations') ensureCreateDirectory.
	memoryRoot / 'toc.json' writeStreamDo: [ :stream |
			stream nextPutAll: '{
  "version": 1,
  "topics": [
    { "id": "welcome", "title": "Welcome", "file": "welcome.md", "widget": "quick-setup" },
    { "id": "shortcuts", "title": "Shortcuts", "file": "shortcuts.md" },
    {
      "id": "notations",
      "title": "Notations",
      "children": [
        { "id": "primary", "title": "Primary Notation", "file": "notations/primary.md", "pluginClass": "OPTestPlugin" }
      ]
    }
  ]
}' ].
	memoryRoot / 'welcome.md' writeStreamDo: [ :stream |
			stream nextPutAll: '# Welcome Page

See [Keyboard Shortcuts](shortcuts.md).' ].
	memoryRoot / 'shortcuts.md' writeStreamDo: [ :stream |
			stream nextPutAll: '# Shortcuts

Press `Ctrl+S` to save.' ].
	memoryRoot / 'notations' / 'primary.md' writeStreamDo: [ :stream | stream nextPutAll: '# Primary Notation Guide' ].
	registry := OPPluginRegistry new.
	registry add: OPTestPlugin new.
	catalog := OPUserGuideCatalog forDocsRoot: memoryRoot pluginRegistry: registry.
	guide := OPUserGuidePresenter newApplication: OPApplication current model: catalog
]

{ #category : 'running' }
OPUserGuidePresenterTest >> tearDown [

	window ifNotNil: [ :activeWindow | activeWindow close ].
	guide ifNotNil: [ :activeGuide | activeGuide withWindowDo: [ :activeWindow | activeWindow close ] ].
	OPDiagramTheme announcer unsubscribe: guide.
	super tearDown
]

{ #category : 'tests' }
OPUserGuidePresenterTest >> testBuildsWindowDisplaysDefaultTopicAndMountsQuickSetupInPlace [

	| initialWidget |
	window := guide open.
	initialWidget := guide adapter widget.

	self assert: guide currentTopic id equals: 'welcome'.
	self assert: guide isQuickSetupMounted description: 'Quick setup panel should be mounted for topics declaring quick-setup widget'.
	self
		assert: (guide contentPresenter text asString includesSubstring: 'Welcome Page')
		description: 'Rendered guide content should contain the topic heading'.

	guide navigateToTopic: (catalog topicWithId: 'shortcuts').
	self assert: guide currentTopic id equals: 'shortcuts'.
	self deny: guide isQuickSetupMounted description: 'Quick setup panel must unmount on topics without a widget'.
	self assert: guide adapter widget identicalTo: initialWidget.

	guide navigateToTopic: (catalog topicWithId: 'welcome').
	self assert: guide isQuickSetupMounted description: 'Quick setup panel should remount when returning to a widget topic'.
	self assert: guide adapter widget identicalTo: initialWidget
]

{ #category : 'tests' }
OPUserGuidePresenterTest >> testExistingOpenPresenterFindsOpenInstanceAndIgnoresClosedOnes [

	| closedGuide |
	closedGuide := OPUserGuidePresenter newApplication: OPApplication current model: catalog.
	OPUserGuidePresenter stub allInstances willReturn: {
			closedGuide.
			guide }.
	[
		self assert: OPUserGuidePresenter existingOpenPresenter equals: nil.
		window := guide open.
		self assert: OPUserGuidePresenter existingOpenPresenter identicalTo: guide.
		window close.
		window := nil.
		self assert: OPUserGuidePresenter existingOpenPresenter equals: nil ] ensure: [
			OPUserGuidePresenter recoverFromGHMutation.
			OPDiagramTheme announcer unsubscribe: closedGuide ]
]

{ #category : 'tests' }
OPUserGuidePresenterTest >> testHelpWorldMenuRegistration [

	| builder menuItem |
	builder := PragmaMenuBuilder new.
	OPUserGuidePresenter menuCommandOn: builder.
	menuItem := builder itemNamed: #'OpenPonk User Guide'.
	self assert: menuItem class identicalTo: MenuRegistration.
	self assert: menuItem parentName equals: #Help.
	self assert: menuItem order equals: 0.5.
	self assert: menuItem spec label equals: 'OpenPonk User Guide'.
	OPUserGuidePresenter stub open willReturn: nil.
	[
		menuItem spec action value.
		OPUserGuidePresenter should receive open ] ensure: [ OPUserGuidePresenter recoverFromGHMutation ]
]

{ #category : 'tests' }
OPUserGuidePresenterTest >> testHistoryBackForwardAndPreviousNextNavigation [

	self assert: guide currentTopic id equals: 'welcome'.
	self deny: guide backButton isEnabled description: 'Back must be disabled at start of history'.
	self deny: guide forwardButton isEnabled description: 'Forward must be disabled at start of history'.
	self deny: guide previousButton isEnabled description: 'Previous must be disabled on first topic'.
	self assert: guide nextButton isEnabled description: 'Next should be enabled when later topics exist'.

	guide nextButton performAction.
	self assert: guide currentTopic id equals: 'shortcuts'.
	self assert: guide backButton isEnabled description: 'Back should be enabled after navigating'.
	self deny: guide forwardButton isEnabled description: 'Forward must stay disabled at head of history'.
	self assert: guide previousButton isEnabled description: 'Previous should be enabled on second topic'.

	guide nextButton performAction.
	self assert: guide currentTopic id equals: 'primary'.
	self deny: guide nextButton isEnabled description: 'Next must be disabled on last topic'.

	guide backButton performAction.
	self assert: guide currentTopic id equals: 'shortcuts'.
	self assert: guide forwardButton isEnabled description: 'Forward should be enabled after going back'.

	guide forwardButton performAction.
	self assert: guide currentTopic id equals: 'primary'.
	self deny: guide forwardButton isEnabled description: 'Forward must be disabled again at head'.

	guide previousButton performAction.
	self assert: guide currentTopic id equals: 'shortcuts'.

	guide navigateToTopic: (catalog topicWithId: 'notations').
	self assert: guide currentTopic id equals: 'primary'
]

{ #category : 'tests' }
OPUserGuidePresenterTest >> testHistoryBoundaryNoOpsBranchTruncationFallbackAndDefaultInit [

	| defaultGuide fallbackCatalog fallbackGuide |
	guide goBack.
	guide goForward.
	guide navigateToTopic: nil.
	guide navigateToTopic: guide currentTopic.
	self assert: guide currentTopic id equals: 'welcome'.

	guide navigateToTopic: (catalog topicWithId: 'shortcuts').
	guide goBack.
	self assert: guide currentTopic id equals: 'welcome'.
	guide navigateToTopic: (catalog topicWithId: 'primary').
	self assert: guide currentTopic id equals: 'primary'.
	self deny: guide forwardButton isEnabled description: 'Navigating from mid-history must discard forward entries'.

	fallbackCatalog := OPUserGuideCatalog forDocsRoot: nil pluginRegistry: registry.
	fallbackGuide := OPUserGuidePresenter newApplication: OPApplication current model: fallbackCatalog.
	self assert: fallbackGuide currentTopic id equals: 'welcome'.
	self
		assert: (fallbackGuide contentPresenter text asString includesSubstring: 'Local documentation files were not found')
		description: 'Fallback guide should render offline fallback markdown'.

	defaultGuide := OPUserGuidePresenter new.
	self assert: defaultGuide catalog docsRoot isNotNil description: 'Default constructor should load default catalog'
]

{ #category : 'tests' }
OPUserGuidePresenterTest >> testOnlineDocsButtonOpensExternalUrl [

	(WebBrowser stub openOn: Any) willReturn: nil.
	[
		guide onlineDocsButton performAction.
		WebBrowser should receive openOn: OPUserGuideCatalog onlineDocsUrl ] ensure: [ WebBrowser recoverFromGHMutation ]
]

{ #category : 'tests' }
OPUserGuidePresenterTest >> testOpenForPluginOpenTopicIdAndReusesOpenWindow [

	| openedFirst openedSecond |
	openedFirst := nil.
	OPUserGuideCatalog stub default willReturn: catalog.
	OPUserGuidePresenter stub existingOpenPresenter will: [ openedFirst ].
	[
		openedFirst := OPUserGuidePresenter openForPlugin: OPTestPlugin new.
		self assert: openedFirst currentTopic id equals: 'primary'.
		self assert: openedFirst window isOpen description: 'openForPlugin: should open the guide window'.

		openedSecond := OPUserGuidePresenter openTopicId: 'shortcuts'.
		self assert: openedSecond identicalTo: openedFirst.
		self assert: openedSecond currentTopic id equals: 'shortcuts' ] ensure: [
			OPUserGuideCatalog recoverFromGHMutation.
			OPUserGuidePresenter recoverFromGHMutation.
			openedFirst ifNotNil: [ :active | active withWindowDo: [ :activeWindow | activeWindow close ] ] ]
]

{ #category : 'tests' }
OPUserGuidePresenterTest >> testQuickSetupSitsAtBottomCollapsesCleanlyWithoutGrowingAndButtonsFit [

	| contentMorph containerMorph onlineMorph initialHeight expectedOnlineMinWidth |
	window := guide open.
	self currentWorld doOneCycleNow.

	contentMorph := guide contentPresenter adapter widget.
	containerMorph := (guide instVarNamed: #widgetContainerLayout) adapter widget.
	onlineMorph := guide onlineDocsButton adapter widget.

	expectedOnlineMinWidth := (StandardFonts defaultFont widthOfString: guide onlineDocsButton label) + 28.
	self
		assert: onlineMorph width >= expectedOnlineMinWidth
		description: 'Open Online Docs button must be wide enough for its icon and full label'.
	self
		assert: containerMorph top >= (contentMorph bottom - 2)
		description: 'Quick Setup container must sit below the guide content area'.

	initialHeight := containerMorph height.
	self assert: initialHeight > 0 description: 'Quick Setup container should have positive height when shown'.

	guide navigateToTopic: (catalog topicWithId: 'shortcuts').
	self currentWorld doOneCycleNow.
	self assert: containerMorph height equals: 0.

	guide navigateToTopic: (catalog topicWithId: 'welcome').
	self currentWorld doOneCycleNow.
	self assert: containerMorph height equals: initialHeight.

	guide navigateToTopic: (catalog topicWithId: 'shortcuts').
	guide navigateToTopic: (catalog topicWithId: 'welcome').
	self currentWorld doOneCycleNow.
	self assert: containerMorph height equals: initialHeight
]

{ #category : 'tests' }
OPUserGuidePresenterTest >> testQuickSetupVisibilityTransitionsNeverExposeVisibleWithDisabledTableLayout [

	| containerMorph parentMorph observedStates isProbing |
	window := guide open.
	self currentWorld doOneCycleNow.

	containerMorph := (guide instVarNamed: #widgetContainerLayout) adapter widget.
	parentMorph := containerMorph owner.
	observedStates := OrderedCollection new.
	isProbing := false.

	parentMorph stub layoutChanged will: [
			isProbing ifFalse: [
					isProbing := true.
					[
						observedStates add: {
								containerMorph visible.
								containerMorph disableTableLayout }.
						parentMorph doLayoutIn: parentMorph bounds ] ensure: [ isProbing := false ] ] ].
	[
		guide navigateToTopic: (catalog topicWithId: 'shortcuts').
		self assert: containerMorph height equals: 0.
		guide navigateToTopic: (catalog topicWithId: 'welcome') ] ensure: [ parentMorph recoverFromGHMutation ].

	self denyEmpty: observedStates.
	self denyCollection: observedStates includesAny: { #( true true ) }.
	self assert: containerMorph visible description: 'Quick Setup container should be visible after returning to welcome'.
	self
		deny: containerMorph disableTableLayout
		description: 'Quick Setup container must re-enable table layout after returning to welcome'
]

{ #category : 'tests' }
OPUserGuidePresenterTest >> testRelativeLinkNavigationAndSearchFiltering [

	| linkIndex linkAction |
	window := guide open.
	linkIndex := guide contentPresenter text asString findString: 'Keyboard Shortcuts'.
	self assert: linkIndex > 0 description: 'Welcome page should include relative link text'.
	linkAction := (guide contentPresenter text attributesAt: linkIndex) detect: [ :each | each isKindOf: TextAction ].
	linkAction actOnClickBlock value.
	self assert: guide currentTopic id equals: 'shortcuts'.

	guide searchInput text: 'ctrl+s'.
	self assert: (guide tocTree roots collect: #id as: Array) equals: #( 'shortcuts' ).

	guide searchInput text: ''.
	self assert: (guide tocTree roots collect: #id as: Array) equals: #( 'welcome' 'shortcuts' 'notations' )
]

{ #category : 'tests' }
OPUserGuidePresenterTest >> testRendersTopicFromSeparatePluginDocsRootWithImage [

	| coreRoot pluginRoot imageForm pngFile multiCatalog multiGuide |
	coreRoot := FileSystem memory root / 'multi-core'.
	coreRoot ensureCreateDirectory.
	coreRoot / 'toc.json' writeStreamDo: [ :s |
		s nextPutAll: '{ "version": 1, "topics": [ { "id": "notations", "title": "Notations", "index": true, "children": [] } ] }' ].
	pluginRoot := FileSystem memory root / 'multi-plugin' / 'docs' / 'user-guide'.
	(pluginRoot / 'notations') ensureCreateDirectory.
	(pluginRoot / 'images') ensureCreateDirectory.
	pluginRoot / 'notations' / 'ext.json' writeStreamDo: [ :s |
		s nextPutAll: '{ "id": "ext", "title": "External", "file": "notations/ext.md", "pluginClass": "OPTestPlugin", "order": 10 }' ].
	pluginRoot / 'notations' / 'ext.md' writeStreamDo: [ :s |
			s nextPutAll: '# External Notation

![Sample](../images/sample.png)' ].
	imageForm := Form extent: 20 @ 10 depth: 32.
	pngFile := pluginRoot / 'images' / 'sample.png'.
	pngFile binaryWriteStreamDo: [ :stream | PNGReadWriter putForm: imageForm onStream: stream ].

	multiCatalog := OPUserGuideCatalog forDocsRoot: coreRoot pluginDocsRoots: { pluginRoot } pluginRegistry: registry.
	multiGuide := OPUserGuidePresenter newApplication: OPApplication current model: multiCatalog.
	[
		multiGuide navigateToTopic: (multiCatalog topicWithId: 'ext').
		self
			assert: (multiGuide contentPresenter text asString includesSubstring: 'External Notation')
			description: 'Presenter must render markdown from separate plugin docsRoot' ] ensure: [
		multiGuide hasWindow ifTrue: [ multiGuide window close ] ]
]

{ #category : 'tests' }
OPUserGuidePresenterTest >> testSearchInputKeepsTransparentTextAreaAcrossThemeRefresh [

	| searchMorph |
	window := guide open.
	self currentWorld doOneCycleNow.

	searchMorph := guide searchInput adapter widget.
	searchMorph textArea color: Color black.
	guide refreshTheme.

	self assert: searchMorph textArea color equals: Color transparent.
	searchMorph ghostTextRuler ifNotNil: [ :ruler | self assert: ruler ghostText color equals: Color transparent ]
]

{ #category : 'tests' }
OPUserGuidePresenterTest >> testSelectingContentlessContainerMovesSelectionBackFromOtherAndSameTopic [

	| welcomeTopic primaryTopic notationsTopic |
	window := guide open.
	self currentWorld doOneCycleNow.
	welcomeTopic := catalog topicWithId: 'welcome'.
	primaryTopic := catalog topicWithId: 'primary'.
	notationsTopic := catalog topicWithId: 'notations'.

	guide navigateToTopic: welcomeTopic.
	self currentWorld doOneCycleNow.
	guide tocTree selectItem: notationsTopic.
	self currentWorld doOneCycleNow.
	self assert: guide currentTopic equals: primaryTopic.
	self assert: guide tocTree selectedItem equals: primaryTopic.

	guide tocTree selectItem: notationsTopic.
	self currentWorld doOneCycleNow.
	self assert: guide currentTopic equals: primaryTopic.
	self assert: guide tocTree selectedItem equals: primaryTopic
]

{ #category : 'tests' }
OPUserGuidePresenterTest >> testSelectingContentlessContainerWhileFirstChildActiveMovesSelectionBackToChild [

	| primaryTopic notationsTopic |
	window := guide open.
	self currentWorld doOneCycleNow.
	primaryTopic := catalog topicWithId: 'primary'.
	notationsTopic := catalog topicWithId: 'notations'.

	guide navigateToTopic: primaryTopic.
	self currentWorld doOneCycleNow.
	self assert: guide tocTree selectedItem equals: primaryTopic.

	guide tocTree selectItem: notationsTopic.
	self currentWorld doOneCycleNow.
	self assert: guide tocTree selectedItem equals: primaryTopic.

	guide navigateToTopic: (OPUserGuideTopic new
			 id: 'empty-container';
			 title: 'Empty';
			 yourself).
	self assert: (guide instVarNamed: #currentTopic) equals: primaryTopic
]

{ #category : 'tests' }
OPUserGuidePresenterTest >> testThemeChangeRefreshesContentAndUnsubscribesOnClose [

	| openedWindow initialWidget |
	openedWindow := guide open.
	window := openedWindow.
	initialWidget := guide adapter widget.
	[
		OPDiagramTheme announceThemeChanged.
		self assert: guide adapter widget identicalTo: initialWidget.
		self
			assert: (OPDiagramTheme announcer subscriptions subscriptions anySatisfy: [ :sub | sub subscriber == guide ])
			description: 'Open guide window should subscribe to theme changes'.

		openedWindow close.
		self
			assert: (OPDiagramTheme announcer subscriptions subscriptions noneSatisfy: [ :sub | sub subscriber == guide ])
			description: 'Closing guide window must unsubscribe from OPThemeChanged' ] ensure: [
		openedWindow isOpen ifTrue: [ openedWindow close ] ]
]

{ #category : 'tests' }
OPUserGuidePresenterTest >> testThemeRefreshUpdatesRenderedWidgetImageEvenWhenCharactersMatch [

	| imageDir lightForm darkForm widgetText anchorColor |
	imageDir := catalog docsRoot / 'images'.
	imageDir ensureCreateDirectory.
	lightForm := Form extent: 10 @ 10 depth: 32.
	lightForm fillColor: Color white.
	darkForm := Form extent: 10 @ 10 depth: 32.
	darkForm fillColor: Color black.
	imageDir / 'shot.png' binaryWriteStreamDo: [ :stream | PNGReadWriter putForm: lightForm onStream: stream ].
	imageDir / 'shot-dark.png' binaryWriteStreamDo: [ :stream | PNGReadWriter putForm: darkForm onStream: stream ].
	catalog docsRoot / 'welcome.md' writeStreamDo: [ :stream |
		stream nextPutAll: (String lf join: #( '# Welcome' '' '![Shot](images/shot.png)' )) ].

	[
		(OPDiagramTheme stub isDarkUITheme: Any) willReturn: false.
		OPDiagramTheme stub current willReturn: OPDiagramTheme light.
		guide := OPUserGuidePresenter newApplication: OPApplication current model: catalog.
		window := guide open.
		self currentWorld doOneCycleNow.

		widgetText := guide contentPresenter adapter widget text.
		anchorColor := (widgetText runs values flattened detect: [ :each | each isKindOf: TextAnchor ]) anchoredMorph colorAt: 5 @ 5.
		self assert: anchorColor equals: Color white.

		(OPDiagramTheme stub isDarkUITheme: Any) willReturn: true.
		OPDiagramTheme stub current willReturn: OPDiagramTheme dark.
		guide refreshTheme.
		self currentWorld doOneCycleNow.

		widgetText := guide contentPresenter adapter widget text.
		anchorColor := (widgetText runs values flattened detect: [ :each | each isKindOf: TextAnchor ]) anchoredMorph colorAt: 5 @ 5.
		self assert: anchorColor equals: Color black ] ensure: [ OPDiagramTheme recoverFromGHMutation ]
]
