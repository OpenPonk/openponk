"
Adapts raster Form icons for dark Pharo UI themes based on luminance and saturation while preserving alpha transparency and chromatic hue. Instances are configured with a specific UITheme so adaptation can be invoked directly or through the current UI theme.
"
Class {
	#name : 'OPIconThemeAdapter',
	#superclass : 'Object',
	#instVars : [
		'uiTheme'
	],
	#category : 'OpenPonk-Core-Icons',
	#package : 'OpenPonk-Core',
	#tag : 'Icons'
}

{ #category : 'instance creation' }
OPIconThemeAdapter class >> current [

	^ self forUITheme: self currentUITheme
]

{ #category : 'instance creation' }
OPIconThemeAdapter class >> currentUITheme [

	^ OPCurrentIconUITheme value ifNil: [ Smalltalk ui theme ]
]

{ #category : 'instance creation' }
OPIconThemeAdapter class >> forUITheme: aUITheme [

	^ self new
		  uiTheme: aUITheme;
		  yourself
]

{ #category : 'instance creation' }
OPIconThemeAdapter class >> useUITheme: aUITheme during: aBlock [

	^ OPCurrentIconUITheme value: aUITheme during: aBlock
]

{ #category : 'adapting' }
OPIconThemeAdapter >> adaptDarkColoredForm: aForm [

	self isDark ifFalse: [ ^ aForm ].
	^ self adaptDarkColoredForm: aForm toColor: self targetColor
]

{ #category : 'adapting' }
OPIconThemeAdapter >> adaptDarkColoredForm: aForm toColor: aTargetColor [

	| form32 bits targetRgb |
	form32 := self unhibernated32BitCopyOf: aForm.
	bits := form32 bits.
	targetRgb := self rgbWordForColor: aTargetColor.
	1 to: bits size do: [ :index |
			| pixel alpha |
			pixel := bits at: index.
			alpha := pixel bitShift: -24.
			alpha > 0 ifTrue: [
					| color adaptedRgb |
					color := Color
						         r: ((pixel bitShift: -16) bitAnd: 255) / 255.0
						         g: ((pixel bitShift: -8) bitAnd: 255) / 255.0
						         b: (pixel bitAnd: 255) / 255.0.
					adaptedRgb := self adaptedDarkColoredRgbFor: color targetRgb: targetRgb.
					bits at: index put: ((alpha bitShift: 24) bitOr: adaptedRgb) ] ].
	^ form32
]

{ #category : 'adapting' }
OPIconThemeAdapter >> adaptForm: aForm [

	self isDark ifFalse: [ ^ aForm ].
	(self isMonochromeDarkForm: aForm) ifFalse: [ ^ aForm ].
	^ self adaptMonochromeDarkForm: aForm toColor: self targetColor
]

{ #category : 'adapting' }
OPIconThemeAdapter >> adaptMonochromeDarkForm: aForm toColor: aTargetColor [

	| form32 bits targetRgb |
	form32 := self unhibernated32BitCopyOf: aForm.
	bits := form32 bits.
	targetRgb := self rgbWordForColor: aTargetColor.
	1 to: bits size do: [ :index |
			| pixel alpha |
			pixel := bits at: index.
			alpha := pixel bitShift: -24.
			alpha > 0 ifTrue: [
					| luminance scaledAlpha |
					luminance := self luminanceOfPixelWord: pixel.
					scaledAlpha := (alpha * (1.0 - luminance / 0.7 min: 1.0)) rounded.
					bits at: index put: (scaledAlpha = 0
							 ifTrue: [ 0 ]
							 ifFalse: [ (scaledAlpha bitShift: 24) bitOr: targetRgb ]) ] ].
	^ form32
]

{ #category : 'private' }
OPIconThemeAdapter >> adaptedDarkColoredRgbFor: aColor targetRgb: targetRgb [

	| lightness |
	lightness := aColor lightness.
	aColor hslSaturation <= 0.15 ifTrue: [
			lightness < 0.45 ifTrue: [ ^ targetRgb ].
			^ self rgbWordForColor: aColor ].
	lightness < 0.55 ifTrue: [
			| liftedColor |
			liftedColor := Color h: aColor hue s: aColor hslSaturation l: (0.55 + (lightness * 0.25) min: 0.78).
			^ self rgbWordForColor: liftedColor ].
	^ self rgbWordForColor: aColor
]

{ #category : 'testing' }
OPIconThemeAdapter >> isDark [

	^ OPDiagramTheme isDarkUITheme: uiTheme
]

{ #category : 'adapting' }
OPIconThemeAdapter >> isMonochromeDarkForm: aForm [

	| form32 bits opaqueCount saturatedCount darkCount luminanceSum |
	form32 := self unhibernated32BitCopyOf: aForm.
	bits := form32 bits.
	opaqueCount := 0.
	saturatedCount := 0.
	darkCount := 0.
	luminanceSum := 0.0.
	1 to: bits size do: [ :index |
			| pixel alpha |
			pixel := bits at: index.
			alpha := pixel bitShift: -24.
			alpha > 16 ifTrue: [
					| color luminance |
					color := Color
						         r: ((pixel bitShift: -16) bitAnd: 255) / 255.0
						         g: ((pixel bitShift: -8) bitAnd: 255) / 255.0
						         b: (pixel bitAnd: 255) / 255.0.
					luminance := color luminance.
					opaqueCount := opaqueCount + 1.
					luminanceSum := luminanceSum + luminance.
					color saturation > 0.15 ifTrue: [ saturatedCount := saturatedCount + 1 ].
					luminance < 0.35 ifTrue: [ darkCount := darkCount + 1 ] ] ].
	opaqueCount = 0 ifTrue: [ ^ false ].
	^ saturatedCount / opaqueCount asFloat < 0.1 and: [
		  luminanceSum / opaqueCount < 0.32 and: [ darkCount / opaqueCount asFloat >= 0.7 ] ]
]

{ #category : 'private' }
OPIconThemeAdapter >> luminanceOfPixelWord: aPixelWord [

	| red green blue |
	red := ((aPixelWord bitShift: -16) bitAnd: 255) / 255.0.
	green := ((aPixelWord bitShift: -8) bitAnd: 255) / 255.0.
	blue := (aPixelWord bitAnd: 255) / 255.0.
	^ (Color r: red g: green b: blue) luminance
]

{ #category : 'private' }
OPIconThemeAdapter >> rgbWordForColor: aColor [

	| red green blue |
	red := (aColor red * 255) rounded.
	green := (aColor green * 255) rounded.
	blue := (aColor blue * 255) rounded.
	^ (red bitShift: 16) bitOr: ((green bitShift: 8) bitOr: blue)
]

{ #category : 'accessing' }
OPIconThemeAdapter >> targetColor [

	^ uiTheme textColor
]

{ #category : 'accessing' }
OPIconThemeAdapter >> themeCacheKey [

	^ self isDark
		  ifTrue: [
				  {
					  true.
					  self targetColor } ]
		  ifFalse: [ { false } ]
]

{ #category : 'accessing' }
OPIconThemeAdapter >> uiTheme [

	^ uiTheme
]

{ #category : 'accessing' }
OPIconThemeAdapter >> uiTheme: aUITheme [

	uiTheme := aUITheme
]

{ #category : 'private' }
OPIconThemeAdapter >> unhibernated32BitCopyOf: aForm [

	| form32 |
	form32 := (aForm asFormOfDepth: 32) deepCopy.
	form32 unhibernate.
	^ form32
]
