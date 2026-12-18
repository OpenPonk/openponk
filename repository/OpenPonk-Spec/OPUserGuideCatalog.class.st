"
Loads and filters the OpenPonk user guide table of contents from toc.json, resolving documentation directories across packaged release images, local Iceberg checkouts, and an offline fallback page. Supports plugin-aware chapter filtering, context-sensitive plugin lookup, relative Markdown link resolution, and full-text topic search.
"
Class {
	#name : 'OPUserGuideCatalog',
	#superclass : 'Object',
	#instVars : [
		'docsRoot',
		'pluginRegistry',
		'rootTopics',
		'fallbackMarkdown',
		'pluginDocsRoots'
	],
	#category : 'OpenPonk-Spec-Guide',
	#package : 'OpenPonk-Spec',
	#tag : 'Guide'
}

{ #category : 'private' }
OPUserGuideCatalog class >> addPluginDocsRoot: aCandidate to: aRootCollection seenPaths: aSeenPathSet [

	| key |
	(aCandidate isNil or: [ aCandidate isDirectory not ]) ifTrue: [ ^ self ].
	key := aCandidate canonicalize fullName.
	(aSeenPathSet includes: key) ifTrue: [ ^ self ].
	aSeenPathSet add: key.
	aRootCollection add: aCandidate
]

{ #category : 'instance creation' }
OPUserGuideCatalog class >> default [

	| registry |
	registry := OPPluginRegistry default.
	^ self
		  forDocsRoot: self defaultDocsRoot
		  pluginDocsRoots: (self
				   defaultPluginDocsRootsFor: registry
				   repositories: IceRepository registry
				   projectRegistrations: MetacelloProjectRegistration registry registrations)
		  pluginRegistry: registry
]

{ #category : 'accessing' }
OPUserGuideCatalog class >> defaultDocsRoot [

	^ self
		  resolveDocsRootFromImageDirectory: FileLocator imageDirectory
		  repositories: IceRepository registry
		  projectRegistrations: MetacelloProjectRegistration registry registrations
]

{ #category : 'accessing' }
OPUserGuideCatalog class >> defaultPluginDocsRootsFor: aPluginRegistry repositories: aRepositoryCollection [

	^ self
		  defaultPluginDocsRootsFor: aPluginRegistry
		  repositories: aRepositoryCollection
		  projectRegistrations: #(  )
]

{ #category : 'accessing' }
OPUserGuideCatalog class >> defaultPluginDocsRootsFor: aPluginRegistry repositories: aRepositoryCollection projectRegistrations: aRegistrationCollection [

	| roots seenPaths |
	aPluginRegistry plugins ifEmpty: [ ^ #(  ) ].
	roots := OrderedCollection new.
	seenPaths := Set new.
	aRegistrationCollection do: [ :eachRegistration |
			eachRegistration projectSpec ifNotNil: [ :projectSpec |
					projectSpec repositoryDescriptions do: [ :eachDescription |
							self
								addPluginDocsRoot: (self pluginDocsRootFromLocalRepositoryDescription: eachDescription)
								to: roots
								seenPaths: seenPaths ] ] ].
	aPluginRegistry plugins do: [ :eachPlugin |
			| packageName |
			packageName := eachPlugin class package name.
			aRepositoryCollection
				detect: [ :eachRepo | eachRepo location isNotNil and: [ eachRepo includesPackageNamed: packageName ] ]
				ifFound: [ :repo |
						self
							addPluginDocsRoot: (repo location / 'docs' / 'user-guide')
							to: roots
							seenPaths: seenPaths ] ].
	^ roots asArray
]

{ #category : 'private' }
OPUserGuideCatalog class >> docsRootFromLocalRepositoryDescription: aDescription [

	^ (self localDocsRootCandidatesFromRepositoryDescription: aDescription)
		  detect: [ :candidate | (candidate / 'toc.json') exists ]
		  ifNone: [ nil ]
]

{ #category : 'instance creation' }
OPUserGuideCatalog class >> forDocsRoot: aFileReference pluginDocsRoots: aRootCollection pluginRegistry: aPluginRegistry [

	^ self new
		  docsRoot: aFileReference;
		  pluginDocsRoots: aRootCollection;
		  pluginRegistry: aPluginRegistry;
		  load;
		  yourself
]

{ #category : 'instance creation' }
OPUserGuideCatalog class >> forDocsRoot: aFileReference pluginRegistry: aPluginRegistry [

	^ self forDocsRoot: aFileReference pluginDocsRoots: #(  ) pluginRegistry: aPluginRegistry
]

{ #category : 'private' }
OPUserGuideCatalog class >> localDocsRootCandidatesFromRepositoryDescription: aDescription [

	| localPath directory |
	localPath := #( 'tonel://' 'filetree://' 'gitlocal://' )
		             detect: [ :prefix | aDescription beginsWith: prefix ]
		             ifFound: [ :prefix | aDescription allButFirst: prefix size ]
		             ifNone: [ ^ #(  ) ].
	directory := localPath asFileReference.
	^ {
		  (directory parent / 'docs' / 'user-guide').
		  (directory / 'docs' / 'user-guide') }
]

{ #category : 'accessing' }
OPUserGuideCatalog class >> onlineDocsUrl [

	^ 'https://openponk.org/docs/user/'
]

{ #category : 'private' }
OPUserGuideCatalog class >> pluginDocsRootFromLocalRepositoryDescription: aDescription [

	^ (self localDocsRootCandidatesFromRepositoryDescription: aDescription)
		  detect: [ :candidate | (candidate / 'notations') isDirectory ]
		  ifNone: [ nil ]
]

{ #category : 'accessing' }
OPUserGuideCatalog class >> resolveDocsRootFromImageDirectory: anImageDirectory repositories: aRepositoryCollection [

	^ self resolveDocsRootFromImageDirectory: anImageDirectory repositories: aRepositoryCollection projectRegistrations: #(  )
]

{ #category : 'accessing' }
OPUserGuideCatalog class >> resolveDocsRootFromImageDirectory: anImageDirectory repositories: aRepositoryCollection projectRegistrations: aRegistrationCollection [

	| imageDocs |
	imageDocs := anImageDirectory / 'docs' / 'user-guide'.
	(imageDocs / 'toc.json') exists ifTrue: [ ^ imageDocs ].
	aRepositoryCollection
		detect: [ :eachRepository | eachRepository name = 'openponk' and: [ eachRepository location isNotNil ] ]
		ifFound: [ :repository |
				| candidate |
				candidate := repository location / 'docs' / 'user-guide'.
				(candidate / 'toc.json') exists ifTrue: [ ^ candidate ] ].
	^ self resolveDocsRootFromProjectRegistrations: aRegistrationCollection
]

{ #category : 'private' }
OPUserGuideCatalog class >> resolveDocsRootFromProjectRegistrations: aRegistrationCollection [

	aRegistrationCollection do: [ :eachRegistration |
			(eachRegistration projectName = 'OpenPonk' and: [ eachRegistration projectSpec isNotNil ]) ifTrue: [
					eachRegistration projectSpec repositoryDescriptions do: [ :eachDescription |
						(self docsRootFromLocalRepositoryDescription: eachDescription) ifNotNil: [ :resolved | ^ resolved ] ] ] ].
	^ nil
]

{ #category : 'querying' }
OPUserGuideCatalog >> allTopics [

	^ rootTopics flatCollect: #allTopics
]

{ #category : 'querying' }
OPUserGuideCatalog >> defaultTopic [

	^ self flatTopics ifNotEmpty: [ :topics | topics first ] ifEmpty: [ nil ]
]

{ #category : 'accessing' }
OPUserGuideCatalog >> docsRoot [

	^ docsRoot
]

{ #category : 'accessing' }
OPUserGuideCatalog >> docsRoot: aFileReferenceOrNil [

	docsRoot := aFileReferenceOrNil
]

{ #category : 'querying' }
OPUserGuideCatalog >> flatTopics [

	^ self allTopics select: #hasContent
]

{ #category : 'private' }
OPUserGuideCatalog >> indexMarkdownForTopic: aTopic [

	^ String streamContents: [ :stream |
			  stream nextPutAll: '# '.
			  stream nextPutAll: aTopic title.
			  stream lf.
			  stream lf.
			  aTopic children
				  ifEmpty: [ stream nextPutAll: (aTopic emptyMessage ifNil: [ 'No topics are currently available in this section.' ]) ]
				  ifNotEmpty: [
						  aTopic description ifNotNil: [ :intro |
								  stream nextPutAll: intro.
								  stream lf.
								  stream lf ].
						  aTopic children do: [ :eachChild |
								  eachChild filePath ifNotNil: [ :childPath |
										  stream nextPutAll: '- ['.
										  stream nextPutAll: eachChild title.
										  stream nextPutAll: ']('.
										  stream nextPutAll: childPath.
										  stream nextPut: $).
										  eachChild description ifNotNil: [ :childDescription |
												  stream nextPutAll: ' — '.
												  stream nextPutAll: childDescription ].
										  stream lf ] ] ] ]
]

{ #category : 'initialization' }
OPUserGuideCatalog >> initialize [

	super initialize.
	pluginRegistry := OPPluginRegistry default.
	pluginDocsRoots := #(  ).
	rootTopics := OrderedCollection new
]

{ #category : 'loading' }
OPUserGuideCatalog >> load [

	| rawTopics activePluginNames |
	rawTopics := self readRawTopics.
	rawTopics ifEmpty: [ ^ self loadFallback ].
	activePluginNames := pluginRegistry plugins collect: [ :eachPlugin | eachPlugin class name asString ] as: Set.
	fallbackMarkdown := nil.
	rootTopics := OrderedCollection new.
	rawTopics do: [ :eachDictionary |
			((OPUserGuideTopic fromDictionary: eachDictionary) filteredForPluginNames: activePluginNames) ifNotNil: [ :keptTopic |
				rootTopics add: keptTopic ] ].
	self loadPluginTopicsForPluginNames: activePluginNames.
	rootTopics ifEmpty: [ self loadFallback ]
]

{ #category : 'loading' }
OPUserGuideCatalog >> loadFallback [

	| fallbackTopic |
	fallbackTopic := OPUserGuideTopic new
		                 id: 'welcome';
		                 title: 'OpenPonk User Guide';
		                 widget: 'quick-setup';
		                 yourself.
	rootTopics := OrderedCollection with: fallbackTopic.
	fallbackMarkdown := String streamContents: [ :stream |
			                    stream nextPutAll: '# OpenPonk User Guide'.
			                    stream lf.
			                    stream lf.
			                    stream nextPutAll: 'Local documentation files were not found in this image.'.
			                    stream lf.
			                    stream lf.
			                    stream nextPutAll: '- [Open Online Documentation]('.
			                    stream nextPutAll: self onlineDocsUrl.
			                    stream nextPutAll: ')'.
			                    stream lf.
			                    stream nextPutAll: '- [Open Project Browser](openponk://action/new-project)' ]
]

{ #category : 'private' }
OPUserGuideCatalog >> loadPluginTopicsForPluginNames: aPluginNameSet [

	| seenIds touchedParents |
	seenIds := self allTopics collect: #id as: Set.
	touchedParents := IdentitySet new.
	self pluginTopicSearchRoots do: [ :eachRoot |
			self pluginTopicFilesIn: eachRoot do: [ :eachFile |
					(self readPluginTopicEntryFrom: eachFile inRoot: eachRoot activePluginNames: aPluginNameSet) ifNotNil: [ :entry |
							(seenIds includes: entry value id) ifFalse: [
									(self topicWithId: entry key) ifNotNil: [ :parentTopic |
											parentTopic children add: entry value.
											seenIds add: entry value id.
											touchedParents add: parentTopic ] ] ] ] ].
	touchedParents do: [ :eachParent |
			eachParent children sort: [ :a :b |
					a order = b order
						ifTrue: [ a title <= b title ]
						ifFalse: [ a order < b order ] ] ]
]

{ #category : 'querying' }
OPUserGuideCatalog >> markdownForTopic: aTopic [

	aTopic ifNil: [ ^ '' ].
	(aTopic filePath isNotNil and: [ (aTopic effectiveDocsRootIn: docsRoot) isNotNil ]) ifTrue: [
			| contents |
			contents := aTopic markdownContentsIn: docsRoot.
			contents isNotEmpty ifTrue: [ ^ contents ] ].
	aTopic isIndex ifTrue: [ ^ self indexMarkdownForTopic: aTopic ].
	^ fallbackMarkdown ifNil: [ '' ]
]

{ #category : 'private' }
OPUserGuideCatalog >> normalizeSegments: aSegmentCollection [

	| stack |
	stack := OrderedCollection new.
	aSegmentCollection do: [ :eachSegment |
			(eachSegment isEmpty or: [ eachSegment = '.' ]) ifFalse: [
					eachSegment = '..'
						ifTrue: [
								stack ifEmpty: [ ^ nil ].
								stack removeLast ]
						ifFalse: [ stack add: eachSegment ] ] ].
	stack ifEmpty: [ ^ nil ].
	^ '/' join: stack
]

{ #category : 'private' }
OPUserGuideCatalog >> normalizedRelativePath: aRelativePath fromTopic: aCurrentTopic [

	| pathOnly baseSegments |
	pathOnly := (aRelativePath copyUpTo: $#) trimBoth.
	pathOnly ifEmpty: [ ^ nil ].
	baseSegments := (aCurrentTopic isNotNil and: [ aCurrentTopic filePath isNotNil ])
		                ifTrue: [ (aCurrentTopic filePath splitOn: $/) allButLast ]
		                ifFalse: [ #(  ) ].
	^ self normalizeSegments: baseSegments , (pathOnly splitOn: $/)
]

{ #category : 'accessing' }
OPUserGuideCatalog >> onlineDocsUrl [

	^ self class onlineDocsUrl
]

{ #category : 'accessing' }
OPUserGuideCatalog >> pluginDocsRoots [

	^ pluginDocsRoots
]

{ #category : 'accessing' }
OPUserGuideCatalog >> pluginDocsRoots: aRootCollection [

	pluginDocsRoots := aRootCollection
]

{ #category : 'accessing' }
OPUserGuideCatalog >> pluginRegistry [

	^ pluginRegistry
]

{ #category : 'accessing' }
OPUserGuideCatalog >> pluginRegistry: aPluginRegistry [

	pluginRegistry := aPluginRegistry
]

{ #category : 'private' }
OPUserGuideCatalog >> pluginTopicFilesIn: aRoot do: aBlock [

	| notationsDir |
	notationsDir := aRoot / 'notations'.
	notationsDir isDirectory ifFalse: [ ^ self ].
	((notationsDir children select: [ :each | each extension = 'json' ]) sorted: [ :a :b | a basename <= b basename ]) do: aBlock
]

{ #category : 'private' }
OPUserGuideCatalog >> pluginTopicSearchRoots [

	| searchRoots |
	searchRoots := OrderedCollection new.
	docsRoot ifNotNil: [ searchRoots add: docsRoot ].
	searchRoots addAll: pluginDocsRoots.
	^ searchRoots
]

{ #category : 'private' }
OPUserGuideCatalog >> readPluginTopicEntryFrom: aJsonFile inRoot: aRoot activePluginNames: aPluginNameSet [

	| parsed topic keptTopic |
	parsed := self readTopicDictionaryFrom: aJsonFile.
	(parsed isNil or: [ (parsed includesKey: 'id') not ]) ifTrue: [ ^ nil ].
	topic := (OPUserGuideTopic fromDictionary: parsed)
		         docsRoot: aRoot;
		         yourself.
	keptTopic := topic filteredForPluginNames: aPluginNameSet.
	keptTopic ifNil: [ ^ nil ].
	^ (parsed at: 'parent' ifAbsent: [ 'notations' ]) -> keptTopic
]

{ #category : 'private' }
OPUserGuideCatalog >> readRawTopics [

	| tocFile parsed |
	docsRoot ifNil: [ ^ #(  ) ].
	tocFile := docsRoot / 'toc.json'.
	tocFile exists ifFalse: [ ^ #(  ) ].
	parsed := [ NeoJSONReader fromString: tocFile contents ]
		          on: Error
		          do: [ ^ #(  ) ].
	parsed isDictionary ifFalse: [ ^ #(  ) ].
	^ parsed at: 'topics' ifAbsent: [ #(  ) ]
]

{ #category : 'private' }
OPUserGuideCatalog >> readTopicDictionaryFrom: aJsonFile [

	| parsed |
	parsed := [ NeoJSONReader fromString: aJsonFile contents ]
		          on: Error
		          do: [ ^ nil ].
	parsed isDictionary ifFalse: [ ^ nil ].
	^ parsed
]

{ #category : 'accessing' }
OPUserGuideCatalog >> rootTopics [

	^ rootTopics
]

{ #category : 'querying' }
OPUserGuideCatalog >> searchTopicsMatching: aQueryString [

	| normalizedQuery |
	normalizedQuery := aQueryString trimBoth asLowercase.
	normalizedQuery ifEmpty: [ ^ self flatTopics ].
	^ self flatTopics select: [ :each | each matchesQuery: normalizedQuery inRoot: docsRoot ]
]

{ #category : 'querying' }
OPUserGuideCatalog >> topicForPlugin: aPlugin [

	| targetClassName |
	aPlugin ifNil: [ ^ self defaultTopic ].
	targetClassName := aPlugin class name asString.
	^ self flatTopics detect: [ :each | each pluginClassName = targetClassName ] ifNone: [ self defaultTopic ]
]

{ #category : 'querying' }
OPUserGuideCatalog >> topicForRelativePath: aRelativePath fromTopic: aCurrentTopic [

	| normalizedTarget |
	normalizedTarget := self normalizedRelativePath: aRelativePath fromTopic: aCurrentTopic.
	normalizedTarget ifNil: [ ^ nil ].
	^ self flatTopics
		  detect: [ :each | each filePath isNotNil and: [ (self normalizeSegments: (each filePath splitOn: $/)) = normalizedTarget ] ]
		  ifNone: [ nil ]
]

{ #category : 'querying' }
OPUserGuideCatalog >> topicWithId: aTopicId [

	^ self allTopics detect: [ :each | each id = aTopicId ] ifNone: [ nil ]
]
