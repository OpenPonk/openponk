"
Verifies theme-aware selected tab fill style rendering in OPTabLabelMorph across light and dark Pharo UI themes.
"
Class {
	#name : 'OPTabLabelMorphTest',
	#superclass : 'TestCase',
	#category : 'OpenPonk-Morphic-Tests-Morphic',
	#package : 'OpenPonk-Morphic-Tests',
	#tag : 'Morphic'
}

{ #category : 'tests' }
OPTabLabelMorphTest >> testSelectedFillStyleDarkensInLightThemeAndLightensInDarkThemes [

	| morph normalLuminance selectedLuminance |
	morph := OPTabLabelMorph new.

	morph stub theme willReturn: PharoLightTheme new.
	normalLuminance := morph normalFillStyle asColor luminance.
	selectedLuminance := morph selectedFillStyle asColor luminance.
	self assert: selectedLuminance < normalLuminance description: 'Selected tab fill must darken in light theme'.

	{
		PharoDarkTheme new.
		DarkBlueTheme new } do: [ :darkTheme |
			morph stub theme willReturn: darkTheme.
			normalLuminance := morph normalFillStyle asColor luminance.
			selectedLuminance := morph selectedFillStyle asColor luminance.
			self assert: selectedLuminance > normalLuminance description: 'Selected tab fill must lighten in dark theme' ]
]
