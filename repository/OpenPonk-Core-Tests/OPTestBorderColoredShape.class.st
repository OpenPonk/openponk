"
Test fixture bound node using OPTBorderColoredAsStroke to verify border color adaptation and selection-safe theme updates within OpenPonk-Core-Tests.
"
Class {
	#name : 'OPTestBorderColoredShape',
	#superclass : 'OPBoundNode',
	#traits : 'OPTBorderColoredAsStroke',
	#classTraits : 'OPTBorderColoredAsStroke classTrait',
	#category : 'OpenPonk-Core-Tests-DiagramElements',
	#package : 'OpenPonk-Core-Tests',
	#tag : 'DiagramElements'
}

{ #category : 'rendering' }
OPTestBorderColoredShape >> renderBasicShape [

	^ RSBox new
		  size: 40;
		  borderColor: Color black;
		  yourself
]

{ #category : 'interactions' }
OPTestBorderColoredShape >> selectableInteraction [

	^ OPRSSelectable highlightBorderColorBlue
]
