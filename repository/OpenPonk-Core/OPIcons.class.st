"
Acts as a central registry and provider for icons used throughout the OpenPonk application GUI.
"
Class {
	#name : 'OPIcons',
	#superclass : 'Object',
	#classInstVars : [
		'Icons',
		'cachedThemeKey'
	],
	#category : 'OpenPonk-Core-Icons',
	#package : 'OpenPonk-Core',
	#tag : 'Icons'
}

{ #category : 'adapting' }
OPIcons class >> adaptedFormFrom: aForm [

	^ OPIconThemeAdapter current adaptForm: aForm
]

{ #category : 'accessing' }
OPIcons class >> at: aName ifAbsent: aBlock [

	| icon |
	self ensureCacheMatchesCurrentTheme.
	Icons at: aName ifPresent: [ :cached | ^ cached ].
	(self iconSelectors includes: aName) ifFalse: [ ^ aBlock value ].
	icon := self perform: aName.
	^ Icons at: aName ifAbsentPut: [ self adaptedFormFrom: icon ]
]

{ #category : 'accessing' }
OPIcons class >> at: aSymbol ifPresent: aBlockClosure [
	"Answer the result of evaluating aBlockClosure with the icon associated with aSymbol, or nil if absent."
	| icon |
	icon := self at: aSymbol ifAbsent: [ nil ].
	^ icon ifNotNil: [ aBlockClosure value: icon ]
]

{ #category : 'private' }
OPIcons class >> cachedIconAt: aName ifAbsentPut: aBlock [

	self ensureCacheMatchesCurrentTheme.
	^ Icons at: aName ifAbsentPut: aBlock
]

{ #category : 'private' }
OPIcons class >> darkColoredIconAt: aName fromContents: aBase64String [

	^ self cachedIconAt: aName ifAbsentPut: [ OPIconThemeAdapter current adaptDarkColoredForm: (self formFromBase64: aBase64String) ]
]

{ #category : 'private' }
OPIcons class >> ensureCacheMatchesCurrentTheme [

	| themeKey |
	themeKey := OPIconThemeAdapter current themeCacheKey.
	(Icons isNotNil and: [ cachedThemeKey = themeKey ]) ifTrue: [ ^ self ].
	Icons := Dictionary new.
	cachedThemeKey := themeKey
]

{ #category : 'private' }
OPIcons class >> formFromBase64: aBase64String [

	^ Form fromBinaryStream: aBase64String base64Decoded asByteArray readStream
]

{ #category : 'private' }
OPIcons class >> iconAt: aName fromContents: aBase64String [

	^ self cachedIconAt: aName ifAbsentPut: [ self adaptedFormFrom: (self formFromBase64: aBase64String) ]
]

{ #category : 'GT-InspectorExtensions' }
OPIcons class >> iconSelectors [

	^ self class selectorsInProtocol: 'accessing - icons'
]

{ #category : 'class initialization' }
OPIcons class >> initialize [

	self subscribeToThemeChanges
]

{ #category : 'inspecting' }
OPIcons class >> inspectionIcons: aBuilder [

	<inspectorPresentationOrder: 40 title: 'Icons'>
	<script: 'self inspect'>
	| selectorsByForms |
	selectorsByForms := (self iconSelectors collect: [ :each |
			                     ([ self perform: each ]
				                      on: Deprecation
				                      do: #resume) -> each ]) asDictionary.
	^ aBuilder newTable
		  items:
			  (selectorsByForms keys sortedAs: [ :each |
					   selectorsByForms at: each ]);
		  addColumn: (SpImageTableColumn new
				   title: 'Icon';
				   evaluated: [ :each |
						   [
						   each scaledToSize:
								   (50 min: each width) @ (16 min: each height) ]
							   on: Deprecation
							   do: #resume ];
				   width: 50;
				   yourself);
		  addColumn: (SpStringTableColumn new
				   title: 'Name';
				   evaluated: [ :each | selectorsByForms at: each ];
				   yourself);
		  yourself
]

{ #category : 'accessing' }
OPIcons class >> resetIcons [

	<script>
	Icons := nil.
	cachedThemeKey := nil.
	self subclassesDo: #resetIcons.
	^ nil
]

{ #category : 'class initialization' }
OPIcons class >> subscribeToThemeChanges [

	OPDiagramTheme announcer unsubscribe: self.
	OPDiagramTheme announcer when: OPThemeChanged send: #resetIcons to: self
]
