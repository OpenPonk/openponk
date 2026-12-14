"
Central registry and theme-aware cache for OpenPonk icons across 1x and 2x Hi-DPI scales.

Subclasses provide embedded PNG icons (1x and 2x Base64 payloads, plus optional explicit dark variants) cached per active UI theme polarity as FormSet instances. When a cached FormSet provides a 2x representation, its 1x Form identity is registered in ScalingCanvas FormMapping so Spec 2 consumers requesting 1x Forms automatically render crisp 2x graphics at scale factor 2. Tracked FormMapping entries are unregistered selectively per subclass on theme changes and cache resets without disturbing Pharo system icon mappings.

Monochrome icons adapt automatically to dark UI themes, dark-colored brand icons use dark-colored adaptation, and explicit dark overrides bypass algorithmic adaptation in dark themes. See scripts/icons/README.md for the SVG build pipeline, style tokens, and wiring recipes.
"
Class {
	#name : 'OPIcons',
	#superclass : 'Object',
	#classInstVars : [
		'Icons',
		'cachedThemeKey',
		'registeredScalingForms'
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

	^ (self formSetAt: aName ifAbsent: [ ^ aBlock value ]) asForm
]

{ #category : 'accessing' }
OPIcons class >> at: aSymbol ifPresent: aBlockClosure [
	"Answer the result of evaluating aBlockClosure with the icon associated with aSymbol, or nil if absent."
	| icon |
	icon := self at: aSymbol ifAbsent: [ nil ].
	^ icon ifNotNil: [ aBlockClosure value: icon ]
]

{ #category : 'private' }
OPIcons class >> cacheThemeKey [

	^ {
		  #formSet.
		  OPIconThemeAdapter current themeCacheKey }
]

{ #category : 'private' }
OPIcons class >> cachedFormSetAt: aName ifAbsentPut: aBlock [

	self ensureCacheMatchesCurrentTheme.
	^ Icons at: aName ifAbsentPut: [
			  | formSet |
			  formSet := aBlock value.
			  self registerFormSetInScalingCanvas: formSet.
			  formSet ]
]

{ #category : 'private' }
OPIcons class >> darkColoredIconAt: aName fromContents: aBase64String [

	^ (self
		   cachedFormSetAt: aName
		   ifAbsentPut: [ FormSet form: (OPIconThemeAdapter current adaptDarkColoredForm: (self formFromBase64: aBase64String)) ])
		  asForm
]

{ #category : 'private' }
OPIcons class >> darkColoredIconAt: aName fromContents: aBase64String contents2x: aBase64String2x [

	^ (self darkColoredIconFormSetAt: aName fromContents: aBase64String contents2x: aBase64String2x) asForm
]

{ #category : 'private' }
OPIcons class >> darkColoredIconFormSetAt: aName fromContents: aBase64String contents2x: aBase64String2x [

	^ self cachedFormSetAt: aName ifAbsentPut: [
			  | adapter |
			  adapter := OPIconThemeAdapter current.
			  self
				  formSetWith1x: (adapter adaptDarkColoredForm: (self formFromBase64: aBase64String))
				  form2x: (adapter adaptDarkColoredForm: (self formFromBase64: aBase64String2x)) ]
]

{ #category : 'private' }
OPIcons class >> ensureCacheMatchesCurrentTheme [

	| themeKey |
	themeKey := self cacheThemeKey.
	(Icons isNotNil and: [ cachedThemeKey = themeKey ]) ifTrue: [ ^ self ].
	self unregisterScalingCanvasForms.
	Icons := Dictionary new.
	cachedThemeKey := themeKey
]

{ #category : 'private' }
OPIcons class >> formFromBase64: aBase64String [

	^ (Form fromBinaryStream: aBase64String base64Decoded asByteArray readStream) asFormOfDepth: 32
]

{ #category : 'accessing' }
OPIcons class >> formSetAt: aName ifAbsent: aBlock [

	| icon |
	self ensureCacheMatchesCurrentTheme.
	Icons at: aName ifPresent: [ :cached | ^ cached ].
	(self iconSelectors includes: aName) ifFalse: [ ^ aBlock value ].
	icon := self perform: aName.
	^ Icons at: aName ifAbsentPut: [ FormSet form: (self adaptedFormFrom: icon) ]
]

{ #category : 'accessing' }
OPIcons class >> formSetAt: aSymbol ifPresent: aBlockClosure [
	"Answer the result of evaluating aBlockClosure with the icon FormSet associated with aSymbol, or nil if absent."

	| formSet |
	formSet := self formSetAt: aSymbol ifAbsent: [ nil ].
	^ formSet ifNotNil: [ aBlockClosure value: formSet ]
]

{ #category : 'private' }
OPIcons class >> formSetWith1x: aForm1x form2x: aForm2x [

	^ FormSet extent: aForm1x extent depth: 32 forms: {
			  aForm1x.
			  aForm2x }
]

{ #category : 'private' }
OPIcons class >> iconAt: aName fromContents: aBase64String [

	^ (self cachedFormSetAt: aName ifAbsentPut: [ FormSet form: (self adaptedFormFrom: (self formFromBase64: aBase64String)) ])
		  asForm
]

{ #category : 'private' }
OPIcons class >> iconAt: aName fromContents: aBase64String contents2x: aBase64String2x [

	^ (self iconFormSetAt: aName fromContents: aBase64String contents2x: aBase64String2x) asForm
]

{ #category : 'private' }
OPIcons class >> iconAt: aName fromContents: lightBase64String contents2x: lightBase64String2x darkContents: darkBase64String darkContents2x: darkBase64String2x [

	^ (self
		   iconFormSetAt: aName
		   fromContents: lightBase64String
		   contents2x: lightBase64String2x
		   darkContents: darkBase64String
		   darkContents2x: darkBase64String2x) asForm
]

{ #category : 'private' }
OPIcons class >> iconFormSetAt: aName fromContents: aBase64String contents2x: aBase64String2x [

	^ self cachedFormSetAt: aName ifAbsentPut: [
			  self
				  formSetWith1x: (self adaptedFormFrom: (self formFromBase64: aBase64String))
				  form2x: (self adaptedFormFrom: (self formFromBase64: aBase64String2x)) ]
]

{ #category : 'private' }
OPIcons class >> iconFormSetAt: aName fromContents: lightBase64String contents2x: lightBase64String2x darkContents: darkBase64String darkContents2x: darkBase64String2x [

	^ self cachedFormSetAt: aName ifAbsentPut: [
			  OPIconThemeAdapter current isDark
				  ifTrue: [ self formSetWith1x: (self formFromBase64: darkBase64String) form2x: (self formFromBase64: darkBase64String2x) ]
				  ifFalse: [ self formSetWith1x: (self formFromBase64: lightBase64String) form2x: (self formFromBase64: lightBase64String2x) ] ]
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

{ #category : 'private' }
OPIcons class >> registerFormSet: aFormSet trackingIn: aCollection [

	self scalingCanvasFormMapping ifNotNil: [ :formMapping |
			| form1x form2x |
			form1x := aFormSet asForm.
			form2x := aFormSet forms detect: [ :each | each extent = (aFormSet extent * 2) ] ifNone: [ ^ self ].
			formMapping at: form1x put: form2x.
			aCollection add: form1x ]
]

{ #category : 'private' }
OPIcons class >> registerFormSetInScalingCanvas: aFormSet [

	registeredScalingForms ifNil: [ registeredScalingForms := IdentitySet new ].
	self registerFormSet: aFormSet trackingIn: registeredScalingForms
]

{ #category : 'accessing' }
OPIcons class >> resetIcons [

	<script>
	self unregisterScalingCanvasForms.
	Icons := nil.
	cachedThemeKey := nil.
	self subclassesDo: #resetIcons.
	^ nil
]

{ #category : 'private' }
OPIcons class >> scalingCanvasFormMapping [

	^ ScalingCanvas classPool at: #FormMapping ifAbsent: [ nil ]
]

{ #category : 'class initialization' }
OPIcons class >> subscribeToThemeChanges [

	OPDiagramTheme announcer unsubscribe: self.
	OPDiagramTheme announcer when: OPThemeChanged send: #resetIcons to: self
]

{ #category : 'private' }
OPIcons class >> unregisterScalingCanvasForms [

	self unregisterScalingCanvasForms: registeredScalingForms.
	registeredScalingForms := nil
]

{ #category : 'private' }
OPIcons class >> unregisterScalingCanvasForms: aCollection [

	aCollection ifNil: [ ^ self ].
	self scalingCanvasFormMapping ifNotNil: [ :formMapping | aCollection do: [ :each | formMapping removeKey: each ifAbsent: [ ] ] ].
	aCollection removeAll
]
