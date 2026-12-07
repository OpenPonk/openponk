Extension { #name : 'RSMarker' }

{ #category : '*OpenPonk-Roassal' }
RSMarker >> asEmptyMarker [

	self shape color: OPRSTheme current surfaceColor.
	^ OPRSEmptyMarker new
		  shape: self shape;
		  offset: self offset;
		  offsetRatio: self offsetRatio;
		  yourself
]
