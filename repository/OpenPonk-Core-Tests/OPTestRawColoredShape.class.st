"
Test fixture bound node using OPTColored directly to verify abstract trait hooks raise ShouldBeImplemented.
"
Class {
	#name : 'OPTestRawColoredShape',
	#superclass : 'OPBoundNode',
	#traits : 'OPTColored',
	#classTraits : 'OPTColored classTrait',
	#category : 'OpenPonk-Core-Tests-DiagramElements',
	#package : 'OpenPonk-Core-Tests',
	#tag : 'DiagramElements'
}

{ #category : 'rendering' }
OPTestRawColoredShape >> renderBasicShape [

	^ RSBox new
		  size: 20;
		  yourself
]
