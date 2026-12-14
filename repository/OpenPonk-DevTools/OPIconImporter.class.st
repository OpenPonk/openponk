"
Compiles 1x and 2x Base64 PNG icon methods into OPIcons subclasses from build-icons.mjs export manifests or standalone PNG file pairs. Supports standard class-side *Contents/*2xContents conventions, optional explicit dark variants, *FormSet companion getters, and instance-side singular *Content/*2xContent icon registries.
"
Class {
	#name : 'OPIconImporter',
	#superclass : 'Object',
	#instVars : [
		'targetClass',
		'isInstanceSide',
		'contentsSuffix',
		'getterProtocol',
		'contentsProtocol'
	],
	#category : 'OpenPonk-DevTools-Icons',
	#package : 'OpenPonk-DevTools',
	#tag : 'Icons'
}

{ #category : 'importing' }
OPIconImporter class >> importDarkColoredIcon: aSelector from1xFile: aFile1x file2x: aFile2x into: anIconsClass [

	^ self new
		  targetClass: anIconsClass;
		  importIcon: aSelector
		  from1xFile: aFile1x
		  file2x: aFile2x
		  mode: 'darkColored'
]

{ #category : 'importing' }
OPIconImporter class >> importIcon: aSelector from1xFile: aFile1x file2x: aFile2x dark1xFile: aDarkFile1x dark2xFile: aDarkFile2x into: anIconsClass [

	^ self new
		  targetClass: anIconsClass;
		  importIcon: aSelector
		  from1xFile: aFile1x
		  file2x: aFile2x
		  dark1xFile: aDarkFile1x
		  dark2xFile: aDarkFile2x
]

{ #category : 'importing' }
OPIconImporter class >> importIcon: aSelector from1xFile: aFile1x file2x: aFile2x into: anIconsClass [

	^ self new
		  targetClass: anIconsClass;
		  importIcon: aSelector
		  from1xFile: aFile1x
		  file2x: aFile2x
		  mode: 'standard'
]

{ #category : 'importing' }
OPIconImporter class >> importManifest: aFileReference into: anIconsClass [

	^ self new
		  targetClass: anIconsClass;
		  importManifest: aFileReference
]

{ #category : 'importing' }
OPIconImporter class >> importManifest: aFileReference into: anIconsClass selectors: aCollection [

	^ self new
		  targetClass: anIconsClass;
		  importManifest: aFileReference selectors: aCollection
]

{ #category : 'private' }
OPIconImporter >> base64ContentsOfFile: aFileReference [

	^ (aFileReference binaryReadStreamDo: [ :stream | stream contents ]) base64Encoded
]

{ #category : 'private' }
OPIconImporter >> compileContentsMethod: aSelector base64: aBase64String [

	| wrapped source |
	wrapped := self wrapBase64String: aBase64String lineWidth: 72.
	source := String streamContents: [ :stream |
			          stream nextPutAll: aSelector asString.
			          stream cr.
			          stream cr.
			          stream tab.
			          stream nextPutAll: '^ '''.
			          stream nextPutAll: wrapped.
			          stream nextPut: $' ].
	self targetBehavior compile: source classified: contentsProtocol
]

{ #category : 'private' }
OPIconImporter >> compileFormSetCompanion: aFormSetSelector forIcon: aSelector entry: aDictionary [

	| mode invocation source protocol |
	mode := aDictionary at: 'mode' ifAbsent: [ 'standard' ].
	invocation := self lookupInvocationForSelector: aSelector mode: mode asFormSet: true.
	source := String streamContents: [ :stream |
			          stream nextPutAll: aFormSetSelector asString.
			          stream cr.
			          stream cr.
			          stream tab.
			          stream nextPutAll: '^ '.
			          stream nextPutAll: invocation ].
	protocol := (self targetBehavior compiledMethodAt: aFormSetSelector) protocolName.
	self targetBehavior compile: source classified: protocol.
	self targetBehavior
		compile: (String streamContents: [ :stream |
					 stream nextPutAll: aSelector asString.
					 stream cr.
					 stream cr.
					 stream tab.
					 stream nextPutAll: '^ self '.
					 stream nextPutAll: aFormSetSelector asString.
					 stream nextPutAll: ' asForm' ])
		classified: getterProtocol
]

{ #category : 'private' }
OPIconImporter >> compileIconEntry: aDictionary forSelector: aSelector [

	| mode formSetSelector |
	mode := aDictionary at: 'mode' ifAbsent: [ 'standard' ].
	self compileContentsMethod: (self contentsSelectorFor: aSelector infix: '') base64: (aDictionary at: 'base64_1x').
	self compileContentsMethod: (self contentsSelectorFor: aSelector infix: '2x') base64: (aDictionary at: 'base64_2x').
	mode = 'explicitDark' ifTrue: [
			self compileContentsMethod: (self contentsSelectorFor: aSelector infix: 'Dark') base64: (aDictionary at: 'base64_dark_1x').
			self compileContentsMethod: (self contentsSelectorFor: aSelector infix: 'Dark2x') base64: (aDictionary at: 'base64_dark_2x') ].
	formSetSelector := (aSelector asString , 'FormSet') asSymbol.
	(self targetBehavior includesSelector: formSetSelector)
		ifTrue: [ self compileFormSetCompanion: formSetSelector forIcon: aSelector entry: aDictionary ]
		ifFalse: [ self compileIconGetter: aSelector mode: mode ]
]

{ #category : 'private' }
OPIconImporter >> compileIconGetter: aSelector mode: aModeString [

	| source |
	source := String streamContents: [ :stream |
			          stream nextPutAll: aSelector asString.
			          stream cr.
			          stream cr.
			          stream tab.
			          stream nextPutAll: '^ '.
			          stream nextPutAll: (self lookupInvocationForSelector: aSelector mode: aModeString asFormSet: false) ].
	self targetBehavior compile: source classified: getterProtocol
]

{ #category : 'private' }
OPIconImporter >> contentsSelectorFor: aSelector infix: anInfixString [

	^ (String streamContents: [ :stream |
			   stream nextPutAll: aSelector asString.
			   stream nextPutAll: anInfixString.
			   stream nextPutAll: contentsSuffix ]) asSymbol
]

{ #category : 'private' }
OPIconImporter >> importEntries: aManifestDictionary forSelectors: aCollection [

	| imported |
	imported := aCollection
		            collect: [ :eachName |
				            | selector |
				            selector := eachName asSymbol.
				            self compileIconEntry: (aManifestDictionary at: eachName asString) forSelector: selector.
				            selector ]
		            as: Array.
	targetClass resetIcons.
	^ imported
]

{ #category : 'importing' }
OPIconImporter >> importIcon: aSelector from1xFile: aFile1x file2x: aFile2x dark1xFile: aDarkFile1x dark2xFile: aDarkFile2x [

	| entry |
	entry := {
		         ('mode' -> 'explicitDark').
		         ('base64_1x' -> (self base64ContentsOfFile: aFile1x)).
		         ('base64_2x' -> (self base64ContentsOfFile: aFile2x)).
		         ('base64_dark_1x' -> (self base64ContentsOfFile: aDarkFile1x)).
		         ('base64_dark_2x' -> (self base64ContentsOfFile: aDarkFile2x)) } asDictionary.
	self compileIconEntry: entry forSelector: aSelector asSymbol.
	targetClass resetIcons.
	^ aSelector asSymbol
]

{ #category : 'importing' }
OPIconImporter >> importIcon: aSelector from1xFile: aFile1x file2x: aFile2x mode: aModeString [

	| entry |
	entry := {
		         ('mode' -> aModeString).
		         ('base64_1x' -> (self base64ContentsOfFile: aFile1x)).
		         ('base64_2x' -> (self base64ContentsOfFile: aFile2x)) } asDictionary.
	self compileIconEntry: entry forSelector: aSelector asSymbol.
	targetClass resetIcons.
	^ aSelector asSymbol
]

{ #category : 'importing' }
OPIconImporter >> importManifest: aFileReference [

	| manifest |
	manifest := NeoJSONReader fromString: aFileReference contents.
	^ self importEntries: manifest forSelectors: manifest keys sorted
]

{ #category : 'importing' }
OPIconImporter >> importManifest: aFileReference selectors: aCollection [

	| manifest |
	manifest := NeoJSONReader fromString: aFileReference contents.
	^ self importEntries: manifest forSelectors: (aCollection collect: #asString)
]

{ #category : 'initialization' }
OPIconImporter >> initialize [

	super initialize.
	isInstanceSide := false.
	contentsSuffix := 'Contents'.
	getterProtocol := 'accessing - icons'.
	contentsProtocol := 'private - contents'
]

{ #category : 'private' }
OPIconImporter >> lookupInvocationForSelector: aSelector mode: aModeString asFormSet: aBoolean [

	| prefix contents1x contents2x |
	prefix := aBoolean
		          ifTrue: [
				          aModeString = 'darkColored'
					          ifTrue: [ 'darkColoredIconFormSetAt: #' ]
					          ifFalse: [ 'iconFormSetAt: #' ] ]
		          ifFalse: [
				          aModeString = 'darkColored'
					          ifTrue: [ 'darkColoredIconAt: #' ]
					          ifFalse: [ 'iconAt: #' ] ].
	contents1x := self contentsSelectorFor: aSelector infix: ''.
	contents2x := self contentsSelectorFor: aSelector infix: '2x'.
	^ String streamContents: [ :stream |
			  stream nextPutAll: self receiverExpression.
			  stream space.
			  stream nextPutAll: prefix.
			  stream nextPutAll: aSelector asString.
			  stream nextPutAll: ' fromContents: self '.
			  stream nextPutAll: contents1x asString.
			  stream nextPutAll: ' contents2x: self '.
			  stream nextPutAll: contents2x asString.
			  aModeString = 'explicitDark' ifTrue: [
					  stream nextPutAll: ' darkContents: self '.
					  stream nextPutAll: (self contentsSelectorFor: aSelector infix: 'Dark') asString.
					  stream nextPutAll: ' darkContents2x: self '.
					  stream nextPutAll: (self contentsSelectorFor: aSelector infix: 'Dark2x') asString ] ]
]

{ #category : 'private' }
OPIconImporter >> receiverExpression [

	^ isInstanceSide
		  ifTrue: [ 'self class' ]
		  ifFalse: [ 'self' ]
]

{ #category : 'private' }
OPIconImporter >> targetBehavior [

	^ isInstanceSide
		  ifTrue: [ targetClass ]
		  ifFalse: [ targetClass class ]
]

{ #category : 'configuring' }
OPIconImporter >> targetClass: anIconsClass [

	targetClass := anIconsClass
]

{ #category : 'configuring' }
OPIconImporter >> useInstanceSideSingularConvention [

	isInstanceSide := true.
	contentsSuffix := 'Content'.
	getterProtocol := 'initialization'
]

{ #category : 'private' }
OPIconImporter >> wrapBase64String: aBase64String lineWidth: aWidth [

	^ String streamContents: [ :stream |
			  | index length |
			  index := 1.
			  length := aBase64String size.
			  [ index <= length ] whileTrue: [
					  | end |
					  end := index + aWidth - 1 min: length.
					  stream nextPutAll: (aBase64String copyFrom: index to: end).
					  end < length ifTrue: [ stream cr ].
					  index := end + 1 ] ]
]
