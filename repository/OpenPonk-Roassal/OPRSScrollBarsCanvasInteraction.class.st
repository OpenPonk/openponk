"
Scroll bars canvas interaction that avoids accumulating duplicate animation entries on repeated pan or zoom events and skips redundant canvas redraw signals during the static hold phase before fade-out.
"
Class {
	#name : 'OPRSScrollBarsCanvasInteraction',
	#superclass : 'RSScrollBarsCanvasInteraction',
	#category : 'OpenPonk-Roassal-Interactions',
	#package : 'OpenPonk-Roassal',
	#tag : 'Interactions'
}

{ #category : 'hooks' }
OPRSScrollBarsCanvasInteraction >> updateAnimation [

	| canvas |
	canvas := vertical canvas.
	hideAnimation ifNil: [
			self initializeHideAnimation.
			hideAnimation canvas: canvas ].
	animation ifNotNil: [
			animation remove.
			hideAnimation remove.
			^ canvas addAnimation: animation ].
	animation := canvas newAnimation
		             duration: 700 milliSeconds;
		             onStepDo: [ :progress |  ];
		             when: RSAnimationLoopEvent do: [
				             hideAnimation remove.
				             canvas addAnimation: hideAnimation ]
		             for: self
]
