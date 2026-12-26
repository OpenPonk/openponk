"
Canvas interaction that enables panning and navigation around the Roassal view using keyboard inputs (like arrow keys).
"
Class {
	#name : 'OPRSKeyNavigationCanvasInteraction',
	#superclass : 'RSKeyNavigationCanvasInteraction',
	#category : 'OpenPonk-Roassal-Interactions',
	#package : 'OpenPonk-Roassal',
	#tag : 'Interactions'
}

{ #category : 'events' }
OPRSKeyNavigationCanvasInteraction >> processKeyDown: evt [

	| keyName |
	keyName := evt keyName.
	keyName = #I ifTrue: [ ^ self ].
	keyName = #O ifTrue: [ ^ self ].
	(#( #+ #PLUS #KP_ADD ) includes: keyName) ifTrue: [
		^ self zoomIn: evt canvas ].
	(#( #- #MINUS #KP_SUBTRACT ) includes: keyName) ifTrue: [
		^ self zoomOut: evt canvas ].
	^ super processKeyDown: evt
]

{ #category : 'events' }
OPRSKeyNavigationCanvasInteraction >> zoomMove: aCanvas delta: delta [

	OPRSZoomableCanvasInteraction
		zoomMove: aCanvas
		newScale: (self scaleFor: aCanvas camera scale * delta)
		useAnimation: self configuration shouldAnimateZoom
]
