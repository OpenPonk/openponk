"
Canvas wheel-zoom interaction that updates camera translation before announcing scale changes when zoom animation is disabled, keeping scrollbars synchronized with the final viewport coordinates.
"
Class {
	#name : 'OPRSZoomableCanvasInteraction',
	#superclass : 'RSZoomableCanvasInteraction',
	#category : 'OpenPonk-Roassal-Interactions',
	#package : 'OpenPonk-Roassal',
	#tag : 'Interactions'
}

{ #category : 'events' }
OPRSZoomableCanvasInteraction class >> zoomMove: aCanvas pixelPosition: morphPosition spacePosition: position newScale: newScale useAnimation: aBoolean [

	| camera oldScale newPosition zero |
	aBoolean ifTrue: [
			^ super
				  zoomMove: aCanvas
				  pixelPosition: morphPosition
				  spacePosition: position
				  newScale: newScale
				  useAnimation: true ].
	camera := aCanvas camera.
	oldScale := camera scale.
	oldScale = newScale ifTrue: [ ^ self ].
	camera privateScale: newScale.
	newPosition := camera fromSpaceToPixel: position.
	zero := camera fromSpaceToPixel: 0 @ 0.
	camera matrix translation: morphPosition - (newPosition - zero) - (camera originMode gapDistance: camera).
	aCanvas announce: (RSScaleChangedEvent new
			 canvas: aCanvas;
			 oldScale: oldScale;
			 newScale: newScale;
			 yourself).
	aCanvas invalidate
]
