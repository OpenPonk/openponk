"
Table-of-contents node describing a single documentation page or section in the OpenPonk user guide. Stores identifier, title, relative Markdown path, optional interactive widget key, optional plugin filter class name, and nested child topics.
"
Class {
	#name : 'OPUserGuideTopic',
	#superclass : 'Object',
	#instVars : [
		'id',
		'title',
		'filePath',
		'widget',
		'pluginClassName',
		'children'
	],
	#category : 'OpenPonk-Spec-Guide',
	#package : 'OpenPonk-Spec',
	#tag : 'Guide'
}

{ #category : 'instance creation' }
OPUserGuideTopic class >> fromDictionary: aDictionary [

	| topic childDictionaries |
	topic := self new
		         id: (aDictionary at: 'id');
		         title: (aDictionary at: 'title');
		         filePath: (aDictionary at: 'file' ifAbsent: [ nil ]);
		         widget: (aDictionary at: 'widget' ifAbsent: [ nil ]);
		         pluginClassName: (aDictionary at: 'pluginClass' ifAbsent: [ nil ]);
		         yourself.
	childDictionaries := aDictionary at: 'children' ifAbsent: [ #(  ) ].
	topic children: (childDictionaries collect: [ :each | self fromDictionary: each ] as: OrderedCollection).
	^ topic
]

{ #category : 'comparing' }
OPUserGuideTopic >> = anObject [

	self == anObject ifTrue: [ ^ true ].
	self class = anObject class ifFalse: [ ^ false ].
	^ id = anObject id
]

{ #category : 'enumerating' }
OPUserGuideTopic >> allTopics [

	| result |
	result := OrderedCollection with: self.
	children do: [ :eachChild | result addAll: eachChild allTopics ].
	^ result
]

{ #category : 'accessing' }
OPUserGuideTopic >> children [

	^ children
]

{ #category : 'accessing' }
OPUserGuideTopic >> children: aCollection [

	children := aCollection
]

{ #category : 'accessing' }
OPUserGuideTopic >> filePath [

	^ filePath
]

{ #category : 'accessing' }
OPUserGuideTopic >> filePath: aStringOrNil [

	filePath := aStringOrNil
]

{ #category : 'filtering' }
OPUserGuideTopic >> filteredForPluginNames: aPluginNameSet [

	| filteredChildren |
	(pluginClassName isNotNil and: [ (aPluginNameSet includes: pluginClassName) not ]) ifTrue: [ ^ nil ].
	filteredChildren := OrderedCollection new.
	children do: [ :eachChild |
		(eachChild filteredForPluginNames: aPluginNameSet) ifNotNil: [ :keptChild | filteredChildren add: keptChild ] ].
	(self hasContent not and: [ filteredChildren isEmpty ]) ifTrue: [ ^ nil ].
	^ self class new
		  id: id;
		  title: title;
		  filePath: filePath;
		  widget: widget;
		  pluginClassName: pluginClassName;
		  children: filteredChildren;
		  yourself
]

{ #category : 'testing' }
OPUserGuideTopic >> hasContent [

	^ filePath isNotNil or: [ widget isNotNil ]
]

{ #category : 'comparing' }
OPUserGuideTopic >> hash [

	^ id hash
]

{ #category : 'accessing' }
OPUserGuideTopic >> id [

	^ id
]

{ #category : 'accessing' }
OPUserGuideTopic >> id: aString [

	id := aString
]

{ #category : 'initialization' }
OPUserGuideTopic >> initialize [

	super initialize.
	children := OrderedCollection new
]

{ #category : 'reading' }
OPUserGuideTopic >> markdownContentsIn: aDocsRoot [

	| resolvedRoot targetFile |
	(aDocsRoot isNil or: [ filePath isNil ]) ifTrue: [ ^ '' ].
	resolvedRoot := aDocsRoot canonicalize.
	targetFile := (resolvedRoot resolve: filePath) canonicalize.
	((resolvedRoot contains: targetFile) and: [ targetFile exists and: [ targetFile isFile ] ]) ifFalse: [ ^ '' ].
	^ targetFile contents
]

{ #category : 'testing' }
OPUserGuideTopic >> matchesQuery: aLowercaseQuery inRoot: aDocsRoot [

	(title asLowercase includesSubstring: aLowercaseQuery) ifTrue: [ ^ true ].
	^ (self markdownContentsIn: aDocsRoot) asLowercase includesSubstring: aLowercaseQuery
]

{ #category : 'accessing' }
OPUserGuideTopic >> pluginClassName [

	^ pluginClassName
]

{ #category : 'accessing' }
OPUserGuideTopic >> pluginClassName: aStringOrNil [

	pluginClassName := aStringOrNil
]

{ #category : 'accessing' }
OPUserGuideTopic >> title [

	^ title
]

{ #category : 'accessing' }
OPUserGuideTopic >> title: aString [

	title := aString
]

{ #category : 'accessing' }
OPUserGuideTopic >> widget [

	^ widget
]

{ #category : 'accessing' }
OPUserGuideTopic >> widget: aStringOrNil [

	widget := aStringOrNil
]
