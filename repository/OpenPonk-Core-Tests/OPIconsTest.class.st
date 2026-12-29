Class {
	#name : 'OPIconsTest',
	#superclass : 'TestCase',
	#category : 'OpenPonk-Core-Tests-Icons',
	#package : 'OpenPonk-Core-Tests',
	#tag : 'Icons'
}

{ #category : 'helpers' }
OPIconsTest >> allProductionIconEntriesIn: aUITheme [

	| entries |
	entries := OrderedCollection new.
	OPIconThemeAdapter useUITheme: aUITheme during: [
			OPIcons resetIcons.
			((OPIcons allSubclasses reject: [ :eachClass | eachClass package name endsWith: '-Tests' ]) sorted: [ :first :second |
				 first name <= second name ]) do: [ :iconClass |
					| selectors |
					selectors := iconClass iconSelectors asArray sorted.
					selectors isEmpty
						ifTrue: [ self collectInstanceSideIconEntriesFor: iconClass into: entries ]
						ifFalse: [
								selectors do: [ :selector |
										| form |
										form := [ iconClass perform: selector ]
											        on: Deprecation
											        do: [ :warning | warning resume ].
										form isForm ifTrue: [
												entries add: {
														iconClass.
														selector.
														form } ] ] ] ] ].
	^ entries
]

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
OPIconsTest >> assertProductionIconEntryHasValidHiDpiFormSet: anEntry formMapping: aFormMapping [

	| iconClass selector form1x expectedExtent formSet form2x |
	iconClass := anEntry first.
	selector := anEntry second.
	form1x := anEntry third.
	expectedExtent := self expectedExtentForIconClass: iconClass selector: selector.
	formSet := iconClass formSetAt: selector ifAbsent: [ nil ].
	self assert: formSet class identicalTo: FormSet.
	self assert: form1x identicalTo: formSet asForm.
	self assert: form1x extent equals: expectedExtent.
	self assert: form1x depth equals: 32.
	self assertCollection: (formSet forms collect: #extent) hasSameElements: {
			expectedExtent.
			(expectedExtent * 2) }.
	form2x := formSet asFormAtScale: 2.
	self assert: form2x extent equals: expectedExtent * 2.
	self assert: form2x depth equals: 32.
	self assert: (aFormMapping at: form1x ifAbsent: [ nil ]) identicalTo: form2x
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
OPIconsTest >> base64PngForForm: aForm [

	^ (ByteArray streamContents: [ :stream | PNGReadWriter putForm: aForm onStream: stream ]) base64Encoded
]

{ #category : 'helpers' }
OPIconsTest >> collectInstanceSideIconEntriesFor: anIconClass into: aCollection [

	| instance |
	(anIconClass class includesSelector: #current) ifFalse: [ ^ self ].
	instance := anIconClass current.
	(self instanceSideIconSelectorsFor: anIconClass) do: [ :selector |
			| value |
			value := [ instance perform: selector ]
				         on: Error
				         do: [ :error | nil ].
			(value isNotNil and: [ value isForm ]) ifTrue: [
					aCollection add: {
							anIconClass.
							selector.
							value } ] ]
]

{ #category : 'helpers' }
OPIconsTest >> expectedExtentForIconClass: anIconClass selector: aSelector [

	(anIconClass == OPCoreIcons and: [ aSelector == #logo ]) ifTrue: [ ^ 425 @ 147 ].
	((aSelector endsWith: 'PaletteIcon') or: [ #( #poolPalette #lanePalette ) includes: aSelector ]) ifTrue: [ ^ 32 @ 16 ].
	^ 16 @ 16
]

{ #category : 'helpers' }
OPIconsTest >> hasDarkerOpaqueNeighborAt: aPoint in: aForm32 radius: aRadius threshold: aLuminanceThreshold [

	| width height bits |
	width := aForm32 width.
	height := aForm32 height.
	bits := aForm32 bits.
	(aPoint y - aRadius max: 0) to: (aPoint y + aRadius min: height - 1) do: [ :neighborRow |
			(aPoint x - aRadius max: 0) to: (aPoint x + aRadius min: width - 1) do: [ :neighborColumn |
					| neighborPixel |
					neighborPixel := bits at: neighborRow * width + neighborColumn + 1.
					((neighborPixel bitShift: -24) >= 200 and: [ (self luminanceOfPixelWord: neighborPixel) < aLuminanceThreshold ]) ifTrue: [
						^ true ] ] ].
	^ false
]

{ #category : 'helpers' }
OPIconsTest >> instanceSideIconSelectorsFor: anIconClass [

	^ (anIconClass selectors reject: [ :each |
		   each = #initialize or: [ (each endsWith: 'Content') or: [ (each endsWith: 'Contents') or: [ each numArgs > 0 ] ] ] ]) asArray
		  sorted
]

{ #category : 'helpers' }
OPIconsTest >> isExteriorTransparentNeighborAt: aPoint in: aForm32 [

	| width height bits |
	width := aForm32 width.
	height := aForm32 height.
	bits := aForm32 bits.
	#( #( -1 0 ) #( 1 0 ) #( 0 -1 ) #( 0 1 ) ) do: [ :delta |
			| neighborColumn neighborRow |
			neighborColumn := aPoint x + delta first.
			neighborRow := aPoint y + delta second.
			(neighborColumn >= 0 and: [ neighborColumn < width and: [ neighborRow >= 0 and: [ neighborRow < height ] ] ]) ifTrue: [
				((bits at: neighborRow * width + neighborColumn + 1) bitShift: -24) <= 16 ifTrue: [ ^ true ] ] ].
	^ false
]

{ #category : 'helpers' }
OPIconsTest >> isMonochromeForm: aForm [

	| form32 bits visibleCount saturatedCount |
	form32 := (aForm asFormOfDepth: 32) deepCopy.
	form32 unhibernate.
	bits := form32 bits.
	visibleCount := 0.
	saturatedCount := 0.
	1 to: bits size do: [ :index |
			| pixel |
			pixel := bits at: index.
			(pixel bitShift: -24) > 16 ifTrue: [
					visibleCount := visibleCount + 1.
					(self saturationOfPixelWord: pixel) > 0.15 ifTrue: [ saturatedCount := saturatedCount + 1 ] ] ].
	visibleCount = 0 ifTrue: [ ^ false ].
	^ saturatedCount / visibleCount asFloat < 0.10
]

{ #category : 'helpers' }
OPIconsTest >> isOpaqueWhiteMattePixel: aPixelWord at: aPoint in: aForm32 [

	| alpha luminance |
	alpha := aPixelWord bitShift: -24.
	alpha >= 220 ifFalse: [ ^ false ].
	(self saturationOfPixelWord: aPixelWord) < 0.25 ifFalse: [ ^ false ].
	luminance := self luminanceOfPixelWord: aPixelWord.
	luminance > 0.55 ifFalse: [ ^ false ].
	^ self
		  hasDarkerOpaqueNeighborAt: aPoint
		  in: aForm32
		  radius: 2
		  threshold: luminance - 0.15
]

{ #category : 'helpers' }
OPIconsTest >> isSelectorUncached: aSelector on: aReceiver [

	| firstForm secondForm |
	firstForm := [ aReceiver perform: aSelector ]
		             on: Deprecation
		             do: [ :warning | warning resume ].
	secondForm := [ aReceiver perform: aSelector ]
		              on: Deprecation
		              do: [ :warning | warning resume ].
	^ firstForm isForm and: [ firstForm ~~ secondForm ]
]

{ #category : 'helpers' }
OPIconsTest >> isSemiWhiteMattePixel: aPixelWord at: aPoint in: aForm32 [

	| alpha luminance |
	alpha := aPixelWord bitShift: -24.
	(alpha > 16 and: [ alpha < 220 ]) ifFalse: [ ^ false ].
	(self saturationOfPixelWord: aPixelWord) < 0.25 ifFalse: [ ^ false ].
	luminance := self luminanceOfPixelWord: aPixelWord.
	luminance > 0.68 ifFalse: [ ^ false ].
	^ self
		  hasDarkerOpaqueNeighborAt: aPoint
		  in: aForm32
		  radius: 1
		  threshold: luminance - 0.20
]

{ #category : 'helpers' }
OPIconsTest >> isWhiteMattedMonochromeDarkForm: aForm adapter: aDarkAdapter [

	| bits opaqueCount semiCount saturatedCount darkCount |
	bits := self pixelBitsOf: aForm.
	opaqueCount := 0.
	semiCount := 0.
	saturatedCount := 0.
	darkCount := 0.
	bits do: [ :pixel |
			| alpha |
			alpha := pixel bitShift: -24.
			(alpha > 0 and: [ alpha < 255 ]) ifTrue: [ semiCount := semiCount + 1 ].
			alpha > 16 ifTrue: [
					opaqueCount := opaqueCount + 1.
					(self saturationOfPixelWord: pixel) > 0.15 ifTrue: [ saturatedCount := saturatedCount + 1 ].
					(self luminanceOfPixelWord: pixel) < 0.35 ifTrue: [ darkCount := darkCount + 1 ] ] ].
	opaqueCount = 0 ifTrue: [ ^ false ].
	^ saturatedCount / opaqueCount asFloat < 0.10 and: [
			  semiCount / opaqueCount asFloat < 0.10 and: [
				  darkCount / opaqueCount asFloat >= 0.20 and: [ (aDarkAdapter isMonochromeDarkForm: aForm) not ] ] ]
]

{ #category : 'helpers' }
OPIconsTest >> luminanceOfPixelWord: aPixelWord [

	^ ((aPixelWord bitShift: -16) bitAnd: 255) * 0.299 + (((aPixelWord bitShift: -8) bitAnd: 255) * 0.587)
	  + ((aPixelWord bitAnd: 255) * 0.114) / 255.0
]

{ #category : 'helpers' }
OPIconsTest >> pixelBitsOf: aForm [

	| form32 |
	form32 := aForm asFormOfDepth: 32.
	form32 unhibernate.
	^ form32 bits copy
]

{ #category : 'helpers' }
OPIconsTest >> saturationOfPixelWord: aPixelWord [

	| red green blue maximum minimum |
	red := ((aPixelWord bitShift: -16) bitAnd: 255) / 255.0.
	green := ((aPixelWord bitShift: -8) bitAnd: 255) / 255.0.
	blue := (aPixelWord bitAnd: 255) / 255.0.
	maximum := red max: (green max: blue).
	minimum := red min: (green min: blue).
	^ maximum <= 0.0
		  ifTrue: [ 0.0 ]
		  ifFalse: [ maximum - minimum / maximum ]
]

{ #category : 'running' }
OPIconsTest >> tearDown [
	OPIcons resetIcons.
	super tearDown
]

{ #category : 'tests' }
OPIconsTest >> testAllProductionIconsHaveNoWhiteMatteHalo [

	| lightTheme entries offending |
	lightTheme := PharoLightTheme new.
	entries := self allProductionIconEntriesIn: lightTheme.
	offending := OrderedCollection new.
	OPIconThemeAdapter useUITheme: lightTheme during: [
			entries do: [ :entry |
					| formSet form2x |
					formSet := entry first formSetAt: entry second ifAbsent: [ nil ].
					form2x := formSet asFormAtScale: 2.
					{
						('1x' -> entry third).
						('2x' -> form2x) } do: [ :scaleAndForm |
							| counts |
							counts := self whiteMatteHaloCountsOf: scaleAndForm value.
							(counts x > 0 or: [ counts y > 0 ]) ifTrue: [
									offending add: (String streamContents: [ :stream |
												 stream nextPutAll: entry first name.
												 stream nextPutAll: '>>#'.
												 stream nextPutAll: entry second asString.
												 stream nextPutAll: ' ['.
												 stream nextPutAll: scaleAndForm key.
												 stream nextPutAll: '] (opaqueMatte='.
												 stream print: counts x.
												 stream nextPutAll: ', semiMatte='.
												 stream print: counts y.
												 stream nextPut: $) ]) ] ] ] ].
	self assertEmpty: offending
]

{ #category : 'tests' }
OPIconsTest >> testAllProductionIconsHaveNoWhiteMattedMonochromeDarkIcon [

	| lightTheme darkTheme darkAdapter lightFormsByKey darkEntries offending |
	lightTheme := PharoLightTheme new.
	darkTheme := PharoDarkTheme new.
	darkAdapter := OPIconThemeAdapter forUITheme: darkTheme.
	lightFormsByKey := Dictionary new.
	OPIconThemeAdapter useUITheme: lightTheme during: [
			(self allProductionIconEntriesIn: lightTheme) do: [ :entry |
					| formSet |
					formSet := entry first formSetAt: entry second ifAbsent: [ nil ].
					lightFormsByKey at: entry first name -> entry second put: {
							entry third.
							(formSet asFormAtScale: 2) } ] ].
	offending := OrderedCollection new.
	darkEntries := self allProductionIconEntriesIn: darkTheme.
	OPIconThemeAdapter useUITheme: darkTheme during: [
			darkEntries do: [ :entry |
					| key lightPair darkFormSet darkPair |
					key := entry first name -> entry second.
					lightPair := lightFormsByKey at: key.
					darkFormSet := entry first formSetAt: entry second ifAbsent: [ nil ].
					darkPair := {
						            entry third.
						            (darkFormSet asFormAtScale: 2) }.
					#( #( '1x' 1 ) #( '2x' 2 ) ) do: [ :scaleSpec |
							| lightForm darkForm |
							lightForm := lightPair at: scaleSpec second.
							darkForm := darkPair at: scaleSpec second.
							((self isWhiteMattedMonochromeDarkForm: lightForm adapter: darkAdapter) and: [
								 (self pixelBitsOf: darkForm) = (self pixelBitsOf: lightForm) ]) ifTrue: [
									offending add: (String streamContents: [ :stream |
												 stream nextPutAll: entry first name.
												 stream nextPutAll: '>>#'.
												 stream nextPutAll: entry second asString.
												 stream nextPutAll: ' ['.
												 stream nextPutAll: scaleSpec first.
												 stream nextPut: $] ]) ] ] ] ].
	self assertEmpty: offending
]

{ #category : 'tests' }
OPIconsTest >> testAllProductionIconsProvideHiDpiFormSetsSizesAndScalingMappings [

	| formMapping existingSystemKey existingSystemValue lightTheme darkTheme lightEntries lightForms darkEntries |
	formMapping := ScalingCanvas classPool at: #FormMapping.
	existingSystemKey := Smalltalk ui icons iconNamed: #smallSave.
	existingSystemValue := formMapping at: existingSystemKey ifAbsent: [ nil ].
	lightTheme := PharoLightTheme new.
	darkTheme := PharoDarkTheme new.

	lightEntries := self allProductionIconEntriesIn: lightTheme.
	self denyEmpty: lightEntries.
	lightForms := OrderedCollection new.
	OPIconThemeAdapter useUITheme: lightTheme during: [
			lightEntries do: [ :entry |
					lightForms add: entry third.
					self assertProductionIconEntryHasValidHiDpiFormSet: entry formMapping: formMapping ].
			self assert: OPCoreIcons logo identicalTo: OPCoreIcons logoFormSet asForm ].

	OPIcons resetIcons.
	lightForms do: [ :eachForm |
			self
				deny: (formMapping includesKey: eachForm)
				description: 'OPIcons resetIcons must unregister every OpenPonk icon from ScalingCanvas FormMapping' ].
	existingSystemValue ifNotNil: [
		self assert: (formMapping at: existingSystemKey ifAbsent: [ nil ]) identicalTo: existingSystemValue ].

	darkEntries := self allProductionIconEntriesIn: darkTheme.
	self assert: darkEntries size equals: lightEntries size.
	OPIconThemeAdapter
		useUITheme: darkTheme
		during: [ darkEntries do: [ :entry | self assertProductionIconEntryHasValidHiDpiFormSet: entry formMapping: formMapping ] ]
]

{ #category : 'tests' }
OPIconsTest >> testAllProductionIconsReturnCachedIdenticalFormsPerTheme [

	| iconClasses uncached |
	iconClasses := (OPIcons allSubclasses reject: [ :eachClass | eachClass package name endsWith: '-Tests' ]) sorted: [ :first :second |
		               first name <= second name ].
	uncached := {
		            PharoLightTheme new.
		            PharoDarkTheme new.
		            DarkBlueTheme new } flatCollect: [ :uiTheme |
			            OPIconThemeAdapter useUITheme: uiTheme during: [
					            OPIcons resetIcons.
					            iconClasses flatCollect: [ :iconClass | self uncachedProductionIconsFor: iconClass in: uiTheme ] ] ].
	self assertEmpty: uncached
]

{ #category : 'tests' }
OPIconsTest >> testAllProductionMonochromeIconsAreReadableInDarkTheme [

	| lightTheme darkTheme darkAdapter lightEntries darkFormsByKey offending |
	lightTheme := PharoLightTheme new.
	darkTheme := PharoDarkTheme new.
	darkAdapter := OPIconThemeAdapter forUITheme: darkTheme.
	lightEntries := self allProductionIconEntriesIn: lightTheme.
	darkFormsByKey := Dictionary new.
	OPIconThemeAdapter useUITheme: darkTheme during: [
			(self allProductionIconEntriesIn: darkTheme) do: [ :entry |
					| formSet |
					formSet := entry first formSetAt: entry second ifAbsent: [ nil ].
					darkFormsByKey at: entry first name -> entry second put: {
							entry third.
							(formSet asFormAtScale: 2) } ] ].
	offending := OrderedCollection new.
	lightEntries do: [ :entry |
			| isMonochrome isMonochromeDark |
			isMonochrome := self isMonochromeForm: entry third.
			isMonochromeDark := darkAdapter isMonochromeDarkForm: entry third.
			(isMonochrome or: [ isMonochromeDark ]) ifTrue: [
					| threshold darkPair |
					threshold := isMonochromeDark
						             ifTrue: [ 0.65 ]
						             ifFalse: [ 0.45 ].
					darkPair := darkFormsByKey at: entry first name -> entry second.
					#( #( '1x' 1 ) #( '2x' 2 ) ) do: [ :scaleSpec |
							| luminance |
							luminance := self averageOpaqueLuminanceOf: (darkPair at: scaleSpec second).
							luminance <= threshold ifTrue: [
									offending add: (String streamContents: [ :stream |
												 stream nextPutAll: entry first name.
												 stream nextPutAll: '>>#'.
												 stream nextPutAll: entry second asString.
												 stream nextPutAll: ' ['.
												 stream nextPutAll: scaleSpec first.
												 stream nextPutAll: '] (darkLuminance='.
												 stream print: (luminance round: 2).
												 stream nextPutAll: ', expected>'.
												 stream print: threshold.
												 stream nextPut: $) ]) ] ] ] ].
	self assertEmpty: offending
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
OPIconsTest >> testConcurrentAlternateThemeLookupDoesNotThrashCacheOrEvictScalingMappings [

	| form1x form2x base641x base642x formMapping darkForm lightForm1 lightForm2 lightFormSet |
	form1x := (Form extent: 4 @ 4 depth: 32)
		          fillColor: Color black;
		          yourself.
	form2x := (Form extent: 8 @ 8 depth: 32)
		          fillColor: Color black;
		          yourself.
	base641x := self base64PngForForm: form1x.
	base642x := self base64PngForForm: form2x.
	formMapping := ScalingCanvas classPool at: #FormMapping.
	darkForm := nil.
	lightForm1 := nil.
	OPIcons resetIcons.

	[
		OPIconThemeAdapter useUITheme: PharoDarkTheme new during: [
				darkForm := OPStubRawIcons iconAt: #stubConcurrentIcon fromContents: base641x contents2x: base642x.
				self assert: (formMapping includesKey: darkForm) description: 'Dark 1x icon must be registered in ScalingCanvas FormMapping' ].

		OPIconThemeAdapter useUITheme: PharoLightTheme new during: [
				lightForm1 := OPStubRawIcons iconAt: #stubConcurrentIcon fromContents: base641x contents2x: base642x.
				self
					assert: (formMapping includesKey: darkForm)
					description: 'Alternate process-local theme lookup must not evict live dark ScalingCanvas FormMapping'.
				self
					assert: (formMapping includesKey: lightForm1)
					description: 'Light 1x icon must be registered in ScalingCanvas FormMapping'.

				[
					OPIconThemeAdapter useUITheme: PharoDarkTheme new during: [
							OPStubRawIcons formSetAt: #smallOk ifAbsent: [ nil ].
							OPCoreIcons opDiagramIcon ] ] forkAt: Processor activePriority.
				Processor yield.

				lightForm2 := OPStubRawIcons iconAt: #stubConcurrentIcon fromContents: base641x contents2x: base642x.
				lightFormSet := OPStubRawIcons formSetAt: #stubConcurrentIcon ifAbsent: [ nil ].
				self assert: lightForm2 identicalTo: lightForm1.
				self assert: lightFormSet class identicalTo: FormSet.
				self assert: lightFormSet asForm identicalTo: lightForm1 ].

		OPDiagramTheme announceThemeChanged.
		self
			deny: (formMapping includesKey: darkForm)
			description: 'Theme change must unregister dark icon from ScalingCanvas FormMapping'.
		self
			deny: (formMapping includesKey: lightForm1)
			description: 'Theme change must unregister light icon from ScalingCanvas FormMapping' ] ensure: [ OPIcons resetIcons ]
]

{ #category : 'tests' }
OPIconsTest >> testDarkColoredAdaptationEliminatesNearBlackNoiseAndModeratesSaturation [

	| noisyForm adaptedForm adapter bits bluePixel blueColor |
	noisyForm := Form extent: 4 @ 1 depth: 32.
	noisyForm unhibernate.
	"Pure black, JPEG-like near-black noise (0,0,2) and (7,6,2), and OpenPonk blue #0063A8"
	noisyForm bits
		at: 1 put: 16rFF000000;
		at: 2 put: 16rFF000002;
		at: 3 put: 16rFF070602;
		at: 4 put: 16rFF0063A8.

	adapter := OPIconThemeAdapter forUITheme: PharoDarkTheme new.
	adaptedForm := adapter adaptDarkColoredForm: noisyForm.
	adaptedForm unhibernate.
	bits := adaptedForm bits.

	1 to: 3 do: [ :index |
			| pixel color chroma |
			pixel := bits at: index.
			color := Color
				         r: ((pixel bitShift: -16) bitAnd: 255) / 255.0
				         g: ((pixel bitShift: -8) bitAnd: 255) / 255.0
				         b: (pixel bitAnd: 255) / 255.0.
			chroma := (color red max: (color green max: color blue)) - (color red min: (color green min: color blue)).
			self
				assert: chroma < 0.02
				description: 'Near-black pixel with tiny RGB noise must adapt as neutral gray, not a saturated color'.
			self
				assert: (color lightness between: 0.80 and: 0.90)
				description: 'Neutral black must map to soft off-white (not blinding #FFFFFF)' ].

	"Blue #0063A8 must preserve hue (~205) with moderated saturation (<= 0.66) and readable lightness"
	bluePixel := bits at: 4.
	blueColor := Color
		             r: ((bluePixel bitShift: -16) bitAnd: 255) / 255.0
		             g: ((bluePixel bitShift: -8) bitAnd: 255) / 255.0
		             b: (bluePixel bitAnd: 255) / 255.0.
	self assert: blueColor hue closeTo: 205 precision: 6.
	self assert: blueColor hslSaturation <= 0.66 description: 'Dark-adapted blue must moderate saturation to avoid neon glow'.
	self assert: (blueColor lightness between: 0.50 and: 0.62) description: 'Dark-adapted blue must have balanced readable lightness'
]

{ #category : 'tests' }
OPIconsTest >> testDarkColoredAndExplicitDarkHiDpiFormSets [

	| colored1x colored2x coloredBase641x coloredBase642x lightBrand1x lightBrand2x darkBrand1x darkBrand2x lightBrandBase641x lightBrandBase642x darkBrandBase641x darkBrandBase642x formMapping darkColoredFormSet lightBrandForm1x lightBrandFormSet darkBrandForm1x darkBrandFormSet targetCanvas scalingCanvas |
	colored1x := (Form extent: 4 @ 4 depth: 32)
		             fillColor: (Color fromHexString: '0063A8');
		             yourself.
	colored2x := (Form extent: 8 @ 8 depth: 32)
		             fillColor: (Color fromHexString: '0063A8');
		             yourself.
	coloredBase641x := self base64PngForForm: colored1x.
	coloredBase642x := self base64PngForForm: colored2x.

	lightBrand1x := (Form extent: 4 @ 4 depth: 32)
		                fillColor: Color red;
		                yourself.
	lightBrand2x := (Form extent: 8 @ 8 depth: 32)
		                fillColor: Color blue;
		                yourself.
	darkBrand1x := (Form extent: 4 @ 4 depth: 32)
		               fillColor: Color green;
		               yourself.
	darkBrand2x := (Form extent: 8 @ 8 depth: 32)
		               fillColor: Color yellow;
		               yourself.
	lightBrandBase641x := self base64PngForForm: lightBrand1x.
	lightBrandBase642x := self base64PngForForm: lightBrand2x.
	darkBrandBase641x := self base64PngForForm: darkBrand1x.
	darkBrandBase642x := self base64PngForForm: darkBrand2x.
	formMapping := ScalingCanvas classPool at: #FormMapping.
	lightBrandForm1x := nil.

	OPIconThemeAdapter useUITheme: PharoDarkTheme new during: [
			OPStubRawIcons resetIcons.
			darkColoredFormSet := OPStubRawIcons
				                      darkColoredIconFormSetAt: #stubDarkColored
				                      fromContents: coloredBase641x
				                      contents2x: coloredBase642x.
			self
				assert: (OPStubRawIcons darkColoredIconAt: #stubDarkColored fromContents: coloredBase641x contents2x: coloredBase642x)
				identicalTo: darkColoredFormSet asForm.
			self assert: (formMapping at: darkColoredFormSet asForm ifAbsent: [ nil ]) identicalTo: (darkColoredFormSet asFormAtScale: 2).
			self
				assert: (self averageOpaqueLuminanceOf: darkColoredFormSet asForm) > 0.40
				description: '1x dark-colored icon must be brightened in dark mode'.
			self
				assert: (self averageOpaqueLuminanceOf: (darkColoredFormSet asFormAtScale: 2)) > 0.40
				description: '2x dark-colored icon must be brightened in dark mode' ].

	OPIconThemeAdapter useUITheme: PharoLightTheme new during: [
			lightBrandForm1x := OPStubRawIcons
				                    iconAt: #stubExplicitBrand
				                    fromContents: lightBrandBase641x
				                    contents2x: lightBrandBase642x
				                    darkContents: darkBrandBase641x
				                    darkContents2x: darkBrandBase642x.
			lightBrandFormSet := OPStubRawIcons formSetAt: #stubExplicitBrand ifAbsent: [ nil ].
			self assert: lightBrandForm1x identicalTo: lightBrandFormSet asForm.
			self assert: (lightBrandForm1x colorAt: 1 @ 1) equals: Color red.
			self assert: ((lightBrandFormSet asFormAtScale: 2) colorAt: 1 @ 1) equals: Color blue.
			self assert: (formMapping at: lightBrandForm1x ifAbsent: [ nil ]) identicalTo: (lightBrandFormSet asFormAtScale: 2).

			targetCanvas := FormCanvas extent: 8 @ 8 depth: 32.
			scalingCanvas := ScalingCanvas formCanvas: targetCanvas scale: 2.
			scalingCanvas
				image: lightBrandForm1x
				at: 0 @ 0
				sourceRect: lightBrandForm1x boundingBox
				rule: Form over.
			self assert: (targetCanvas form colorAt: 2 @ 2) equals: Color blue ].

	OPIconThemeAdapter useUITheme: PharoDarkTheme new during: [
			darkBrandForm1x := OPStubRawIcons
				                   iconAt: #stubExplicitBrand
				                   fromContents: lightBrandBase641x
				                   contents2x: lightBrandBase642x
				                   darkContents: darkBrandBase641x
				                   darkContents2x: darkBrandBase642x.
			darkBrandFormSet := OPStubRawIcons formSetAt: #stubExplicitBrand ifAbsent: [ nil ].
			self assert: darkBrandForm1x identicalTo: darkBrandFormSet asForm.
			self assert: (darkBrandForm1x colorAt: 1 @ 1) equals: Color green.
			self assert: ((darkBrandFormSet asFormAtScale: 2) colorAt: 1 @ 1) equals: Color yellow.
			self assert: (formMapping at: darkBrandForm1x ifAbsent: [ nil ]) identicalTo: (darkBrandFormSet asFormAtScale: 2) ].

	OPDiagramTheme announceThemeChanged.
	self
		deny: (formMapping includesKey: lightBrandForm1x)
		description: 'Light brand override key must be unregistered after OPThemeChanged'.
	self
		deny: (formMapping includesKey: darkBrandForm1x)
		description: 'Dark brand override key must be unregistered after OPThemeChanged'
]

{ #category : 'tests' }
OPIconsTest >> testDarkModeAdaptsMonochromeAndDarkColoredIconsPreservingAlphaAndColoredIcons [

	| lightMonochromeForms lightDarkColoredForms lightZoomBits lightZoomInBits |
	lightMonochromeForms := Dictionary new.
	lightDarkColoredForms := Dictionary new.
	lightZoomBits := nil.
	lightZoomInBits := nil.
	OPIconThemeAdapter useUITheme: PharoLightTheme new during: [
			#( #opConnectionIcon #opDiagramIcon #opHideLabelsIcon #opHideSomeLabelsIcon #opSelectIcon #opShowLabelsIcon ) do: [ :selector |
				lightMonochromeForms at: selector put: (OPCoreIcons perform: selector) ].
			#( #openponkIcon #opCheckAllIcon #logo ) do: [ :selector |
				lightDarkColoredForms at: selector put: (OPCoreIcons perform: selector) ].
			lightZoomBits := self pixelBitsOf: OPCoreIcons opZoomIcon.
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

					self assert: (self pixelBitsOf: OPCoreIcons opZoomIcon) equals: lightZoomBits.
					self assert: (self pixelBitsOf: OPIdeaGraphIcons zoomInIcon) equals: lightZoomInBits ] ]
]

{ #category : 'tests' }
OPIconsTest >> testDarkOpenPonkLogoAndIconHaveNoNeonSaturationAndCleanSourceAlpha [

	| lightLogo darkLogo darkIcon maxLightAlpha |
	OPIconThemeAdapter useUITheme: PharoLightTheme new during: [
			OPIcons resetIcons.
			lightLogo := (OPCoreIcons logo asFormOfDepth: 32) deepCopy.
			lightLogo unhibernate ].
	maxLightAlpha := 0.
	lightLogo bits do: [ :pixel | maxLightAlpha := maxLightAlpha max: (pixel bitShift: -24) ].
	self assert: maxLightAlpha equals: 255.

	OPIconThemeAdapter useUITheme: PharoDarkTheme new during: [
			OPIcons resetIcons.
			darkLogo := (OPCoreIcons logo asFormOfDepth: 32) deepCopy.
			darkLogo unhibernate.
			darkIcon := (OPCoreIcons openponkIcon asFormOfDepth: 32) deepCopy.
			darkIcon unhibernate ].

	{
		darkLogo.
		darkIcon } do: [ :eachForm |
			eachForm bits do: [ :pixel |
					(pixel bitShift: -24) > 16 ifTrue: [
							| color |
							color := Color
								         r: ((pixel bitShift: -16) bitAnd: 255) / 255.0
								         g: ((pixel bitShift: -8) bitAnd: 255) / 255.0
								         b: (pixel bitAnd: 255) / 255.0.
							self
								assert: color hslSaturation <= 0.68
								description: 'Adapted dark logo/icon must not contain garish neon-saturated pixels'.
							self assert: color lightness <= 0.90 description: 'Adapted dark logo/icon must not use harsh pure #FFFFFF' ] ] ]
]

{ #category : 'tests' }
OPIconsTest >> testFormSetLookupAdaptsRawSubclassAndLogoFormSetMatchesLogo [

	| rawFormSet logoFormSet |
	OPIconThemeAdapter useUITheme: PharoDarkTheme new during: [
			OPStubRawIcons resetIcons.
			rawFormSet := OPStubRawIcons formSetAt: #stubRawBlackIcon ifAbsent: [ nil ].
			self assert: rawFormSet class identicalTo: FormSet.
			self
				assert: (self averageOpaqueLuminanceOf: rawFormSet asForm) > 0.65
				description: 'Unmigrated raw OPIcons subclass formSet lookup must adapt for dark theme'.
			self assert: (OPStubRawIcons at: #stubRawBlackIcon ifAbsent: [ nil ]) identicalTo: rawFormSet asForm ].

	OPIcons resetIcons.
	logoFormSet := OPCoreIcons logoFormSet.
	self assert: logoFormSet class identicalTo: FormSet.
	self assert: OPCoreIcons logo identicalTo: logoFormSet asForm.
	self assert: (OPCoreIcons formSetAt: #logo ifAbsent: [ nil ]) identicalTo: logoFormSet
]

{ #category : 'tests' }
OPIconsTest >> testHiDpiFormSetCachingAndScalingCanvasRegistration [

	| light1x light2x base641x base642x formMapping existingSystemKey existingSystemValue lightFormSet lightForm1x lightForm2x targetCanvas scalingCanvas darkFormSet darkForm1x darkForm2x |
	light1x := (Form extent: 4 @ 4 depth: 32)
		           fillColor: Color black;
		           yourself.
	light2x := (Form extent: 8 @ 8 depth: 32)
		           fillColor: Color black;
		           yourself.
	base641x := self base64PngForForm: light1x.
	base642x := self base64PngForForm: light2x.
	formMapping := ScalingCanvas classPool at: #FormMapping.
	existingSystemKey := Smalltalk ui icons iconNamed: #smallSave.
	existingSystemValue := formMapping at: existingSystemKey ifAbsent: [ nil ].
	lightForm1x := nil.
	darkForm1x := nil.

	OPIconThemeAdapter useUITheme: PharoLightTheme new during: [
			OPStubRawIcons resetIcons.
			lightFormSet := OPStubRawIcons iconFormSetAt: #stubHiDpiIcon fromContents: base641x contents2x: base642x.
			self assert: lightFormSet class identicalTo: FormSet.
			self assert: lightFormSet extent equals: 4 @ 4.
			self assert: lightFormSet depth equals: 32.
			self assertCollection: (lightFormSet forms collect: #extent) hasSameElements: {
					(4 @ 4).
					(8 @ 8) }.

			lightForm1x := OPStubRawIcons iconAt: #stubHiDpiIcon fromContents: base641x contents2x: base642x.
			lightForm2x := lightFormSet asFormAtScale: 2.
			self assert: lightForm1x identicalTo: lightFormSet asForm.
			self assert: (OPStubRawIcons formSetAt: #stubHiDpiIcon ifAbsent: [ nil ]) identicalTo: lightFormSet.
			self assert: (OPStubRawIcons formSetAt: #stubHiDpiIcon ifPresent: [ :each | each ]) identicalTo: lightFormSet.
			self assert: (OPStubRawIcons formSetAt: #missingHiDpiIcon ifAbsent: [ #missing ]) equals: #missing.
			self assert: (OPStubRawIcons formSetAt: #missingHiDpiIcon ifPresent: [ :each | each ]) identicalTo: nil.
			self assert: (formMapping at: lightForm1x ifAbsent: [ nil ]) identicalTo: lightForm2x.

			targetCanvas := FormCanvas extent: 16 @ 16 depth: 32.
			scalingCanvas := ScalingCanvas formCanvas: targetCanvas scale: 2.
			self assert: (scalingCanvas scaledFormForFormSet: (FormSet form: lightForm1x)) identicalTo: lightForm2x ].

	OPIconThemeAdapter useUITheme: PharoDarkTheme new during: [
			darkFormSet := OPStubRawIcons iconFormSetAt: #stubHiDpiIcon fromContents: base641x contents2x: base642x.
			darkForm1x := darkFormSet asForm.
			darkForm2x := darkFormSet asFormAtScale: 2.
			self
				assert: (formMapping includesKey: lightForm1x)
				description: 'Process-local theme override must preserve other theme entries in ScalingCanvas FormMapping until reset'.
			self assert: (formMapping at: darkForm1x ifAbsent: [ nil ]) identicalTo: darkForm2x.
			self
				assert: (self averageOpaqueLuminanceOf: darkForm1x) > 0.65
				description: '1x monochrome form must be adapted for dark theme'.
			self
				assert: (self averageOpaqueLuminanceOf: darkForm2x) > 0.65
				description: '2x monochrome form must be adapted for dark theme' ].

	"Unregistering must remain idempotent even if external code already removed the FormMapping entry"
	formMapping removeKey: darkForm1x.
	OPStubRawIcons resetIcons.
	self
		deny: (formMapping includesKey: lightForm1x)
		description: 'resetIcons must unregister tracked light forms from ScalingCanvas FormMapping'.
	self
		deny: (formMapping includesKey: darkForm1x)
		description: 'resetIcons must unregister tracked forms from ScalingCanvas FormMapping'.
	existingSystemValue ifNotNil: [
		self assert: (formMapping at: existingSystemKey ifAbsent: [ nil ]) identicalTo: existingSystemValue ]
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
OPIconsTest >> testPropertiesIconHasNoWhiteBevelAndIsReadableInDarkTheme [

	| lightIcon darkIcon |
	lightIcon := nil.
	darkIcon := nil.
	OPIconThemeAdapter useUITheme: PharoLightTheme new during: [
			OPIcons resetIcons.
			lightIcon := OPIdeaActionsIcons propertiesIcon ].
	self assert: (self whiteMatteHaloCountsOf: lightIcon) equals: 0 @ 0.
	OPIconThemeAdapter useUITheme: PharoDarkTheme new during: [
			OPIcons resetIcons.
			darkIcon := OPIdeaActionsIcons propertiesIcon ].
	self
		assert: (self averageOpaqueLuminanceOf: darkIcon) > 0.50
		description: 'OPIdeaActionsIcons>>#propertiesIcon must remain clearly readable in dark theme'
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

{ #category : 'helpers' }
OPIconsTest >> uncachedProductionIconsFor: anIconClass in: aUITheme [

	| receiver selectors |
	selectors := anIconClass iconSelectors asArray sorted.
	selectors isEmpty
		ifTrue: [
				(anIconClass class includesSelector: #current) ifFalse: [ ^ #(  ) ].
				receiver := anIconClass current.
				selectors := self instanceSideIconSelectorsFor: anIconClass ]
		ifFalse: [ receiver := anIconClass ].
	^ selectors select: [ :selector | self isSelectorUncached: selector on: receiver ] thenCollect: [ :selector |
			  String streamContents: [ :stream |
					  stream nextPutAll: aUITheme class name.
					  stream nextPutAll: ': '.
					  stream nextPutAll: anIconClass name.
					  stream nextPutAll: '>>#'.
					  stream nextPutAll: selector asString ] ]
]

{ #category : 'helpers' }
OPIconsTest >> whiteMatteHaloCountsOf: aForm [

	| form32 width height bits opaqueMatte semiMatte |
	form32 := (aForm asFormOfDepth: 32) deepCopy.
	form32 unhibernate.
	width := form32 width.
	height := form32 height.
	bits := form32 bits.
	opaqueMatte := 0.
	semiMatte := 0.
	0 to: height - 1 do: [ :row |
			0 to: width - 1 do: [ :column |
					| pixel point |
					pixel := bits at: row * width + column + 1.
					point := column @ row.
					((pixel bitShift: -24) > 16 and: [ self isExteriorTransparentNeighborAt: point in: form32 ]) ifTrue: [
							(self isOpaqueWhiteMattePixel: pixel at: point in: form32) ifTrue: [ opaqueMatte := opaqueMatte + 1 ].
							(self isSemiWhiteMattePixel: pixel at: point in: form32) ifTrue: [ semiMatte := semiMatte + 1 ] ] ] ].
	^ opaqueMatte @ semiMatte
]
