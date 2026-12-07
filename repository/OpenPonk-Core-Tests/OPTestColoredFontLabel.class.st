"
Test fixture bound node using OPTColoredAsFont to verify font color adaptation within OpenPonk-Core-Tests.
"
Class {
	#name : 'OPTestColoredFontLabel',
	#superclass : 'OPBoundNode',
	#traits : 'OPTColoredAsFont',
	#classTraits : 'OPTColoredAsFont classTrait',
	#category : 'OpenPonk-Core-Tests-DiagramElements',
	#package : 'OpenPonk-Core-Tests',
	#tag : 'DiagramElements'
}

{ #category : 'rendering' }
OPTestColoredFontLabel >> renderBasicShape [

	^ RSLabel new
		  text: 'item';
		  yourself
]
