"
Test fixture bound node using OPTColoredAsFill to verify fill color adaptation and selection-safe theme updates within OpenPonk-Core-Tests.
"
Class {
	#name : 'OPTestColoredFillShape',
	#superclass : 'OPBoundNode',
	#traits : 'OPTColoredAsFill',
	#classTraits : 'OPTColoredAsFill classTrait',
	#category : 'OpenPonk-Core-Tests-DiagramElements',
	#package : 'OpenPonk-Core-Tests',
	#tag : 'DiagramElements'
}

{ #category : 'rendering' }
OPTestColoredFillShape >> renderBasicShape [

	^ RSBox new
		  size: 40;
		  yourself
]

{ #category : 'interactions' }
OPTestColoredFillShape >> selectableInteraction [

	^ OPRSSelectable highlightColorBlue
]
