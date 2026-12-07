"
Test fixture edge using OPTColoredAsStroke to verify stroke color adaptation and empty marker theme updates within OpenPonk-Core-Tests.
"
Class {
	#name : 'OPTestColoredStrokeEdge',
	#superclass : 'OPTestEdge',
	#traits : 'OPTColoredAsStroke',
	#classTraits : 'OPTColoredAsStroke classTrait',
	#category : 'OpenPonk-Core-Tests-DiagramElements',
	#package : 'OpenPonk-Core-Tests',
	#tag : 'DiagramElements'
}

{ #category : 'rendering' }
OPTestColoredStrokeEdge >> renderBasicShape [

	^ super renderBasicShape
		  markerEnd: OPRSMarkerBuilder triangle asEmptyMarker;
		  yourself
]
