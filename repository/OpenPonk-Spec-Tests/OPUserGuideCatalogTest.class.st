"
Unit tests for user guide catalog loading, plugin filtering, relative Markdown link resolution, full-text search, and documentation root fallback behavior.
"
Class {
	#name : 'OPUserGuideCatalogTest',
	#superclass : 'TestCase',
	#instVars : [
		'memoryRoot',
		'registry'
	],
	#category : 'OpenPonk-Spec-Tests-Guide',
	#package : 'OpenPonk-Spec-Tests',
	#tag : 'Guide'
}

{ #category : 'running' }
OPUserGuideCatalogTest >> setUp [

	super setUp.
	memoryRoot := FileSystem memory root / 'user-guide'.
	memoryRoot ensureCreateDirectory.
	(memoryRoot / 'notations') ensureCreateDirectory.
	registry := OPPluginRegistry new.
	registry add: OPTestPlugin new
]

{ #category : 'tests' }
OPUserGuideCatalogTest >> testDefaultCatalogResolvesLocalDocsRoot [

	| catalog |
	catalog := OPUserGuideCatalog default.
	self assert: catalog docsRoot isNotNil description: 'Default catalog should resolve local openponk docs/user-guide'.
	self assert: (catalog docsRoot / 'toc.json') exists description: 'Resolved docs root must contain toc.json'.
	self assert: catalog defaultTopic id equals: 'welcome'
]

{ #category : 'tests' }
OPUserGuideCatalogTest >> testEdgeCasesEmptyCatalogRelativeLinksAndMissingContent [

	| emptyCatalog filteredOutCatalog noFileCatalog widgetOnlyTopic |
	emptyCatalog := OPUserGuideCatalog new.
	self assert: emptyCatalog defaultTopic equals: nil.
	self assert: (emptyCatalog topicWithId: 'missing') equals: nil.
	self assert: (emptyCatalog markdownForTopic: nil) equals: ''.

	self writeFile: 'toc.json' contents: '[]'.
	self assert: (OPUserGuideCatalog forDocsRoot: memoryRoot pluginRegistry: registry) defaultTopic id equals: 'welcome'.

	self writeFile: 'toc.json' contents: '{}'.
	self assert: (OPUserGuideCatalog forDocsRoot: memoryRoot pluginRegistry: registry) defaultTopic id equals: 'welcome'.

	self writeFile: 'toc.json' contents: '{"version": 1, "topics": []}'.
	self assert: (OPUserGuideCatalog forDocsRoot: memoryRoot pluginRegistry: registry) defaultTopic id equals: 'welcome'.

	self
		writeFile: 'toc.json'
		contents: '{"version": 1, "topics": [{"id": "only", "title": "Only", "file": "only.md", "pluginClass": "OPMissingPlugin"}]}'.
	filteredOutCatalog := OPUserGuideCatalog forDocsRoot: memoryRoot pluginRegistry: registry.
	self assert: filteredOutCatalog defaultTopic id equals: 'welcome'.

	self writeFile: 'toc.json' contents: '{"version": 1, "topics": [{"id": "setup", "title": "Setup", "widget": "quick-setup"}]}'.
	noFileCatalog := OPUserGuideCatalog forDocsRoot: memoryRoot pluginRegistry: registry.
	widgetOnlyTopic := noFileCatalog topicWithId: 'setup'.
	self assert: (noFileCatalog markdownForTopic: widgetOnlyTopic) equals: ''.
	self assert: (widgetOnlyTopic markdownContentsIn: memoryRoot) equals: ''.
	self assert: (noFileCatalog topicForRelativePath: '.' fromTopic: nil) equals: nil.
	self assert: (noFileCatalog topicForRelativePath: 'missing.md' fromTopic: nil) equals: nil
]

{ #category : 'tests' }
OPUserGuideCatalogTest >> testFallbackCatalogUsedWhenDocsMissingOrJsonMalformed [

	| missingCatalog malformedCatalog fallbackMarkdown |
	missingCatalog := OPUserGuideCatalog forDocsRoot: nil pluginRegistry: registry.
	self assert: missingCatalog rootTopics size equals: 1.
	self assert: missingCatalog defaultTopic id equals: 'welcome'.
	self assert: missingCatalog defaultTopic widget equals: 'quick-setup'.
	fallbackMarkdown := missingCatalog markdownForTopic: missingCatalog defaultTopic.
	self
		assert: (fallbackMarkdown includesSubstring: OPUserGuideCatalog onlineDocsUrl)
		description: 'Fallback page must link to online documentation'.

	self writeFile: 'toc.json' contents: '{ invalid json'.
	malformedCatalog := OPUserGuideCatalog forDocsRoot: memoryRoot pluginRegistry: registry.
	self assert: malformedCatalog rootTopics size equals: 1.
	self assert: malformedCatalog defaultTopic id equals: 'welcome'
]

{ #category : 'tests' }
OPUserGuideCatalogTest >> testLoadsTopicsAndFiltersByActivePlugins [

	| catalog rootIds notationSection notationIds |
	self writeFile: 'toc.json' contents: '{
  "version": 1,
  "topics": [
    { "id": "welcome", "title": "Welcome", "file": "welcome.md", "widget": "quick-setup" },
    {
      "id": "notations",
      "title": "Notations",
      "children": [
        { "id": "test-primary", "title": "Primary Notation", "file": "notations/primary.md", "pluginClass": "OPTestPlugin" },
        { "id": "test-secondary", "title": "Secondary Notation", "file": "notations/secondary.md", "pluginClass": "OPTestSecondaryPlugin" }
      ]
    },
    {
      "id": "empty-section",
      "title": "Hidden Section",
      "children": [
        { "id": "missing-only", "title": "Missing Only", "file": "notations/missing.md", "pluginClass": "OPNonExistentPlugin" }
      ]
    }
  ]
}'.
	self writeFile: 'welcome.md' contents: '# Welcome'.
	self writeFile: 'notations/primary.md' contents: '# Primary'.
	self writeFile: 'notations/secondary.md' contents: '# Secondary'.

	catalog := OPUserGuideCatalog forDocsRoot: memoryRoot pluginRegistry: registry.
	rootIds := catalog rootTopics collect: #id as: Array.
	self assert: rootIds equals: #( 'welcome' 'notations' ).

	notationSection := catalog rootTopics second.
	notationIds := notationSection children collect: #id as: Array.
	self assert: notationIds equals: #( 'test-primary' ).
	self assert: catalog rootTopics first widget equals: 'quick-setup'.
	self assert: (catalog flatTopics collect: #id as: Array) equals: #( 'welcome' 'test-primary' )
]

{ #category : 'tests' }
OPUserGuideCatalogTest >> testResolveDocsRootPrefersImageDirectoryThenIcebergThenNil [

	| fakeImageDir fakeRepoDir mockRepo resolvedFromImage resolvedFromRepo resolvedMissing |
	fakeImageDir := FileSystem memory root / 'fake-image'.
	fakeRepoDir := FileSystem memory root / 'fake-repo'.
	(fakeRepoDir / 'docs' / 'user-guide') ensureCreateDirectory.
	fakeRepoDir / 'docs' / 'user-guide' / 'toc.json' writeStreamDo: [ :stream | stream nextPutAll: '{}' ].
	mockRepo := Mock new.
	mockRepo stub name willReturn: 'openponk'.
	mockRepo stub location willReturn: fakeRepoDir.

	resolvedFromRepo := OPUserGuideCatalog resolveDocsRootFromImageDirectory: fakeImageDir repositories: { mockRepo }.
	self assert: resolvedFromRepo equals: fakeRepoDir / 'docs' / 'user-guide'.

	(fakeImageDir / 'docs' / 'user-guide') ensureCreateDirectory.
	fakeImageDir / 'docs' / 'user-guide' / 'toc.json' writeStreamDo: [ :stream | stream nextPutAll: '{}' ].
	resolvedFromImage := OPUserGuideCatalog resolveDocsRootFromImageDirectory: fakeImageDir repositories: { mockRepo }.
	self assert: resolvedFromImage equals: fakeImageDir / 'docs' / 'user-guide'.

	(fakeImageDir / 'docs' / 'user-guide' / 'toc.json') ensureDelete.
	(fakeRepoDir / 'docs' / 'user-guide' / 'toc.json') ensureDelete.
	resolvedMissing := OPUserGuideCatalog resolveDocsRootFromImageDirectory: fakeImageDir repositories: { mockRepo }.
	self assert: resolvedMissing equals: nil.
	self assert: (OPUserGuideCatalog resolveDocsRootFromImageDirectory: fakeImageDir repositories: #(  )) equals: nil
]

{ #category : 'tests' }
OPUserGuideCatalogTest >> testResolvesRelativeLinksWithFragmentsAndRejectsTraversal [

	| catalog welcomeTopic primaryTopic |
	self writeFile: 'toc.json' contents: '{
  "version": 1,
  "topics": [
    { "id": "welcome", "title": "Welcome", "file": "welcome.md" },
    { "id": "primary", "title": "Primary", "file": "notations/primary.md" }
  ]
}'.
	self writeFile: 'welcome.md' contents: '# Welcome'.
	self writeFile: 'notations/primary.md' contents: '# Primary'.

	catalog := OPUserGuideCatalog forDocsRoot: memoryRoot pluginRegistry: registry.
	welcomeTopic := catalog topicWithId: 'welcome'.
	primaryTopic := catalog topicWithId: 'primary'.

	self assert: (catalog topicForRelativePath: 'notations/primary.md#overview' fromTopic: welcomeTopic) id equals: 'primary'.
	self assert: (catalog topicForRelativePath: '../welcome.md' fromTopic: primaryTopic) id equals: 'welcome'.
	self assert: (catalog topicForRelativePath: '../../outside.md' fromTopic: primaryTopic) equals: nil.
	self assert: (catalog topicForRelativePath: '#only-fragment' fromTopic: welcomeTopic) equals: nil
]

{ #category : 'tests' }
OPUserGuideCatalogTest >> testSearchMatchesTopicTitleAndMarkdownBody [

	| catalog titleHits bodyHits emptyHits |
	self writeFile: 'toc.json' contents: '{
  "version": 1,
  "topics": [
    { "id": "welcome", "title": "Welcome Guide", "file": "welcome.md" },
    { "id": "shortcuts", "title": "Keyboard Reference", "file": "shortcuts.md" }
  ]
}'.
	self writeFile: 'welcome.md' contents: 'Start modeling quickly with OpenPonk.'.
	self writeFile: 'shortcuts.md' contents: 'Press Ctrl+S to save your diagram archive.'.

	catalog := OPUserGuideCatalog forDocsRoot: memoryRoot pluginRegistry: registry.
	titleHits := catalog searchTopicsMatching: 'keyboard'.
	self assert: (titleHits collect: #id as: Array) equals: #( 'shortcuts' ).

	bodyHits := catalog searchTopicsMatching: 'ARCHIVE'.
	self assert: (bodyHits collect: #id as: Array) equals: #( 'shortcuts' ).

	emptyHits := catalog searchTopicsMatching: '   '.
	self assert: (emptyHits collect: #id as: Array) equals: #( 'welcome' 'shortcuts' )
]

{ #category : 'tests' }
OPUserGuideCatalogTest >> testTopicEqualityHashAndTraversalBlockedOnRead [

	| topicA topicB outsideFile |
	outsideFile := memoryRoot parent / 'secret.md'.
	outsideFile writeStreamDo: [ :stream | stream nextPutAll: 'Secret' ].
	topicA := OPUserGuideTopic fromDictionary: (Dictionary new
			           at: 'id' put: 'escape';
			           at: 'title' put: 'Escape';
			           at: 'file' put: '../secret.md';
			           yourself).
	topicB := OPUserGuideTopic fromDictionary: (Dictionary new
			           at: 'id' put: 'escape';
			           at: 'title' put: 'Other';
			           yourself).

	self assert: topicA equals: topicB.
	self assert: topicA hash equals: topicB hash.
	self deny: #other equals: topicA.
	self assert: (topicA markdownContentsIn: memoryRoot) equals: ''
]

{ #category : 'tests' }
OPUserGuideCatalogTest >> testTopicForPluginReturnsMatchingChapterOrDefault [

	| catalog matchedTopic fallbackTopic |
	self writeFile: 'toc.json' contents: '{
  "version": 1,
  "topics": [
    { "id": "welcome", "title": "Welcome", "file": "welcome.md" },
    { "id": "primary", "title": "Primary", "file": "notations/primary.md", "pluginClass": "OPTestPlugin" }
  ]
}'.
	self writeFile: 'welcome.md' contents: '# Welcome'.
	self writeFile: 'notations/primary.md' contents: '# Primary'.

	catalog := OPUserGuideCatalog forDocsRoot: memoryRoot pluginRegistry: registry.
	matchedTopic := catalog topicForPlugin: OPTestPlugin new.
	self assert: matchedTopic id equals: 'primary'.

	fallbackTopic := catalog topicForPlugin: OPTestSecondaryPlugin new.
	self assert: fallbackTopic id equals: 'welcome'.
	self assert: (catalog topicForPlugin: nil) id equals: 'welcome'
]

{ #category : 'running' }
OPUserGuideCatalogTest >> writeFile: aRelativePath contents: aString [

	| file |
	file := memoryRoot resolve: aRelativePath.
	file parent ensureCreateDirectory.
	file writeStreamDo: [ :stream | stream nextPutAll: aString ]
]
