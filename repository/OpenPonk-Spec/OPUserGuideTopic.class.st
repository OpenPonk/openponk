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
		'children',
		'isIndex',
		'description',
		'emptyMessage',
		'docsRoot',
		'order'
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
		         isIndex: (aDictionary at: 'index' ifAbsent: [ false ]);
		         description: (aDictionary at: 'description' ifAbsent: [ nil ]);
		         emptyMessage: (aDictionary at: 'emptyMessage' ifAbsent: [ nil ]);
		         order: (aDictionary at: 'order' ifAbsent: [ 100 ]);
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
OPUserGuideTopic >> description [

	^ description
]

{ #category : 'accessing' }
OPUserGuideTopic >> description: aStringOrNil [

	description := aStringOrNil
]

{ #category : 'accessing' }
OPUserGuideTopic >> docsRoot [

	^ docsRoot
]

{ #category : 'accessing' }
OPUserGuideTopic >> docsRoot: aFileReferenceOrNil [

	docsRoot := aFileReferenceOrNil
]

{ #category : 'accessing' }
OPUserGuideTopic >> effectiveDocsRootIn: aDefaultDocsRoot [

	^ docsRoot ifNil: [ aDefaultDocsRoot ]
]

{ #category : 'accessing' }
OPUserGuideTopic >> emptyMessage [

	^ emptyMessage
]

{ #category : 'accessing' }
OPUserGuideTopic >> emptyMessage: aStringOrNil [

	emptyMessage := aStringOrNil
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

	^ self filteredForPluginNames: aPluginNameSet inheritedDocsRoot: nil
]

{ #category : 'filtering' }
OPUserGuideTopic >> filteredForPluginNames: aPluginNameSet inheritedDocsRoot: aDocsRoot [

	| effectiveDocsRoot filteredChildren |
	(pluginClassName isNotNil and: [ (aPluginNameSet includes: pluginClassName) not ]) ifTrue: [ ^ nil ].
	effectiveDocsRoot := docsRoot ifNil: [ aDocsRoot ].
	filteredChildren := OrderedCollection new.
	children do: [ :eachChild |
			(eachChild filteredForPluginNames: aPluginNameSet inheritedDocsRoot: effectiveDocsRoot) ifNotNil: [ :keptChild |
				filteredChildren add: keptChild ] ].
	(self hasContent not and: [ filteredChildren isEmpty ]) ifTrue: [ ^ nil ].
	^ self class new
		  id: id;
		  title: title;
		  filePath: filePath;
		  widget: widget;
		  pluginClassName: pluginClassName;
		  isIndex: isIndex;
		  description: description;
		  emptyMessage: emptyMessage;
		  docsRoot: effectiveDocsRoot;
		  order: order;
		  children: filteredChildren;
		  yourself
]

{ #category : 'testing' }
OPUserGuideTopic >> hasContent [

	^ filePath isNotNil or: [ widget isNotNil or: [ isIndex ] ]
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
	isIndex := false.
	order := 100.
	children := OrderedCollection new
]

{ #category : 'accessing' }
OPUserGuideTopic >> isIndex [

	^ isIndex
]

{ #category : 'accessing' }
OPUserGuideTopic >> isIndex: aBoolean [

	isIndex := aBoolean
]

{ #category : 'reading' }
OPUserGuideTopic >> markdownContentsIn: aDefaultDocsRoot [

	| effectiveRoot resolvedRoot targetFile |
	effectiveRoot := self effectiveDocsRootIn: aDefaultDocsRoot.
	(effectiveRoot isNil or: [ filePath isNil ]) ifTrue: [ ^ '' ].
	resolvedRoot := effectiveRoot canonicalize.
	targetFile := (resolvedRoot resolve: filePath) canonicalize.
	((resolvedRoot contains: targetFile) and: [ targetFile exists and: [ targetFile isFile ] ]) ifFalse: [ ^ '' ].
	^ targetFile contents
]

{ #category : 'testing' }
OPUserGuideTopic >> matchesQuery: aLowercaseQuery inRoot: aDocsRoot [

	(title asLowercase includesSubstring: aLowercaseQuery) ifTrue: [ ^ true ].
	(description isNotNil and: [ description asLowercase includesSubstring: aLowercaseQuery ]) ifTrue: [ ^ true ].
	^ (self markdownContentsIn: aDocsRoot) asLowercase includesSubstring: aLowercaseQuery
]

{ #category : 'accessing' }
OPUserGuideTopic >> order [

	^ order
]

{ #category : 'accessing' }
OPUserGuideTopic >> order: aNumber [

	order := aNumber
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
