Class {
	#name : 'OPIconsTest',
	#superclass : 'TestCase',
	#category : 'OpenPonk-Core-Tests-Icons',
	#package : 'OpenPonk-Core-Tests',
	#tag : 'Icons'
}

{ #category : 'helpers' }
OPIconsTest >> alphaValuesOf: aForm [

	| form32 width height values |
	form32 := aForm asFormOfDepth: 32.
	form32 unhibernate.
	width := form32 width.
	height := form32 height.
	values := ByteArray new: width * height.
	1 to: values size do: [ :index | values at: index put: ((form32 bits at: index) bitShift: -24) ].
	^ values
]

{ #category : 'helpers' }
OPIconsTest >> averageOpaqueLuminanceOf: aForm [

	| form32 bits opaqueCount luminanceSum |
	form32 := aForm asFormOfDepth: 32.
	form32 unhibernate.
	bits := form32 bits.
	opaqueCount := 0.
	luminanceSum := 0.0.
	1 to: bits size do: [ :index |
			| pixel alpha |
			pixel := bits at: index.
			alpha := pixel bitShift: -24.
			alpha > 16 ifTrue: [
					| red green blue |
					red := ((pixel bitShift: -16) bitAnd: 255) / 255.0.
					green := ((pixel bitShift: -8) bitAnd: 255) / 255.0.
					blue := (pixel bitAnd: 255) / 255.0.
					opaqueCount := opaqueCount + 1.
					luminanceSum := luminanceSum + (Color r: red g: green b: blue) luminance ] ].
	opaqueCount = 0 ifTrue: [ ^ 0.0 ].
	^ luminanceSum / opaqueCount
]

{ #category : 'helpers' }
OPIconsTest >> pixelBitsOf: aForm [

	| form32 |
	form32 := aForm asFormOfDepth: 32.
	form32 unhibernate.
	^ form32 bits copy
]

{ #category : 'running' }
OPIconsTest >> tearDown [
	OPIcons resetIcons.
	super tearDown
]

{ #category : 'tests' }
OPIconsTest >> testAllCoreAndIdeaIconsDecodeToValidForms [
	| iconClasses |
	iconClasses := {
		OPCoreIcons.
		OPIdeaActionsIcons.
		OPIdeaGraphIcons.
		OPIdeaWelcomeIcons }.
	iconClasses do: [ :iconClass |
		| selectors |
		selectors := iconClass iconSelectors.
		self denyEmpty: selectors.
		selectors do: [ :sel |
			| form |
			form := iconClass perform: sel.
			self
				assert: form isForm
				description: iconClass name , '>>#' , sel asString , ' must return a Form'.
			self
				assert: form width > 0
				description: iconClass name , '>>#' , sel asString , ' must have positive width'.
			self
				assert: form height > 0
				description: iconClass name , '>>#' , sel asString , ' must have positive height' ] ]
]

{ #category : 'tests' }
OPIconsTest >> testAlwaysUseLightCanvasDoesNotDisableDarkModeGuiIcons [

	| originalAlwaysUseLightCanvas |
	originalAlwaysUseLightCanvas := OPDiagramTheme alwaysUseLightCanvas.
	[
		OPDiagramTheme alwaysUseLightCanvas: true.
		self assert: OPDiagramTheme current isLight description: 'Diagram canvas theme must be light when alwaysUseLightCanvas is true'.
		OPIconThemeAdapter useUITheme: PharoDarkTheme new during: [
				self
					assert: (self averageOpaqueLuminanceOf: OPCoreIcons opDiagramIcon) > 0.65
					description: 'Monochrome GUI icon must remain adapted for dark UI even when alwaysUseLightCanvas is true'.
				self
					assert: (self averageOpaqueLuminanceOf: OPCoreIcons openponkIcon) > 0.65
					description: 'OpenPonk GUI icon must remain adapted for dark UI even when alwaysUseLightCanvas is true' ] ] ensure: [
		OPDiagramTheme alwaysUseLightCanvas: originalAlwaysUseLightCanvas ]
]

{ #category : 'tests' }
OPIconsTest >> testAtIfAbsentAdaptsRawSubclassAndAdaptedFormFromDelegates [

	| rawBlackForm adaptedForm rawCached rawSecond |
	rawBlackForm := (Form extent: 4 @ 4 depth: 32)
		                fillColor: Color black;
		                yourself.
	OPIconThemeAdapter useUITheme: PharoDarkTheme new during: [
			adaptedForm := OPIcons adaptedFormFrom: rawBlackForm.
			self
				assert: (self averageOpaqueLuminanceOf: adaptedForm) > 0.65
				description: 'OPIcons adaptedFormFrom: must delegate to active OPIconThemeAdapter'.

			OPStubRawIcons resetIcons.
			rawCached := OPStubRawIcons at: #stubRawBlackIcon ifAbsent: [ nil ].
			rawSecond := OPStubRawIcons at: #stubRawBlackIcon ifAbsent: [ nil ].
			self assert: rawCached isForm description: 'Unmigrated OPIcons subclass lookup must return a Form'.
			self
				assert: (self averageOpaqueLuminanceOf: rawCached) > 0.65
				description: 'Unmigrated OPIcons subclass icon must be adapted in dark mode'.
			self assert: rawSecond identicalTo: rawCached ]
]

{ #category : 'tests' }
OPIconsTest >> testDarkModeAdaptsMonochromeAndDarkColoredIconsPreservingAlphaAndColoredIcons [

	| lightMonochromeForms lightDarkColoredForms lightSelectBits lightZoomInBits |
	lightMonochromeForms := Dictionary new.
	lightDarkColoredForms := Dictionary new.
	lightSelectBits := nil.
	lightZoomInBits := nil.
	OPIconThemeAdapter useUITheme: PharoLightTheme new during: [
			#( #opDiagramIcon #opHideLabelsIcon #opHideSomeLabelsIcon #opShowLabelsIcon ) do: [ :selector |
				lightMonochromeForms at: selector put: (OPCoreIcons perform: selector) ].
			#( #openponkIcon #opCheckAllIcon #logo ) do: [ :selector |
				lightDarkColoredForms at: selector put: (OPCoreIcons perform: selector) ].
			lightSelectBits := self pixelBitsOf: OPCoreIcons opSelectIcon.
			lightZoomInBits := self pixelBitsOf: OPIdeaGraphIcons zoomInIcon ].

	{
		PharoDarkTheme new.
		DarkBlueTheme new } do: [ :darkTheme |
			OPIconThemeAdapter useUITheme: darkTheme during: [
					lightMonochromeForms keysAndValuesDo: [ :selector :lightForm |
							| darkForm |
							darkForm := OPCoreIcons perform: selector.
							self assert: darkForm extent equals: lightForm extent.
							self assert: (self alphaValuesOf: darkForm) equals: (self alphaValuesOf: lightForm).
							self assert: (self averageOpaqueLuminanceOf: darkForm) > 0.65 description: (String streamContents: [ :stream |
										 stream << 'Monochrome icon #'.
										 stream << selector asString.
										 stream << ' must be clearly bright in dark mode' ]) ].

					lightDarkColoredForms keysAndValuesDo: [ :selector :lightForm |
							| darkForm |
							darkForm := OPCoreIcons perform: selector.
							self assert: darkForm extent equals: lightForm extent.
							self assert: (self alphaValuesOf: darkForm) equals: (self alphaValuesOf: lightForm).
							self assert: (self averageOpaqueLuminanceOf: darkForm) > 0.65 description: (String streamContents: [ :stream |
										 stream << 'Dark colored icon #'.
										 stream << selector asString.
										 stream << ' must be clearly bright in dark mode' ]) ].

					self assert: (self pixelBitsOf: OPCoreIcons opSelectIcon) equals: lightSelectBits.
					self assert: (self pixelBitsOf: OPIdeaGraphIcons zoomInIcon) equals: lightZoomInBits ] ]
]

{ #category : 'tests' }
OPIconsTest >> testLightModeReturnsOriginalUnadaptedForms [

	OPIconThemeAdapter useUITheme: PharoLightTheme new during: [
			#( #opDiagramIcon #opHideLabelsIcon #opHideSomeLabelsIcon #opShowLabelsIcon ) do: [ :selector |
					self
						assert: (self averageOpaqueLuminanceOf: (OPCoreIcons perform: selector)) < 0.15
						description: 'Monochrome icons must remain dark in light mode' ].
			self
				assert: (self averageOpaqueLuminanceOf: OPCoreIcons openponkIcon) < 0.25
				description: 'openponkIcon must remain original dark version in light mode'.
			self
				assert: (self averageOpaqueLuminanceOf: OPCoreIcons opCheckAllIcon) < 0.35
				description: 'opCheckAllIcon must remain original version in light mode'.
			self
				assert: (self averageOpaqueLuminanceOf: OPCoreIcons logo) < 0.25
				description: 'logo must remain original version in light mode' ]
]

{ #category : 'tests' }
OPIconsTest >> testOPIconsLookupAndResetAndInspection [

	| found cached missing reloaded presenter firstItem scaledForm selectorName |
	OPIcons resetIcons.
	found := OPCoreIcons at: #openponkIcon ifPresent: [ :entry | entry ].
	self assert: found isForm description: 'OPIcons lookup must return a Form'.
	cached := OPCoreIcons at: #openponkIcon ifAbsent: [ nil ].
	self assert: cached identicalTo: found.
	missing := OPCoreIcons at: #nonExistentIconSelector ifAbsent: [ #missing ].
	self assert: missing equals: #missing.
	self assert: (OPCoreIcons at: #nonExistentIconSelector ifPresent: [ :entry | entry ]) identicalTo: nil.
	self assert: OPIcons resetIcons identicalTo: nil.
	reloaded := OPCoreIcons at: #openponkIcon ifAbsent: [ nil ].
	self assert: reloaded isForm description: 'Reloaded icon after resetIcons must be a Form'.
	self deny: reloaded identicalTo: found.
	self
		assertCollection: OPCoreIcons iconSelectors
		includesAll: #( #opDiagramIcon #opHideLabelsIcon #opHideSomeLabelsIcon #opShowLabelsIcon ).
	presenter := OPCoreIcons inspectionIcons: SpPresenter new.
	self assert: presenter items size equals: OPCoreIcons iconSelectors size.
	firstItem := presenter items first.
	scaledForm := presenter columns first evaluation value: firstItem.
	selectorName := presenter columns second evaluation value: firstItem.
	self assert: scaledForm isForm description: 'Inspector icon column must evaluate to a Form'.
	self assert: selectorName isSymbol description: 'Inspector name column must evaluate to a selector symbol'
]

{ #category : 'tests' }
OPIconsTest >> testThemeChangedAndUIThemeChangedInvalidateIconCache [

	| firstIcon secondIcon thirdIcon fourthIcon |
	OPIcons initialize.
	OPIcons initialize.
	OPIcons resetIcons.

	firstIcon := OPCoreIcons opDiagramIcon.
	secondIcon := OPCoreIcons opDiagramIcon.
	self assert: secondIcon identicalTo: firstIcon.
	self assert: (OPCoreIcons at: #opDiagramIcon ifAbsent: [ nil ]) identicalTo: firstIcon.

	OPDiagramTheme announceThemeChanged.
	thirdIcon := OPCoreIcons opDiagramIcon.
	self deny: thirdIcon identicalTo: firstIcon.

	OPDiagramTheme codeSupportAnnouncer announce: UIThemeChanged new.
	fourthIcon := OPCoreIcons opDiagramIcon.
	self deny: fourthIcon identicalTo: thirdIcon
]
