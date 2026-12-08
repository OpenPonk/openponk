"
Verifies UI-theme detection, scoped theme overrides, and monochrome and dark-colored Form pixel adaptation performed by OPIconThemeAdapter.
"
Class {
	#name : 'OPIconThemeAdapterTest',
	#superclass : 'TestCase',
	#category : 'OpenPonk-Core-Tests-Icons',
	#package : 'OpenPonk-Core-Tests',
	#tag : 'Icons'
}

{ #category : 'tests' }
OPIconThemeAdapterTest >> testAdaptDarkColoredFormLiftsDarkPixelsPreservingLightPixelsHueAndAlpha [

	| sourceForm lightAdapter darkAdapter customDarkAdapter lightResult darkResult customResult liftedBlue semiTransparentBlack midChromaPixel |
	sourceForm := Form extent: 6 @ 1 depth: 32.
	sourceForm colorAt: 0 @ 0 put: Color black.
	sourceForm colorAt: 1 @ 0 put: (Color gray: 0.7).
	sourceForm colorAt: 2 @ 0 put: (Color h: 205 s: 1.0 l: 0.33).
	sourceForm colorAt: 3 @ 0 put: (Color h: 120 s: 0.7 l: 0.72).
	sourceForm colorAt: 4 @ 0 put: (Color black alpha: 0.5).
	sourceForm colorAt: 5 @ 0 put: (Color r: 0.05 g: 0.10 b: 0.16).

	lightAdapter := OPIconThemeAdapter forUITheme: PharoLightTheme new.
	lightResult := lightAdapter adaptDarkColoredForm: sourceForm.
	self assert: lightResult identicalTo: sourceForm.

	darkAdapter := OPIconThemeAdapter forUITheme: PharoDarkTheme new.
	darkResult := darkAdapter adaptDarkColoredForm: sourceForm.
	self deny: darkResult identicalTo: sourceForm.
	self
		assert: ((darkResult colorAt: 0 @ 0) lightness between: 0.80 and: 0.90)
		description: 'Dark achromatic pixel must lift to soft neutral off-white'.
	self assert: (darkResult colorAt: 1 @ 0) equals: (sourceForm colorAt: 1 @ 0).
	liftedBlue := darkResult colorAt: 2 @ 0.
	self assert: (liftedBlue hue - 205.0) abs < 5.0 description: 'Lifted chromatic pixel must preserve original hue'.
	self assert: liftedBlue hslSaturation <= 0.66 description: 'Lifted chromatic pixel must moderate saturation to avoid neon glow'.
	self assert: liftedBlue lightness > 0.54 description: 'Dark chromatic pixel must be lifted to readable lightness'.
	self assert: (darkResult colorAt: 3 @ 0) equals: (sourceForm colorAt: 3 @ 0).
	semiTransparentBlack := darkResult colorAt: 4 @ 0.
	self
		assert: (semiTransparentBlack lightness between: 0.80 and: 0.90)
		description: 'Semi-transparent dark pixel must lift to soft off-white'.
	self assert: semiTransparentBlack alpha closeTo: 0.5 precision: 0.02.
	midChromaPixel := darkResult colorAt: 5 @ 0.
	self assert: midChromaPixel lightness > 0.55 description: 'Intermediate chroma pixel must smoothly blend to readable lightness'.

	customDarkAdapter := OPIconThemeAdapter forUITheme:
		                     (OPStubUITheme backgroundColor: (Color gray: 0.12) textColor: Color paleYellow).
	customResult := customDarkAdapter adaptDarkColoredForm: sourceForm.
	self assert: (customResult colorAt: 0 @ 0) equals: Color paleYellow
]

{ #category : 'tests' }
OPIconThemeAdapterTest >> testAdaptFormBrightensMonochromeDarkFadesWhiteMatteAndLeavesOthersUnchanged [

	| lightAdapter darkAdapter customDarkAdapter monochromeForm matteForm coloredForm emptyForm darkResult matteResult customResult |
	lightAdapter := OPIconThemeAdapter forUITheme: PharoLightTheme new.
	darkAdapter := OPIconThemeAdapter forUITheme: PharoDarkTheme new.
	customDarkAdapter := OPIconThemeAdapter forUITheme:
		                     (OPStubUITheme backgroundColor: (Color gray: 0.12) textColor: Color paleYellow).

	monochromeForm := (Form extent: 4 @ 4 depth: 32)
		                  fillColor: Color black;
		                  yourself.
	matteForm := (Form extent: 4 @ 4 depth: 32)
		             fillColor: Color black;
		             yourself.
	matteForm colorAt: 0 @ 0 put: Color white.
	coloredForm := (Form extent: 4 @ 4 depth: 32)
		               fillColor: (Color r: 0.2 g: 0.6 b: 0.9);
		               yourself.
	emptyForm := Form extent: 4 @ 4 depth: 32.

	self assert: (lightAdapter adaptForm: monochromeForm) identicalTo: monochromeForm.

	darkResult := darkAdapter adaptForm: monochromeForm.
	self assert: (darkResult colorAt: 1 @ 1) luminance > 0.9 description: 'Monochrome dark form must brighten in dark theme'.

	matteResult := darkAdapter adaptForm: matteForm.
	self assert: (matteResult colorAt: 0 @ 0) isTransparent description: 'White matte anti-alias edge pixel must fade to transparent'.
	self assert: (matteResult colorAt: 1 @ 1) luminance > 0.9 description: 'Dark stroke pixel must remain opaque and bright'.

	customResult := customDarkAdapter adaptForm: monochromeForm.
	self assert: (customResult colorAt: 1 @ 1) equals: Color paleYellow.

	self assert: (darkAdapter adaptForm: coloredForm) identicalTo: coloredForm.
	self assert: (darkAdapter adaptForm: emptyForm) identicalTo: emptyForm
]

{ #category : 'tests' }
OPIconThemeAdapterTest >> testForUIThemeConfiguresDarkStateTargetColorAndCacheKey [

	| lightTheme darkTheme darkBlueTheme customDarkTheme lightAdapter darkAdapter darkBlueAdapter customAdapter |
	lightTheme := PharoLightTheme new.
	darkTheme := PharoDarkTheme new.
	darkBlueTheme := DarkBlueTheme new.
	customDarkTheme := OPStubUITheme backgroundColor: (Color gray: 0.12) textColor: Color paleYellow.

	lightAdapter := OPIconThemeAdapter forUITheme: lightTheme.
	darkAdapter := OPIconThemeAdapter forUITheme: darkTheme.
	darkBlueAdapter := OPIconThemeAdapter forUITheme: darkBlueTheme.
	customAdapter := OPIconThemeAdapter forUITheme: customDarkTheme.

	self assert: lightAdapter uiTheme identicalTo: lightTheme.
	self deny: lightAdapter isDark description: 'Light theme adapter must report isDark = false'.
	self assert: lightAdapter themeCacheKey equals: #( false ).

	self assert: darkAdapter uiTheme identicalTo: darkTheme.
	self assert: darkAdapter isDark description: 'Dark theme adapter must report isDark = true'.
	self assert: darkAdapter targetColor equals: darkTheme textColor.
	self assert: darkAdapter themeCacheKey equals: {
			true.
			darkTheme textColor }.

	self assert: darkBlueAdapter isDark description: 'DarkBlueTheme adapter must report isDark = true'.
	self assert: customAdapter targetColor equals: Color paleYellow.
	self deny: customAdapter themeCacheKey equals: darkAdapter themeCacheKey
]

{ #category : 'tests' }
OPIconThemeAdapterTest >> testUseUIThemeDuringRestoresPreviousThemeOnNormalExitAndError [

	| lightTheme darkTheme |
	lightTheme := PharoLightTheme new.
	darkTheme := PharoDarkTheme new.

	OPIconThemeAdapter useUITheme: lightTheme during: [
			self assert: OPIconThemeAdapter currentUITheme identicalTo: lightTheme.
			self deny: OPIconThemeAdapter current isDark description: 'Current adapter must reflect light override'.
			self
				should: [
						OPIconThemeAdapter useUITheme: darkTheme during: [
								self assert: OPIconThemeAdapter currentUITheme identicalTo: darkTheme.
								self assert: OPIconThemeAdapter current isDark description: 'Current adapter must reflect nested dark override'.
								Error signal: 'simulated failure' ] ]
				raise: Error.
			self assert: OPIconThemeAdapter currentUITheme identicalTo: lightTheme.
			self deny: OPIconThemeAdapter current isDark description: 'Outer light override must be restored after error' ]
]
