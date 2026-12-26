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

{ #category : 'private' }
OPUserGuideCatalogTest >> assertDecodableImageFile: anImageFile forTopic: aTopic [

	| decodedForm |
	decodedForm := anImageFile binaryReadStreamDo: [ :stream | ImageReadWriter formFromStream: stream ].
	self
		assert: (decodedForm isForm and: [ decodedForm width > 0 and: [ decodedForm height > 0 ] ])
		description: (self message: 'Guide image failed to decode ' detail: anImageFile basename topic: aTopic)
]

{ #category : 'private' }
OPUserGuideCatalogTest >> assertValidFiguresInDocument: aDocument forTopic: aTopic catalog: aCatalog [

	| figures baseDir resolvedRoot |
	figures := OrderedCollection new.
	self collectFiguresFrom: aDocument into: figures.
	resolvedRoot := (aTopic effectiveDocsRootIn: aCatalog docsRoot) canonicalize.
	baseDir := (aTopic filePath ifNotNil: [ :path | (resolvedRoot resolve: path) parent ] ifNil: [ resolvedRoot ]) canonicalize.
	figures do: [ :eachReference |
			| imageFile |
			self
				assert: eachReference isRelative
				description: (self message: 'Guide figure must use relative path ' detail: eachReference printString topic: aTopic).
			imageFile := (baseDir resolve: eachReference relativePath) canonicalize.
			self
				assert: ((resolvedRoot contains: imageFile) and: [ imageFile exists and: [ imageFile isFile ] ])
				description: (self message: 'Missing relative guide image ' detail: eachReference relativePath topic: aTopic).
			self assertValidImageAndVariants: imageFile forTopic: aTopic ]
]

{ #category : 'private' }
OPUserGuideCatalogTest >> assertValidImageAndVariants: aBaseImageFile forTopic: aTopic [

	| stem extension directory |
	self assertDecodableImageFile: aBaseImageFile forTopic: aTopic.
	stem := aBaseImageFile basenameWithoutExtension.
	extension := aBaseImageFile extension.
	directory := aBaseImageFile parent.
	#( '-dark' '-dark-canvas' '-dark-lightcanvas' ) do: [ :eachSuffix |
			| variantFile |
			variantFile := directory / (String streamContents: [ :stream |
					                stream nextPutAll: stem.
					                stream nextPutAll: eachSuffix.
					                extension ifNotEmpty: [
							                stream nextPut: $..
							                stream nextPutAll: extension ] ]).
			(variantFile exists and: [ variantFile isFile ]) ifTrue: [ self assertDecodableImageFile: variantFile forTopic: aTopic ] ]
]

{ #category : 'private' }
OPUserGuideCatalogTest >> assertValidLinkReference: aReference forTopic: aTopic catalog: aCatalog [

	| uriString |
	aReference isRelative ifTrue: [
			self
				assert: (aCatalog topicForRelativePath: aReference relativePath fromTopic: aTopic) isNotNil
				description: (self message: 'Broken relative guide link ' detail: aReference relativePath topic: aTopic).
			^ self ].
	uriString := aReference uri asString.
	(uriString beginsWith: 'openponk://') ifTrue: [
			self
				assert: (self isValidOpenPonkUri: uriString)
				description: (self message: 'Unsupported openponk:// URI ' detail: uriString topic: aTopic).
			^ self ].
	self
		assert: ((uriString beginsWith: 'https://') or: [ uriString beginsWith: 'http://' ])
		description: (self message: 'Unexpected external link ' detail: uriString topic: aTopic)
]

{ #category : 'private' }
OPUserGuideCatalogTest >> assertValidLinksInDocument: aDocument forTopic: aTopic catalog: aCatalog [

	| links |
	links := OrderedCollection new.
	self collectLinksFrom: aDocument into: links.
	links do: [ :eachReference | self assertValidLinkReference: eachReference forTopic: aTopic catalog: aCatalog ]
]

{ #category : 'private' }
OPUserGuideCatalogTest >> assertValidLocalTopic: aTopic inCatalog: aCatalog [

	| markdown document composer composed effectiveRoot currentDirectory |
	markdown := aCatalog markdownForTopic: aTopic.
	self denyEmpty: markdown.
	self
		deny: (markdown includesSubstring: '<!--')
		description: (self message: 'Raw HTML comments break Pharo 14 Microdown parsing' detail: '' topic: aTopic).
	document := Microdown parse: markdown.
	self
		assert: (document children noneSatisfy: [ :eachBlock | eachBlock isKindOf: MicRawParagraphBlock ])
		description: (self message: 'Unexpected raw paragraph block' detail: '' topic: aTopic).
	effectiveRoot := aTopic effectiveDocsRootIn: aCatalog docsRoot.
	currentDirectory := aTopic filePath ifNotNil: [ :path | (effectiveRoot resolve: path) parent ] ifNil: [ effectiveRoot ].
	composer := OPGuideRichTextComposer new
		            docsRoot: effectiveRoot;
		            currentDirectory: currentDirectory;
		            yourself.
	composed := composer asRichText: document.
	self denyEmpty: composed asString.
	self assertValidLinksInDocument: document forTopic: aTopic catalog: aCatalog.
	self assertValidFiguresInDocument: document forTopic: aTopic catalog: aCatalog
]

{ #category : 'private' }
OPUserGuideCatalogTest >> collectFiguresFrom: aMicrodownNode into: aFigureCollection [

	(aMicrodownNode isKindOf: MicFigureBlock) ifTrue: [ aFigureCollection add: aMicrodownNode reference ].
	(aMicrodownNode isKindOf: MicTableBlock) ifTrue: [
			aMicrodownNode rows do: [ :eachRow |
				eachRow do: [ :eachCell | eachCell do: [ :eachPart | self collectFiguresFrom: eachPart into: aFigureCollection ] ] ] ].
	((aMicrodownNode isKindOf: MicAbstractBlock) or: [ aMicrodownNode isKindOf: MicInlineElement ]) ifTrue: [
		aMicrodownNode children do: [ :eachChild | self collectFiguresFrom: eachChild into: aFigureCollection ] ]
]

{ #category : 'private' }
OPUserGuideCatalogTest >> collectLinksFrom: aMicrodownNode into: aLinkCollection [

	(aMicrodownNode isKindOf: MicLinkBlock) ifTrue: [ aLinkCollection add: aMicrodownNode reference ].
	(aMicrodownNode isKindOf: MicTableBlock) ifTrue: [
			aMicrodownNode rows do: [ :eachRow |
				eachRow do: [ :eachCell | eachCell do: [ :eachPart | self collectLinksFrom: eachPart into: aLinkCollection ] ] ] ].
	((aMicrodownNode isKindOf: MicAbstractBlock) or: [ aMicrodownNode isKindOf: MicInlineElement ]) ifTrue: [
		aMicrodownNode children do: [ :eachChild | self collectLinksFrom: eachChild into: aLinkCollection ] ]
]

{ #category : 'private' }
OPUserGuideCatalogTest >> isValidActionSegments: aSegmentCollection [

	| actionName argument |
	aSegmentCollection size = 1 ifTrue: [
		^ #( 'zoomer' 'settings' 'ontouml-styles' 'new-project' ) includes: aSegmentCollection first ].
	aSegmentCollection size = 2 ifFalse: [ ^ false ].
	actionName := aSegmentCollection first.
	argument := aSegmentCollection second.
	actionName = 'theme' ifTrue: [ ^ #( 'light' 'dark' ) includes: argument ].
	actionName = 'settings' ifTrue: [ ^ argument isNotEmpty ].
	actionName = 'notation-styles' ifTrue: [ ^ argument isNotEmpty ].
	^ false
]

{ #category : 'private' }
OPUserGuideCatalogTest >> isValidOpenPonkUri: aUriString [

	| trimmed segments |
	(aUriString beginsWith: 'openponk://') ifFalse: [ ^ false ].
	trimmed := aUriString allButFirst: 'openponk://' size.
	[ trimmed endsWith: '/' ] whileTrue: [ trimmed := trimmed allButLast ].
	trimmed ifEmpty: [ ^ false ].
	segments := trimmed splitOn: $/.
	segments first = 'action' ifTrue: [ ^ self isValidActionSegments: segments allButFirst ].
	segments first = 'template' ifTrue: [ ^ self isValidTemplateSegments: segments allButFirst ].
	^ false
]

{ #category : 'private' }
OPUserGuideCatalogTest >> isValidTemplateSegments: aSegmentCollection [

	| pluginName templateName |
	aSegmentCollection size = 2 ifFalse: [ ^ false ].
	pluginName := aSegmentCollection first urlDecoded.
	templateName := aSegmentCollection second urlDecoded.
	(pluginName isEmpty or: [ templateName isEmpty ]) ifTrue: [ ^ false ].
	^ OPPluginRegistry default plugins
		  detect: [ :eachPlugin | eachPlugin class name asString = pluginName ]
		  ifFound: [ :plugin | plugin projectTemplates anySatisfy: [ :eachTemplate | eachTemplate name = templateName ] ]
		  ifNone: [ true ]
]

{ #category : 'private' }
OPUserGuideCatalogTest >> message: aPrefix detail: aDetail topic: aTopic [

	^ String streamContents: [ :stream |
			  stream nextPutAll: aPrefix.
			  stream nextPutAll: aDetail.
			  stream nextPutAll: ' in topic '.
			  stream nextPutAll: aTopic id ]
]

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
	self assert: catalog defaultTopic id equals: 'getting-started'.
	self assert: catalog defaultTopic widget equals: 'quick-setup'.
	self
		assertCollection: (catalog flatTopics collect: #id)
		includesAll:
		#( 'getting-started' 'projects-models-diagrams' 'saving-and-exporting' 'working-with-diagrams' 'shortcuts' 'settings' 'troubleshooting' )
]

{ #category : 'tests' }
OPUserGuideCatalogTest >> testDefaultPluginDocsRootsResolvesExistingRepoDirectories [

	| pluginRepoA missingRepo existingDir resolved |
	existingDir := FileSystem memory root / 'repo-a' / 'docs' / 'user-guide'.
	existingDir ensureCreateDirectory.
	pluginRepoA := Mock new.
	(pluginRepoA stub includesPackageNamed: Any) will: [ :pkgName | pkgName = OPTestPlugin package name ].
	pluginRepoA stub location willReturn: existingDir parent parent.
	missingRepo := Mock new.
	(missingRepo stub includesPackageNamed: Any) willReturn: false.

	resolved := OPUserGuideCatalog defaultPluginDocsRootsFor: registry repositories: {
			            missingRepo.
			            pluginRepoA }.
	self assert: resolved asArray equals: { existingDir }
]

{ #category : 'tests' }
OPUserGuideCatalogTest >> testDefaultPluginDocsRootsResolvesLocalMetacelloRegistrationsBeforeIceberg [

	| tempRoot localRepoDir localSubdir localDocsDir icebergRepoDir icebergDocsDir emptyRepoDir emptySubdir remoteSpec remoteReg emptySpec emptyReg tonelSpec tonelReg filetreeSpec filetreeReg gitlocalSpec gitlocalReg icebergRepo resolved |
	tempRoot := FileLocator temp asFileReference / ('openponk-guide-plugin-docs-test-{1}' format: { UUID new asString }).
	localRepoDir := tempRoot / 'local-plugin'.
	localSubdir := localRepoDir / 'repository'.
	localDocsDir := localRepoDir / 'docs' / 'user-guide'.
	icebergRepoDir := tempRoot / 'iceberg-plugin'.
	icebergDocsDir := icebergRepoDir / 'docs' / 'user-guide'.
	emptyRepoDir := tempRoot / 'no-notations'.
	emptySubdir := emptyRepoDir / 'repository'.
	[
		localSubdir ensureCreateDirectory.
		(localDocsDir / 'notations') ensureCreateDirectory.
		(icebergDocsDir / 'notations') ensureCreateDirectory.
		emptySubdir ensureCreateDirectory.
		(emptyRepoDir / 'docs' / 'user-guide') ensureCreateDirectory.

		remoteSpec := Mock new.
		remoteSpec stub repositoryDescriptions willReturn: #( 'github://OpenPonk/class-editor' ).
		remoteReg := Mock new.
		remoteReg stub projectSpec willReturn: remoteSpec.

		emptySpec := Mock new.
		emptySpec stub repositoryDescriptions willReturn: { ('tonel://' , emptySubdir fullName) }.
		emptyReg := Mock new.
		emptyReg stub projectSpec willReturn: emptySpec.

		tonelSpec := Mock new.
		tonelSpec stub repositoryDescriptions willReturn: { ('tonel://' , localSubdir fullName) }.
		tonelReg := Mock new.
		tonelReg stub projectSpec willReturn: tonelSpec.

		filetreeSpec := Mock new.
		filetreeSpec stub repositoryDescriptions willReturn: { ('filetree://' , localSubdir fullName) }.
		filetreeReg := Mock new.
		filetreeReg stub projectSpec willReturn: filetreeSpec.

		gitlocalSpec := Mock new.
		gitlocalSpec stub repositoryDescriptions willReturn: { ('gitlocal://' , localRepoDir fullName) }.
		gitlocalReg := Mock new.
		gitlocalReg stub projectSpec willReturn: gitlocalSpec.

		icebergRepo := Mock new.
		(icebergRepo stub includesPackageNamed: Any) will: [ :pkgName | pkgName = OPTestPlugin package name ].
		icebergRepo stub location willReturn: icebergRepoDir.

		resolved := OPUserGuideCatalog
			            defaultPluginDocsRootsFor: registry
			            repositories: { icebergRepo }
			            projectRegistrations: {
					            remoteReg.
					            emptyReg.
					            tonelReg.
					            filetreeReg.
					            gitlocalReg }.
		self assert: (resolved collect: #canonicalize) equals: {
				localDocsDir canonicalize.
				icebergDocsDir canonicalize }.

		resolved := OPUserGuideCatalog
			            defaultPluginDocsRootsFor: registry
			            repositories: #(  )
			            projectRegistrations: { filetreeReg }.
		self assert: (resolved collect: #canonicalize) equals: { localDocsDir canonicalize }.

		resolved := OPUserGuideCatalog
			            defaultPluginDocsRootsFor: registry
			            repositories: #(  )
			            projectRegistrations: { gitlocalReg }.
		self assert: (resolved collect: #canonicalize) equals: { localDocsDir canonicalize }.

		resolved := OPUserGuideCatalog
			            defaultPluginDocsRootsFor: OPPluginRegistry new
			            repositories: { icebergRepo }
			            projectRegistrations: { tonelReg }.
		self assert: resolved equals: #(  ) ] ensure: [ tempRoot ensureDeleteAll ]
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
OPUserGuideCatalogTest >> testFilteredTopicPropagatesDocsRootToNestedPluginChildren [

	| pluginRoot topic filteredTopic keptChild keptGrandchild |
	pluginRoot := FileSystem memory root / 'plugin-docs'.
	topic := OPUserGuideTopic fromDictionary: (Dictionary newFrom: {
				          ('id' -> 'plugin-root').
				          ('title' -> 'Plugin Root').
				          ('file' -> 'root.md').
				          ('children' -> { (Dictionary newFrom: {
						            ('id' -> 'plugin-child').
						            ('title' -> 'Plugin Child').
						            ('file' -> 'child.md').
						            ('children' -> { (Dictionary newFrom: {
								              ('id' -> 'plugin-grandchild').
								              ('title' -> 'Plugin Grandchild').
								              ('file' -> 'grandchild.md') }) }) }) }) }).
	topic docsRoot: pluginRoot.
	filteredTopic := topic filteredForPluginNames: (Set with: 'OPTestPlugin').

	self assert: filteredTopic docsRoot equals: pluginRoot.
	keptChild := filteredTopic children first.
	self assert: keptChild docsRoot equals: pluginRoot.
	keptGrandchild := keptChild children first.
	self assert: keptGrandchild docsRoot equals: pluginRoot
]

{ #category : 'tests' }
OPUserGuideCatalogTest >> testIndexTopicGeneratesOverviewForLoadedChildrenAndPlaceholderWhenEmpty [

	| fullCatalog emptyCatalog fullIndex emptyIndex fullMarkdown emptyMarkdown defaultEmptyTopic |
	self writeFile: 'toc.json' contents: '{
  "version": 1,
  "topics": [
    {
      "id": "notations",
      "title": "Modeling Notations",
      "index": true,
      "description": "Select a notation below.",
      "emptyMessage": "No notations loaded. Install via Metacello or [openponk.org](https://openponk.org).",
      "children": [
        { "id": "primary", "title": "Primary Notation", "file": "notations/primary.md", "pluginClass": "OPTestPlugin", "description": "Primary summary." },
        { "id": "secondary", "title": "Secondary Notation", "file": "notations/secondary.md", "pluginClass": "OPMissingPlugin", "description": "Secondary summary." }
      ]
    }
  ]
}'.
	self writeFile: 'notations/primary.md' contents: '# Primary'.
	self writeFile: 'notations/secondary.md' contents: '# Secondary'.

	fullCatalog := OPUserGuideCatalog forDocsRoot: memoryRoot pluginRegistry: registry.
	self assert: (fullCatalog flatTopics collect: #id as: Array) equals: #( 'notations' 'primary' ).
	fullIndex := fullCatalog topicWithId: 'notations'.
	fullMarkdown := fullCatalog markdownForTopic: fullIndex.
	self assert: (fullMarkdown includesSubstring: '# Modeling Notations') description: 'Index markdown must include heading'.
	self assert: (fullMarkdown includesSubstring: 'Select a notation below.') description: 'Index markdown must include description'.
	self
		assert: (fullMarkdown includesSubstring: '- [Primary Notation](notations/primary.md) — Primary summary.')
		description: 'Index markdown must list loaded child notation with link and summary'.
	self deny: (fullMarkdown includesSubstring: 'Secondary Notation') description: 'Index markdown must exclude unloaded notations'.
	self assert: ((fullCatalog searchTopicsMatching: 'select a notation') collect: #id as: Array) equals: #( 'notations' ).

	emptyCatalog := OPUserGuideCatalog forDocsRoot: memoryRoot pluginRegistry: OPPluginRegistry new.
	self assert: (emptyCatalog flatTopics collect: #id as: Array) equals: #( 'notations' ).
	emptyIndex := emptyCatalog topicWithId: 'notations'.
	emptyMarkdown := emptyCatalog markdownForTopic: emptyIndex.
	self assert: (emptyMarkdown includesSubstring: '# Modeling Notations') description: 'Empty index markdown must include heading'.
	self
		assert: (emptyMarkdown includesSubstring: 'No notations loaded. Install via Metacello or [openponk.org](https://openponk.org).')
		description: 'Empty index markdown must display configured placeholder message'.

	defaultEmptyTopic := OPUserGuideTopic new
		                     id: 'empty';
		                     title: 'Empty Section';
		                     isIndex: true;
		                     yourself.
	self
		assert:
		((emptyCatalog markdownForTopic: defaultEmptyTopic) includesSubstring: 'No topics are currently available in this section.')
		description: 'Index topic without emptyMessage must fall back to default placeholder text'
]

{ #category : 'tests' }
OPUserGuideCatalogTest >> testLoadsPluginTopicFragmentsFromExternalRootsSortedAndDeduplicated [

	| pluginRootA pluginRootB catalog notationChildren |
	self writeFile: 'toc.json' contents: '{
  "version": 1,
  "topics": [
    { "id": "notations", "title": "Modeling Notations", "index": true, "children": [] }
  ]
}'.
	pluginRootA := FileSystem memory root / 'plugin-a' / 'docs' / 'user-guide'.
	(pluginRootA / 'notations') ensureCreateDirectory.
	pluginRootA / 'notations' / 'alpha.json' writeStreamDo: [ :s |
			s nextPutAll:
				'{ "id": "alpha", "title": "Alpha", "file": "notations/alpha.md", "pluginClass": "OPTestPlugin", "order": 30, "description": "From plugin A." }' ].
	pluginRootA / 'notations' / 'alpha.md' writeStreamDo: [ :s | s nextPutAll: '# Alpha from plugin A' ].
	pluginRootA / 'notations' / 'hidden.json' writeStreamDo: [ :s |
			s nextPutAll:
				'{ "id": "hidden", "title": "Hidden", "file": "notations/hidden.md", "pluginClass": "OPMissingPlugin", "order": 10 }' ].
	pluginRootA / 'notations' / 'hidden.md' writeStreamDo: [ :s | s nextPutAll: '# Hidden' ].
	pluginRootA / 'notations' / 'malformed.json' writeStreamDo: [ :s | s nextPutAll: '{not json' ].
	pluginRootA / 'notations' / 'array.json' writeStreamDo: [ :s | s nextPutAll: '[]' ].
	pluginRootA / 'notations' / 'noid.json' writeStreamDo: [ :s | s nextPutAll: '{ "title": "No ID" }' ].
	pluginRootA / 'notations' / 'orphan.json' writeStreamDo: [ :s |
		s nextPutAll: '{ "id": "orphan", "title": "Orphan", "parent": "missing", "pluginClass": "OPTestPlugin" }' ].

	pluginRootB := FileSystem memory root / 'plugin-b' / 'docs' / 'user-guide'.
	(pluginRootB / 'notations') ensureCreateDirectory.
	pluginRootB / 'notations' / 'beta.json' writeStreamDo: [ :s |
		s nextPutAll: '{ "id": "beta", "title": "Beta", "file": "notations/beta.md", "pluginClass": "OPTestPlugin", "order": 10 }' ].
	pluginRootB / 'notations' / 'beta.md' writeStreamDo: [ :s | s nextPutAll: '# Beta from plugin B' ].
	pluginRootB / 'notations' / 'aardvark.json' writeStreamDo: [ :s |
			s nextPutAll:
				'{ "id": "aardvark", "title": "Aardvark", "file": "notations/aardvark.md", "pluginClass": "OPTestPlugin", "order": 10 }' ].
	pluginRootB / 'notations' / 'aardvark.md' writeStreamDo: [ :s | s nextPutAll: '# Aardvark' ].

	"Packaged override in core docsRoot wins over duplicate id in pluginRootA"
	self
		writeFile: 'notations/alpha.json'
		contents:
		'{ "id": "alpha", "title": "Alpha Packaged", "file": "notations/alpha.md", "pluginClass": "OPTestPlugin", "order": 20 }'.
	self writeFile: 'notations/alpha.md' contents: '# Alpha packaged'.

	catalog := OPUserGuideCatalog
		           forDocsRoot: memoryRoot
		           pluginDocsRoots: {
				           pluginRootA.
				           pluginRootB }
		           pluginRegistry: registry.
	self assert: catalog pluginDocsRoots equals: {
			pluginRootA.
			pluginRootB }.
	notationChildren := (catalog topicWithId: 'notations') children.
	self assert: (notationChildren collect: #id as: Array) equals: #( 'aardvark' 'beta' 'alpha' ).
	self assert: (catalog markdownForTopic: notationChildren second) equals: '# Beta from plugin B'.
	self assert: (notationChildren second effectiveDocsRootIn: memoryRoot) equals: pluginRootB.
	self assert: notationChildren second docsRoot equals: pluginRootB.
	self assert: (catalog markdownForTopic: notationChildren third) equals: '# Alpha packaged'.
	self assert: (notationChildren third effectiveDocsRootIn: memoryRoot) equals: memoryRoot.
	self assert: (catalog topicWithId: 'hidden') equals: nil.
	self assert: (catalog topicWithId: 'orphan') equals: nil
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
OPUserGuideCatalogTest >> testLocalUserGuideDocumentsParseRenderAndHaveValidLinks [

	| catalog |
	catalog := OPUserGuideCatalog default.
	self assert: catalog docsRoot isNotNil description: 'Default catalog must resolve local docs root before validating local topics'.
	self denyEmpty: catalog flatTopics.
	catalog flatTopics do: [ :eachTopic | self assertValidLocalTopic: eachTopic inCatalog: catalog ]
]

{ #category : 'tests' }
OPUserGuideCatalogTest >> testResolveDocsRootFallsBackToLocalMetacelloRegistration [

	| tempRoot fakeImageDir fakeRepoDir repoSubdir docsDir otherSpec otherReg remoteSpec remoteReg tonelSpec tonelReg filetreeSpec filetreeReg gitlocalSpec gitlocalReg resolved |
	tempRoot := FileLocator temp asFileReference / ('openponk-guide-docs-test-{1}' format: { UUID new asString }).
	fakeImageDir := tempRoot / 'image'.
	fakeRepoDir := tempRoot / 'openponk-checkout'.
	repoSubdir := fakeRepoDir / 'repository'.
	docsDir := fakeRepoDir / 'docs' / 'user-guide'.
	[
		fakeImageDir ensureCreateDirectory.
		repoSubdir ensureCreateDirectory.
		docsDir ensureCreateDirectory.
		docsDir / 'toc.json' writeStreamDo: [ :stream | stream nextPutAll: '{}' ].

		otherSpec := Mock new.
		otherSpec stub repositoryDescriptions willReturn: { ('tonel://' , repoSubdir fullName) }.
		otherReg := Mock new.
		otherReg stub projectName willReturn: 'OtherProject'.
		otherReg stub projectSpec willReturn: otherSpec.

		remoteSpec := Mock new.
		remoteSpec stub repositoryDescriptions willReturn: #( 'github://OpenPonk/openponk' ).
		remoteReg := Mock new.
		remoteReg stub projectName willReturn: 'OpenPonk'.
		remoteReg stub projectSpec willReturn: remoteSpec.

		tonelSpec := Mock new.
		tonelSpec stub repositoryDescriptions willReturn: { ('tonel://' , repoSubdir fullName) }.
		tonelReg := Mock new.
		tonelReg stub projectName willReturn: 'OpenPonk'.
		tonelReg stub projectSpec willReturn: tonelSpec.

		filetreeSpec := Mock new.
		filetreeSpec stub repositoryDescriptions willReturn: { ('filetree://' , repoSubdir fullName) }.
		filetreeReg := Mock new.
		filetreeReg stub projectName willReturn: 'OpenPonk'.
		filetreeReg stub projectSpec willReturn: filetreeSpec.

		gitlocalSpec := Mock new.
		gitlocalSpec stub repositoryDescriptions willReturn: { ('gitlocal://' , fakeRepoDir fullName) }.
		gitlocalReg := Mock new.
		gitlocalReg stub projectName willReturn: 'OpenPonk'.
		gitlocalReg stub projectSpec willReturn: gitlocalSpec.

		resolved := OPUserGuideCatalog resolveDocsRootFromImageDirectory: fakeImageDir repositories: #(  ) projectRegistrations: {
				            otherReg.
				            remoteReg.
				            tonelReg }.
		self assert: resolved canonicalize equals: docsDir canonicalize.

		resolved := OPUserGuideCatalog
			            resolveDocsRootFromImageDirectory: fakeImageDir
			            repositories: #(  )
			            projectRegistrations: { filetreeReg }.
		self assert: resolved canonicalize equals: docsDir canonicalize.

		resolved := OPUserGuideCatalog
			            resolveDocsRootFromImageDirectory: fakeImageDir
			            repositories: #(  )
			            projectRegistrations: { gitlocalReg }.
		self assert: resolved canonicalize equals: docsDir canonicalize.

		(docsDir / 'toc.json') ensureDelete.
		resolved := OPUserGuideCatalog
			            resolveDocsRootFromImageDirectory: fakeImageDir
			            repositories: #(  )
			            projectRegistrations: { tonelReg }.
		self assert: resolved equals: nil ] ensure: [ tempRoot ensureDeleteAll ]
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
