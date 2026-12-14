"
Tests for OPIconImporter covering JSON manifest imports, dark-colored and explicit dark overrides, FormSet companion getters, instance-side singular conventions, and direct PNG file pair imports.
"
Class {
	#name : 'OPIconImporterTest',
	#superclass : 'TestCase',
	#instVars : [
		'tempDirectory',
		'iconsClass'
	],
	#category : 'OpenPonk-DevTools-Tests-Icons',
	#package : 'OpenPonk-DevTools-Tests',
	#tag : 'Icons'
}

{ #category : 'helpers' }
OPIconImporterTest >> base64PngExtent: anExtent color: aColor [

	| form |
	form := (Form extent: anExtent depth: 32)
		        fillColor: aColor;
		        yourself.
	^ (ByteArray streamContents: [ :stream | PNGReadWriter putForm: form onStream: stream ]) base64Encoded
]

{ #category : 'running' }
OPIconImporterTest >> setUp [

	super setUp.
	tempDirectory := FileLocator temp / ('openponk-icon-importer-test-' , UUID new asString36).
	tempDirectory ensureCreateDirectory.
	iconsClass := OPIcons newAnonymousSubclass
]

{ #category : 'running' }
OPIconImporterTest >> tearDown [

	iconsClass ifNotNil: [ iconsClass resetIcons ].
	tempDirectory ifNotNil: [ tempDirectory ensureDeleteAll ].
	super tearDown
]

{ #category : 'tests' }
OPIconImporterTest >> testImportManifestFilteredSelectorsAndFormSetCompanion [

	| manifestFile logoFormSet badgeFormSet |
	iconsClass class compile: 'logoFormSet ^ nil' classified: 'accessing'.
	iconsClass class compile: 'badgeFormSet ^ nil' classified: 'accessing'.
	manifestFile := self writeManifest: {
			                ('logo' -> {
				                 ('width' -> 16).
				                 ('height' -> 8).
				                 ('mode' -> 'darkColored').
				                 ('base64_1x' -> (self base64PngExtent: 16 @ 8 color: (Color fromHexString: '0063A8'))).
				                 ('base64_2x' -> (self base64PngExtent: 32 @ 16 color: (Color fromHexString: '0063A8'))) } asDictionary).
			                ('badge' -> {
				                 ('width' -> 16).
				                 ('height' -> 16).
				                 ('base64_1x' -> (self base64PngExtent: 16 @ 16 color: Color black)).
				                 ('base64_2x' -> (self base64PngExtent: 32 @ 32 color: Color black)) } asDictionary).
			                ('ignoredIcon' -> {
				                 ('width' -> 16).
				                 ('height' -> 16).
				                 ('mode' -> 'standard').
				                 ('base64_1x' -> (self base64PngExtent: 16 @ 16 color: Color black)).
				                 ('base64_2x' -> (self base64PngExtent: 32 @ 32 color: Color black)) } asDictionary) } asDictionary.

	OPIconImporter importManifest: manifestFile into: iconsClass selectors: #( #logo #badge ).

	self assertCollection: iconsClass iconSelectors hasSameElements: #( #logo #badge ).
	self deny: (iconsClass class includesSelector: #ignoredIcon) description: 'Unselected icon must not be imported'.
	OPIconThemeAdapter useUITheme: PharoLightTheme new during: [
			iconsClass resetIcons.
			logoFormSet := iconsClass perform: #logoFormSet.
			self assert: logoFormSet class identicalTo: FormSet.
			self assertCollection: (logoFormSet forms collect: #extent) hasSameElements: {
					(16 @ 8).
					(32 @ 16) }.
			self assert: (iconsClass perform: #logo) identicalTo: logoFormSet asForm.
			badgeFormSet := iconsClass perform: #badgeFormSet.
			self assert: badgeFormSet class identicalTo: FormSet.
			self assertCollection: (badgeFormSet forms collect: #extent) hasSameElements: {
					(16 @ 16).
					(32 @ 32) }.
			self assert: (iconsClass perform: #badge) identicalTo: badgeFormSet asForm ]
]

{ #category : 'tests' }
OPIconImporterTest >> testImportManifestInstanceSideSingularConvention [

	| manifestFile instance form1x formSet |
	manifestFile := self writeManifest: { ('poolPalette' -> {
			                 ('width' -> 32).
			                 ('height' -> 16).
			                 ('mode' -> 'standard').
			                 ('base64_1x' -> (self base64PngExtent: 32 @ 16 color: Color black)).
			                 ('base64_2x' -> (self base64PngExtent: 64 @ 32 color: Color black)) } asDictionary) } asDictionary.

	OPIconImporter new
		targetClass: iconsClass;
		useInstanceSideSingularConvention;
		importManifest: manifestFile.

	self assert: (iconsClass includesSelector: #poolPalette) description: 'Instance-side getter must be compiled'.
	self assert: (iconsClass includesSelector: #poolPaletteContent) description: 'Singular 1x Content selector must be compiled'.
	self assert: (iconsClass includesSelector: #poolPalette2xContent) description: 'Singular 2x Content selector must be compiled'.
	self assert: (iconsClass compiledMethodAt: #poolPalette) protocolName equals: #initialization.

	instance := iconsClass new.
	OPIconThemeAdapter useUITheme: PharoLightTheme new during: [
			iconsClass resetIcons.
			form1x := instance perform: #poolPalette.
			formSet := iconsClass formSetAt: #poolPalette ifAbsent: [ nil ].
			self assert: form1x extent equals: 32 @ 16.
			self assert: form1x identicalTo: formSet asForm.
			self assertCollection: (formSet forms collect: #extent) hasSameElements: {
					(32 @ 16).
					(64 @ 32) } ]
]

{ #category : 'tests' }
OPIconImporterTest >> testImportManifestStandardDarkColoredAndExplicitDark [

	| manifestFile formMapping stdFormSet dcFormSet expFormSet |
	manifestFile := self writeManifest: {
			                ('sampleIcon' -> {
				                 ('width' -> 16).
				                 ('height' -> 16).
				                 ('mode' -> 'standard').
				                 ('base64_1x' -> (self base64PngExtent: 16 @ 16 color: Color black)).
				                 ('base64_2x' -> (self base64PngExtent: 32 @ 32 color: Color black)) } asDictionary).
			                ('brandIcon' -> {
				                 ('width' -> 16).
				                 ('height' -> 16).
				                 ('mode' -> 'darkColored').
				                 ('base64_1x' -> (self base64PngExtent: 16 @ 16 color: (Color fromHexString: '0063A8'))).
				                 ('base64_2x' -> (self base64PngExtent: 32 @ 32 color: (Color fromHexString: '0063A8'))) } asDictionary).
			                ('customDarkIcon' -> {
				                 ('width' -> 16).
				                 ('height' -> 16).
				                 ('mode' -> 'explicitDark').
				                 ('base64_1x' -> (self base64PngExtent: 16 @ 16 color: Color red)).
				                 ('base64_2x' -> (self base64PngExtent: 32 @ 32 color: Color blue)).
				                 ('base64_dark_1x' -> (self base64PngExtent: 16 @ 16 color: Color green)).
				                 ('base64_dark_2x' -> (self base64PngExtent: 32 @ 32 color: Color yellow)) } asDictionary) } asDictionary.

	OPIconImporter importManifest: manifestFile into: iconsClass.

	self assertCollection: iconsClass iconSelectors hasSameElements: #( #sampleIcon #brandIcon #customDarkIcon ).
	self assert: (iconsClass class includesSelector: #sampleIconContents) description: '1x contents selector must be compiled'.
	self assert: (iconsClass class includesSelector: #sampleIcon2xContents) description: '2x contents selector must be compiled'.
	self
		assert: (iconsClass class includesSelector: #customDarkIconDarkContents)
		description: 'Dark 1x contents selector must be compiled'.
	self
		assert: (iconsClass class includesSelector: #customDarkIconDark2xContents)
		description: 'Dark 2x contents selector must be compiled'.

	formMapping := ScalingCanvas classPool at: #FormMapping.
	OPIconThemeAdapter useUITheme: PharoLightTheme new during: [
			iconsClass resetIcons.
			iconsClass perform: #sampleIcon.
			stdFormSet := iconsClass formSetAt: #sampleIcon ifAbsent: [ nil ].
			self assert: stdFormSet extent equals: 16 @ 16.
			self assertCollection: (stdFormSet forms collect: #extent) hasSameElements: {
					(16 @ 16).
					(32 @ 32) }.
			self assert: (formMapping at: stdFormSet asForm ifAbsent: [ nil ]) identicalTo: (stdFormSet asFormAtScale: 2).

			iconsClass perform: #customDarkIcon.
			expFormSet := iconsClass formSetAt: #customDarkIcon ifAbsent: [ nil ].
			self assert: (expFormSet asForm colorAt: 2 @ 2) equals: Color red.
			self assert: ((expFormSet asFormAtScale: 2) colorAt: 2 @ 2) equals: Color blue ].

	OPIconThemeAdapter useUITheme: PharoDarkTheme new during: [
			iconsClass resetIcons.
			iconsClass perform: #brandIcon.
			dcFormSet := iconsClass formSetAt: #brandIcon ifAbsent: [ nil ].
			self assertCollection: (dcFormSet forms collect: #extent) hasSameElements: {
					(16 @ 16).
					(32 @ 32) }.
			self assert: (dcFormSet asForm colorAt: 2 @ 2) lightness > 0.45 description: 'Dark-colored 1x icon must be lifted in dark mode'.

			iconsClass perform: #customDarkIcon.
			expFormSet := iconsClass formSetAt: #customDarkIcon ifAbsent: [ nil ].
			self assert: (expFormSet asForm colorAt: 2 @ 2) equals: Color green.
			self assert: ((expFormSet asFormAtScale: 2) colorAt: 2 @ 2) equals: Color yellow ]
]

{ #category : 'tests' }
OPIconImporterTest >> testImportStandalonePngFiles [

	| file1x file2x dark1x dark2x formSet |
	file1x := self writePngFileNamed: 'manual-1x.png' extent: 16 @ 16 color: Color red.
	file2x := self writePngFileNamed: 'manual-2x.png' extent: 32 @ 32 color: Color blue.
	dark1x := self writePngFileNamed: 'manual-dark-1x.png' extent: 16 @ 16 color: Color green.
	dark2x := self writePngFileNamed: 'manual-dark-2x.png' extent: 32 @ 32 color: Color yellow.

	OPIconImporter
		importIcon: #manualStandardIcon
		from1xFile: file1x
		file2x: file2x
		into: iconsClass.
	OPIconImporter
		importDarkColoredIcon: #manualDarkColoredIcon
		from1xFile: file1x
		file2x: file2x
		into: iconsClass.
	OPIconImporter
		importIcon: #manualExplicitDarkIcon
		from1xFile: file1x
		file2x: file2x
		dark1xFile: dark1x
		dark2xFile: dark2x
		into: iconsClass.

	self
		assertCollection: iconsClass iconSelectors
		hasSameElements: #( #manualStandardIcon #manualDarkColoredIcon #manualExplicitDarkIcon ).

	OPIconThemeAdapter useUITheme: PharoLightTheme new during: [
			iconsClass resetIcons.
			self assert: ((iconsClass perform: #manualStandardIcon) colorAt: 2 @ 2) equals: Color red.
			formSet := iconsClass formSetAt: #manualStandardIcon ifAbsent: [ nil ].
			self assert: ((formSet asFormAtScale: 2) colorAt: 2 @ 2) equals: Color blue ].

	OPIconThemeAdapter useUITheme: PharoDarkTheme new during: [
			iconsClass resetIcons.
			self assert: (iconsClass perform: #manualDarkColoredIcon) extent equals: 16 @ 16.
			self assert: ((iconsClass perform: #manualExplicitDarkIcon) colorAt: 2 @ 2) equals: Color green.
			formSet := iconsClass formSetAt: #manualExplicitDarkIcon ifAbsent: [ nil ].
			self assert: ((formSet asFormAtScale: 2) colorAt: 2 @ 2) equals: Color yellow ]
]

{ #category : 'helpers' }
OPIconImporterTest >> writeManifest: aDictionary [

	| file |
	file := tempDirectory / 'manifest.json'.
	file writeStreamDo: [ :stream | stream nextPutAll: (NeoJSONWriter toStringPretty: aDictionary) ].
	^ file
]

{ #category : 'helpers' }
OPIconImporterTest >> writePngFileNamed: aFileName extent: anExtent color: aColor [

	| file form |
	file := tempDirectory / aFileName.
	form := (Form extent: anExtent depth: 32)
		        fillColor: aColor;
		        yourself.
	file binaryWriteStreamDo: [ :stream | PNGReadWriter putForm: form onStream: stream ].
	^ file
]
