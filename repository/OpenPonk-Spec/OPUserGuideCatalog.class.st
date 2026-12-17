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
		'fallbackMarkdown'
	],
	#category : 'OpenPonk-Spec-Guide',
	#package : 'OpenPonk-Spec',
	#tag : 'Guide'
}

{ #category : 'instance creation' }
OPUserGuideCatalog class >> default [

	^ self forDocsRoot: self defaultDocsRoot pluginRegistry: OPPluginRegistry default
]

{ #category : 'accessing' }
OPUserGuideCatalog class >> defaultDocsRoot [

	^ self resolveDocsRootFromImageDirectory: FileLocator imageDirectory repositories: IceRepository registry
]

{ #category : 'instance creation' }
OPUserGuideCatalog class >> forDocsRoot: aFileReference pluginRegistry: aPluginRegistry [

	^ self new
		  docsRoot: aFileReference;
		  pluginRegistry: aPluginRegistry;
		  load;
		  yourself
]

{ #category : 'accessing' }
OPUserGuideCatalog class >> onlineDocsUrl [

	^ 'https://openponk.org/docs/user/'
]

{ #category : 'accessing' }
OPUserGuideCatalog class >> resolveDocsRootFromImageDirectory: anImageDirectory repositories: aRepositoryCollection [

	| imageDocs |
	imageDocs := anImageDirectory / 'docs' / 'user-guide'.
	(imageDocs / 'toc.json') exists ifTrue: [ ^ imageDocs ].
	^ aRepositoryCollection
		  detect: [ :eachRepository | eachRepository name = 'openponk' and: [ eachRepository location isNotNil ] ]
		  ifFound: [ :repository |
				  | candidate |
				  candidate := repository location / 'docs' / 'user-guide'.
				  (candidate / 'toc.json') exists ifTrue: [ candidate ] ]
		  ifNone: [ nil ]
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

{ #category : 'initialization' }
OPUserGuideCatalog >> initialize [

	super initialize.
	pluginRegistry := OPPluginRegistry default.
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

{ #category : 'querying' }
OPUserGuideCatalog >> markdownForTopic: aTopic [

	aTopic ifNil: [ ^ '' ].
	(aTopic filePath isNotNil and: [ docsRoot isNotNil ]) ifTrue: [
			| contents |
			contents := aTopic markdownContentsIn: docsRoot.
			contents isNotEmpty ifTrue: [ ^ contents ] ].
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
OPUserGuideCatalog >> pluginRegistry [

	^ pluginRegistry
]

{ #category : 'accessing' }
OPUserGuideCatalog >> pluginRegistry: aPluginRegistry [

	pluginRegistry := aPluginRegistry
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
