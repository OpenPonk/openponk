"
Microdown text styler tuned for the in-Pharo OpenPonk user guide. Computes bold heading fonts proportionally from the active default UI font size instead of oversized fixed point sizes.
"
Class {
	#name : 'OPGuideTextStyler',
	#superclass : 'MicTextStyler',
	#category : 'OpenPonk-Spec-Guide',
	#package : 'OpenPonk-Spec',
	#tag : 'Guide'
}

{ #category : 'private' }
OPGuideTextStyler >> computeHeaderFonts [

	| familyName |
	familyName := StandardFonts defaultFont familyName.
	headerFonts := self headerFontSizes
		               collect: [ :eachSize |
		               TextFontReference toFont: ((LogicalFont familyName: familyName pointSize: eachSize) emphasized: 1) ]
		               as: Array
]

{ #category : 'public' }
OPGuideTextStyler >> headerFontSizes [

	| baseSize |
	baseSize := StandardFonts defaultFont pointSize.
	^ {
		  (baseSize + 6).
		  (baseSize + 3).
		  (baseSize + 1).
		  baseSize.
		  baseSize.
		  baseSize }
]
