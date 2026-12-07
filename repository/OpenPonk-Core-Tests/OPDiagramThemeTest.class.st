"
Unit tests verifying luminance-based theme detection, theme settings and change announcements, scoped theme overrides, semantic color roles, and WCAG-compliant HSL color adaptation.
"
Class {
	#name : 'OPDiagramThemeTest',
	#superclass : 'TestCase',
	#instVars : [
		'originalAlwaysUseLightCanvas',
		'originalAlwaysExportLightTheme'
	],
	#category : 'OpenPonk-Core-Tests-Theme',
	#package : 'OpenPonk-Core-Tests',
	#tag : 'Theme'
}

{ #category : 'helpers' }
OPDiagramThemeTest >> assertContrastAtLeast: minimumRatio between: firstColor and: secondColor in: aTheme [

	| ratio |
	ratio := aTheme contrastRatioBetween: firstColor and: secondColor.
	self assert: ratio >= minimumRatio description: (String streamContents: [ :stream |
				 stream << 'Expected contrast ratio >= '.
				 stream print: minimumRatio.
				 stream << ', got '.
				 stream print: (ratio roundTo: 0.01) ])
]

{ #category : 'helpers' }
OPDiagramThemeTest >> assertHueOf: adaptedColor matches: originalColor [

	| difference angularDistance |
	difference := (adaptedColor hue - originalColor hue) abs.
	angularDistance := difference min: 360.0 - difference.
	self assert: angularDistance <= 2.0 description: 'Adapted color should preserve original hue within 2 degrees'
]

{ #category : 'running' }
OPDiagramThemeTest >> setUp [

	super setUp.
	originalAlwaysUseLightCanvas := OPDiagramTheme alwaysUseLightCanvas.
	originalAlwaysExportLightTheme := OPDiagramTheme alwaysExportLightTheme
]

{ #category : 'running' }
OPDiagramThemeTest >> tearDown [

	OPDiagramTheme announcer unsubscribe: self.
	originalAlwaysUseLightCanvas ifNotNil: [ :value | OPDiagramTheme alwaysUseLightCanvas: value ].
	originalAlwaysExportLightTheme ifNotNil: [ :value | OPDiagramTheme alwaysExportLightTheme: value ].
	super tearDown
]

{ #category : 'tests' }
OPDiagramThemeTest >> testAdaptColorsInLightThemeReturnsOriginalColor [

	| lightTheme samples |
	lightTheme := OPDiagramTheme light.
	samples := {
		           Color white.
		           Color black.
		           Color paleYellow.
		           Color transparent.
		           (Color red alpha: 0.5) }.
	samples do: [ :eachColor |
			self assert: (lightTheme adaptFillColor: eachColor) equals: eachColor.
			self assert: (lightTheme adaptStrokeColor: eachColor) equals: eachColor.
			self assert: (lightTheme adaptFontColor: eachColor) equals: eachColor ]
]

{ #category : 'tests' }
OPDiagramThemeTest >> testAdaptFillColorInDarkThemePreservesHueAlphaAndMeetsWCAGContrast [

	| darkTheme darkBlueTheme chromaticSamples achromaticSamples originalTranslucent translucent |
	darkTheme := OPDiagramTheme dark.
	darkBlueTheme := OPDiagramTheme forUITheme: DarkBlueTheme new.

	self assert: (darkTheme adaptFillColor: Color transparent) equals: Color transparent.
	self assert: (darkTheme adaptFillColor: Color white) equals: darkTheme surfaceColor.
	self assert: (darkBlueTheme adaptFillColor: Color white) equals: darkBlueTheme surfaceColor.

	originalTranslucent := Color paleBlue alpha: 0.5.
	translucent := darkTheme adaptFillColor: originalTranslucent.
	self assert: translucent alpha equals: originalTranslucent alpha.

	achromaticSamples := {
		                     (Color fromHexString: 'F2F2F2').
		                     Color veryVeryLightGray.
		                     Color gray.
		                     Color darkGray.
		                     Color black }.
	achromaticSamples do: [ :eachColor |
			| adapted |
			adapted := darkTheme adaptFillColor: eachColor.
			self assert: adapted hslSaturation <= 0.02 description: 'Achromatic fill should remain achromatic in dark theme'.
			self
				assertContrastAtLeast: 4.5
				between: darkTheme textColor
				and: adapted
				in: darkTheme ].

	chromaticSamples := {
		                    Color paleGreen.
		                    (Color fromHexString: 'D6FCEB').
		                    Color paleYellow.
		                    Color paleOrange.
		                    Color paleBlue.
		                    Color paleMagenta.
		                    Color paleRed.
		                    (Color fromHexString: 'DCE5EC').
		                    (Color fromHexString: 'BCE2FE').
		                    (Color fromHexString: 'FDD2D2').
		                    Color yellow.
		                    Color blue.
		                    Color red.
		                    (Color fromHexString: '102030') }.
	{
		darkTheme.
		darkBlueTheme } do: [ :theme |
			chromaticSamples do: [ :eachColor |
					| adapted |
					adapted := theme adaptFillColor: eachColor.
					self assertHueOf: adapted matches: eachColor.
					self
						assertContrastAtLeast: 4.5
						between: theme textColor
						and: adapted
						in: theme ] ]
]

{ #category : 'tests' }
OPDiagramThemeTest >> testAdaptFontColorInDarkThemeMeetsContrastAndPreservesHueAndAlpha [

	| darkTheme originalTranslucent translucent |
	darkTheme := OPDiagramTheme dark.

	self assert: (darkTheme adaptFontColor: Color transparent) equals: Color transparent.
	self assert: (darkTheme adaptFontColor: Color black) equals: darkTheme textColor.

	originalTranslucent := Color black alpha: 0.6.
	translucent := darkTheme adaptFontColor: originalTranslucent.
	self assert: translucent alpha equals: originalTranslucent alpha.

	{
		Color darkGray.
		Color gray.
		Color lightGray.
		Color white } do: [ :eachColor |
			| adapted |
			adapted := darkTheme adaptFontColor: eachColor.
			self
				assertContrastAtLeast: 4.5
				between: adapted
				and: darkTheme surfaceColor
				in: darkTheme ].

	{
		Color blue.
		Color red.
		Color green.
		(Color fromHexString: '332266') } do: [ :eachColor |
			| adapted |
			adapted := darkTheme adaptFontColor: eachColor.
			self assertHueOf: adapted matches: eachColor.
			self
				assertContrastAtLeast: 4.5
				between: adapted
				and: darkTheme surfaceColor
				in: darkTheme ]
]

{ #category : 'tests' }
OPDiagramThemeTest >> testAdaptStrokeColorInDarkThemeMeetsContrastAndPreservesHueAndAlpha [

	| darkTheme originalTranslucent translucent |
	darkTheme := OPDiagramTheme dark.

	self assert: (darkTheme adaptStrokeColor: Color transparent) equals: Color transparent.
	self assert: (darkTheme adaptStrokeColor: Color black) equals: darkTheme inkColor.

	originalTranslucent := Color blue alpha: 0.5.
	translucent := darkTheme adaptStrokeColor: originalTranslucent.
	self assert: translucent alpha equals: originalTranslucent alpha.

	{
		Color darkGray.
		Color gray.
		Color lightGray.
		Color white } do: [ :eachColor |
			| adapted |
			adapted := darkTheme adaptStrokeColor: eachColor.
			self
				assertContrastAtLeast: 4.5
				between: adapted
				and: darkTheme canvasColor
				in: darkTheme ].

	{
		Color blue.
		Color red.
		Color green.
		Color yellow.
		(Color fromHexString: '1A2B5C') } do: [ :eachColor |
			| adapted |
			adapted := darkTheme adaptStrokeColor: eachColor.
			self assertHueOf: adapted matches: eachColor.
			self
				assertContrastAtLeast: 4.5
				between: adapted
				and: darkTheme canvasColor
				in: darkTheme ]
]

{ #category : 'tests' }
OPDiagramThemeTest >> testAlwaysExportLightThemeDefaultsToTrueAndDoesNotAnnounce [

	| receivedAnnouncements |
	receivedAnnouncements := OrderedCollection new.
	OPDiagramTheme announcer when: OPThemeChanged do: [ :announcement | receivedAnnouncements add: announcement ] for: self.

	OPDiagramTheme instVarNamed: #alwaysExportLightTheme put: nil.
	self assert: OPDiagramTheme alwaysExportLightTheme description: 'alwaysExportLightTheme should default to true when unset'.

	OPDiagramTheme alwaysExportLightTheme: false.
	self deny: OPDiagramTheme alwaysExportLightTheme description: 'alwaysExportLightTheme should become false'.
	self assertEmpty: receivedAnnouncements.

	OPDiagramTheme alwaysExportLightTheme: true.
	self assert: OPDiagramTheme alwaysExportLightTheme description: 'alwaysExportLightTheme should become true'.
	self assertEmpty: receivedAnnouncements
]

{ #category : 'tests' }
OPDiagramThemeTest >> testAlwaysUseLightCanvasForcesLightAndAnnouncesOnChange [

	| receivedAnnouncements |
	receivedAnnouncements := OrderedCollection new.
	OPDiagramTheme announcer when: OPThemeChanged do: [ :announcement | receivedAnnouncements add: announcement ] for: self.

	OPDiagramTheme instVarNamed: #alwaysUseLightCanvas put: nil.
	self deny: OPDiagramTheme alwaysUseLightCanvas description: 'alwaysUseLightCanvas should default to false when unset'.

	OPDiagramTheme alwaysUseLightCanvas: true.
	self assert: OPDiagramTheme alwaysUseLightCanvas description: 'alwaysUseLightCanvas should become true'.
	self assert: OPDiagramTheme current isLight description: 'current must be light when alwaysUseLightCanvas is true'.
	self assert: receivedAnnouncements size equals: 1.
	self assert: receivedAnnouncements first theme equals: OPDiagramTheme light.

	OPDiagramTheme alwaysUseLightCanvas: true.
	self assert: receivedAnnouncements size equals: 1.

	OPDiagramTheme alwaysUseLightCanvas: false.
	self deny: OPDiagramTheme alwaysUseLightCanvas description: 'alwaysUseLightCanvas should become false'.
	self assert: receivedAnnouncements size equals: 2.
	self assert: OPDiagramTheme current equals: (OPDiagramTheme forUITheme: Smalltalk ui theme)
]

{ #category : 'tests' }
OPDiagramThemeTest >> testAnnouncerLazilyInitializesWhenUnset [

	| originalAnnouncer createdAnnouncer |
	originalAnnouncer := OPDiagramTheme announcer.
	[
		OPDiagramTheme instVarNamed: #announcer put: nil.
		createdAnnouncer := OPDiagramTheme announcer.
		self assert: createdAnnouncer class identicalTo: Announcer.
		self assert: OPDiagramTheme announcer identicalTo: createdAnnouncer ] ensure: [
		OPDiagramTheme instVarNamed: #announcer put: originalAnnouncer ]
]

{ #category : 'tests' }
OPDiagramThemeTest >> testContrastRatioMatchesWCAGExtremes [

	| theme |
	theme := OPDiagramTheme dark.
	self assert: (theme contrastRatioBetween: Color white and: Color black) closeTo: 21.0.
	self assert: (theme contrastRatioBetween: Color black and: Color white) closeTo: 21.0.
	self assert: (theme contrastRatioBetween: Color white and: Color white) closeTo: 1.0.
	self assert: (theme contrastRatioBetween: Color black and: Color black) closeTo: 1.0
]

{ #category : 'tests' }
OPDiagramThemeTest >> testDiagramSettingsRegisteredUnderOpenPonk [

	| method pragma builder lightCanvasNode exportLightNode |
	self assert: (OPDiagramTheme class includesSelector: #settingsOn:) description: 'OPDiagramTheme class must define #settingsOn:'.
	method := OPDiagramTheme class >> #settingsOn:.
	pragma := method pragmaAt: #systemsettings.
	self assert: pragma selector equals: #systemsettings.

	builder := SettingTreeBuilder new.
	OPDiagramTheme settingsOn: builder.
	self assert: builder nodeList size equals: 2.

	lightCanvasNode := builder nodeList detect: [ :each | each item name = #alwaysUseLightCanvas ].
	self assert: lightCanvasNode parentName equals: #openponk.
	self assert: lightCanvasNode item target identicalTo: OPDiagramTheme.
	self deny: lightCanvasNode item default description: 'alwaysUseLightCanvas setting default must be false'.

	exportLightNode := builder nodeList detect: [ :each | each item name = #alwaysExportLightTheme ].
	self assert: exportLightNode parentName equals: #openponk.
	self assert: exportLightNode item target identicalTo: OPDiagramTheme.
	self assert: exportLightNode item default description: 'alwaysExportLightTheme setting default must be true'
]

{ #category : 'tests' }
OPDiagramThemeTest >> testForUIThemeReturnsMatchingThemeAndDerivesDarkCanvas [

	| lightTheme darkTheme darkBlueTheme brightDarkTheme blackDarkTheme pharoDarkTheme pharoDarkBlueTheme |
	lightTheme := OPDiagramTheme forUITheme: PharoLightTheme new.
	self assert: lightTheme isLight description: 'PharoLightTheme should produce a light diagram theme'.
	self deny: lightTheme isDark description: 'Light diagram theme must not report isDark'.
	self assert: lightTheme canvasColor equals: Color white.
	self assert: lightTheme equals: OPDiagramTheme light.

	pharoDarkTheme := PharoDarkTheme new.
	darkTheme := OPDiagramTheme forUITheme: pharoDarkTheme.
	self assert: darkTheme isDark description: 'PharoDarkTheme should produce a dark diagram theme'.
	self deny: darkTheme isLight description: 'Dark diagram theme must not report isLight'.
	self assert: darkTheme canvasColor equals: pharoDarkTheme backgroundColor.

	pharoDarkBlueTheme := DarkBlueTheme new.
	darkBlueTheme := OPDiagramTheme forUITheme: pharoDarkBlueTheme.
	self assert: darkBlueTheme isDark description: 'DarkBlueTheme should produce a dark diagram theme'.
	self assert: darkBlueTheme canvasColor equals: pharoDarkBlueTheme backgroundColor.
	self deny: darkBlueTheme surfaceColor equals: darkBlueTheme canvasColor.
	self assertHueOf: darkBlueTheme surfaceColor matches: darkBlueTheme canvasColor.
	self
		assert: darkBlueTheme secondarySurfaceColor lightness > darkBlueTheme surfaceColor lightness
		description: 'Dark secondary surface should be slightly lighter than primary surface'.

	brightDarkTheme := OPDiagramTheme forUITheme: (OPStubUITheme backgroundColor: (Color gray: 0.4)).
	self assert: brightDarkTheme isDark description: 'Mid-dark custom theme should produce dark diagram theme'.
	self
		assert: brightDarkTheme canvasColor lightness <= 0.181
		description: 'Derived dark canvas lightness must be clamped at most 0.18 to preserve contrast'.

	blackDarkTheme := OPDiagramTheme forUITheme: (OPStubUITheme backgroundColor: Color black).
	self assert: blackDarkTheme isDark description: 'Pure-black custom theme should produce dark diagram theme'.
	self
		assert: blackDarkTheme canvasColor lightness >= 0.079
		description: 'Derived dark canvas lightness must be clamped at least 0.08'
]

{ #category : 'tests' }
OPDiagramThemeTest >> testInitializeSubscribesIdempotentlyToUIThemeChanged [

	| receivedCount |
	OPDiagramTheme initialize.
	OPDiagramTheme initialize.
	self assert: OPRSTheme current equals: OPDiagramTheme current.
	receivedCount := 0.
	OPDiagramTheme announcer when: OPThemeChanged do: [ :announcement | receivedCount := receivedCount + 1 ] for: self.

	OPDiagramTheme codeSupportAnnouncer announce: UIThemeChanged new.

	self assert: receivedCount equals: 1
]

{ #category : 'tests' }
OPDiagramThemeTest >> testIsDarkUIThemeDetectsByLuminance [

	self deny: (OPDiagramTheme isDarkUITheme: PharoLightTheme new) description: 'PharoLightTheme must be detected as light'.
	self assert: (OPDiagramTheme isDarkUITheme: PharoDarkTheme new) description: 'PharoDarkTheme must be detected as dark'.
	self assert: (OPDiagramTheme isDarkUITheme: DarkBlueTheme new) description: 'DarkBlueTheme must be detected as dark'.
	self
		assert: (OPDiagramTheme isDarkUITheme: (OPStubUITheme backgroundColor: (Color gray: 0.49)))
		description: 'Custom UI theme with background luminance < 0.5 must be detected as dark'.
	self
		deny: (OPDiagramTheme isDarkUITheme: (OPStubUITheme backgroundColor: (Color gray: 0.5)))
		description: 'Custom UI theme with background luminance = 0.5 must be detected as light'.
	self
		deny: (OPDiagramTheme isDarkUITheme: (OPStubUITheme backgroundColor: (Color gray: 0.85)))
		description: 'Custom UI theme with light background must be detected as light'
]

{ #category : 'tests' }
OPDiagramThemeTest >> testSemanticColorRolesLightAndDark [

	| lightTheme |
	lightTheme := OPDiagramTheme light.
	self assert: lightTheme canvasColor equals: Color white.
	self assert: lightTheme surfaceColor equals: Color white.
	self assert: lightTheme secondarySurfaceColor equals: Color lightGray.
	self assert: lightTheme inkColor equals: Color black.
	self assert: lightTheme textColor equals: Color black.
	self assert: lightTheme mutedInkColor equals: Color gray slightlyDarker.
	self assert: lightTheme selectionColor equals: Color blue.
	self assert: lightTheme selectionBoxColor equals: (Color black alpha: 0.2).
	self assert: lightTheme handleFillColor equals: Color white.
	self assert: lightTheme handleBorderColor equals: Color blue.
	self assert: lightTheme anchorHandleBorderColor equals: Color orange.
	self assert: lightTheme alignmentLineColor equals: (Color lightOrange alpha: 0.8).
	self assert: lightTheme adornmentBackgroundColor equals: Color white.
	self assert: lightTheme adornmentBorderColor equals: Color lightGray.
	self assert: lightTheme acceptColor equals: Color green.
	self assert: lightTheme denyColor equals: Color red.
	self assert: lightTheme errorColor equals: Color red.
	self assert: lightTheme warningColor equals: Color orange.
	self assert: lightTheme infoColor equals: Color blue.
	self assert: lightTheme selectionHighlightColor equals: Color green.
	self assert: lightTheme simulationActiveColor equals: Color orange.
	self assert: lightTheme simulationAccentColor equals: (Color fromHexString: 'E67E22').
	self assert: lightTheme simulationResetColor equals: (Color fromHexString: 'D9534F').
	self assert: lightTheme simulationActorFillColor equals: Color lightOrange lighter.
	self assert: lightTheme simulationTokenBorderColor equals: Color white.

	{
		OPDiagramTheme dark.
		(OPDiagramTheme forUITheme: DarkBlueTheme new) } do: [ :darkTheme |
			{
				darkTheme inkColor.
				darkTheme textColor.
				darkTheme mutedInkColor.
				darkTheme selectionColor.
				darkTheme handleBorderColor.
				darkTheme anchorHandleBorderColor.
				darkTheme acceptColor.
				darkTheme denyColor.
				darkTheme errorColor.
				darkTheme warningColor.
				darkTheme infoColor.
				darkTheme selectionHighlightColor.
				darkTheme simulationActiveColor.
				darkTheme simulationAccentColor.
				darkTheme simulationResetColor } do: [ :foregroundColor |
					self
						assertContrastAtLeast: 4.5
						between: foregroundColor
						and: darkTheme canvasColor
						in: darkTheme ].

			{
				darkTheme surfaceColor.
				darkTheme secondarySurfaceColor.
				darkTheme adornmentBackgroundColor.
				darkTheme simulationActorFillColor } do: [ :surface |
					self
						assertContrastAtLeast: 4.5
						between: darkTheme textColor
						and: surface
						in: darkTheme ].

			self assert: darkTheme handleFillColor equals: darkTheme surfaceColor.
			self assert: darkTheme simulationTokenBorderColor equals: darkTheme canvasColor.
			self
				assert: (darkTheme selectionBoxColor alpha between: 0.1 and: 0.4)
				description: 'Dark selection box should remain translucent'.
			self
				assert: (darkTheme alignmentLineColor alpha between: 0.5 and: 0.95)
				description: 'Dark alignment line should remain translucent and visible'.
			self
				assert: darkTheme adornmentBorderColor luminance > darkTheme adornmentBackgroundColor luminance
				description: 'Dark adornment border should stand out from adornment background' ]
]

{ #category : 'tests' }
OPDiagramThemeTest >> testThemeChangedAnnouncementHoldsTheme [

	| announcement |
	announcement := OPThemeChanged theme: OPDiagramTheme dark.
	self assert: announcement theme equals: OPDiagramTheme dark
]

{ #category : 'tests' }
OPDiagramThemeTest >> testThemeEqualityAndHash [

	| lightA lightB darkA darkB darkBlueA darkBlueB |
	lightA := OPDiagramTheme light.
	lightB := OPLightDiagramTheme new.
	darkA := OPDiagramTheme dark.
	darkB := OPDarkDiagramTheme new.
	darkBlueA := OPDiagramTheme forUITheme: DarkBlueTheme new.
	darkBlueB := OPDiagramTheme forUITheme: DarkBlueTheme new.

	self assert: lightA equals: lightA.
	self assert: darkA equals: darkA.
	self assert: lightA equals: lightB.
	self assert: lightA hash equals: lightB hash.
	self assert: darkA equals: darkB.
	self assert: darkA hash equals: darkB hash.
	self assert: darkBlueA equals: darkBlueB.
	self assert: darkBlueA hash equals: darkBlueB hash.

	self deny: lightA equals: darkA.
	self deny: darkA equals: darkBlueA.
	self deny: #other equals: lightA.
	self deny: lightA equals: #other.
	self deny: #other equals: darkA.
	self deny: darkA equals: #other
]

{ #category : 'tests' }
OPDiagramThemeTest >> testUIThemeChangedForwardsOPThemeChangedEvenWhenAlwaysUseLightCanvas [

	| receivedAnnouncements |
	OPDiagramTheme alwaysUseLightCanvas: true.
	receivedAnnouncements := OrderedCollection new.
	OPDiagramTheme announcer when: OPThemeChanged do: [ :announcement | receivedAnnouncements add: announcement ] for: self.

	OPDiagramTheme codeSupportAnnouncer announce: UIThemeChanged new.

	self assert: receivedAnnouncements size equals: 1.
	self assert: receivedAnnouncements first theme equals: OPDiagramTheme light
]

{ #category : 'tests' }
OPDiagramThemeTest >> testUseDuringOverridesScopedThemeAndRestoresOnNormalExitAndError [

	| baseline |
	baseline := OPDiagramTheme current.

	OPDiagramTheme use: OPDiagramTheme dark during: [
			self assert: OPDiagramTheme current equals: OPDiagramTheme dark.
			OPDiagramTheme use: OPDiagramTheme light during: [ self assert: OPDiagramTheme current equals: OPDiagramTheme light ].
			self assert: OPDiagramTheme current equals: OPDiagramTheme dark ].
	self assert: OPDiagramTheme current equals: baseline.

	self
		should: [
				OPDiagramTheme use: OPDiagramTheme light during: [
						self assert: OPDiagramTheme current equals: OPDiagramTheme light.
						Error signal: 'Forced failure' ] ]
		raise: Error.
	self assert: OPDiagramTheme current equals: baseline
]
