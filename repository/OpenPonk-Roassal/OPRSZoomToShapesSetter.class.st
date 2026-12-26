"
Camera setter for vector diagram exports that matches encompassing shape bounds on non-empty canvases and falls back to a valid minimum extent on empty canvases.
"
Class {
	#name : 'OPRSZoomToShapesSetter',
	#superclass : 'RSZoomToShapesSetter',
	#category : 'OpenPonk-Roassal-Exports',
	#package : 'OpenPonk-Roassal',
	#tag : 'Exports'
}

{ #category : 'hooks' }
OPRSZoomToShapesSetter >> extent [

	canvas shapes ifEmpty: [ ^ 25 @ 25 ].
	^ super extent
]
