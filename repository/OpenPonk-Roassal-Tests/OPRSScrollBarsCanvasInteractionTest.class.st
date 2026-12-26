"
Verifies that OPRSScrollBarsCanvasInteraction avoids accumulating duplicate animations in the canvas and transitions cleanly into its fade-out animation.
"
Class {
	#name : 'OPRSScrollBarsCanvasInteractionTest',
	#superclass : 'TestCase',
	#category : 'OpenPonk-Roassal-Tests-Interactions',
	#package : 'OpenPonk-Roassal-Tests',
	#tag : 'Interactions'
}

{ #category : 'tests' }
OPRSScrollBarsCanvasInteractionTest >> testHoldAnimationTransitionsToHideAnimationWithoutDuplication [

	| canvas interaction holdAnimation hideAnimation |
	canvas := RSCanvas new.
	canvas extent: 200 @ 200.
	canvas add: (RSBox new
			 size: 40;
			 yourself).
	interaction := OPRSScrollBarsCanvasInteraction new.
	canvas @ interaction.

	interaction updateScrollbars.
	holdAnimation := interaction instVarNamed: #animation.
	hideAnimation := interaction instVarNamed: #hideAnimation.
	self assert: canvas animations size equals: 1.
	self assert: canvas animations first identicalTo: holdAnimation.

	canvas playAnimations.
	self assert: canvas animations size equals: 1.

	holdAnimation stepWithNumber: 1.
	self assertCollection: canvas animations includesAll: { hideAnimation }.
	self assert: (canvas animations count: [ :each | each == hideAnimation ]) equals: 1.

	interaction updateScrollbars.
	self assert: canvas animations size equals: 1.
	self assert: canvas animations first identicalTo: holdAnimation
]

{ #category : 'tests' }
OPRSScrollBarsCanvasInteractionTest >> testRepeatedScrollUpdatesDoNotDuplicateAnimations [

	| canvas interaction |
	canvas := RSCanvas new.
	canvas extent: 200 @ 200.
	canvas add: (RSBox new
			 size: 40;
			 yourself).
	interaction := OPRSScrollBarsCanvasInteraction new.
	canvas @ interaction.

	10 timesRepeat: [
			canvas camera translateBy: 5 @ 0.
			canvas camera scale: 1.25.
			canvas camera scale: 1.0 ].

	self assert: canvas animations size equals: 1
]

{ #category : 'tests' }
OPRSScrollBarsCanvasInteractionTest >> testZoomableInteractionHandlesInstantNoOpAndAnimatedZoom [

	| canvas scrollbars spacePoint scaleEvents |
	canvas := RSCanvas new.
	canvas add: (RSBox new
			 size: 100;
			 position: 0 @ 0;
			 yourself).
	canvas createMorph.
	canvas morph extent: 400 @ 400.
	scrollbars := OPRSScrollBarsCanvasInteraction new.
	canvas @ (RSCanvasController new
		 interactionsFromArray: {
				 OPRSZoomableCanvasInteraction new.
				 scrollbars };
		 configuration: (OPRSControlConfiguration new
				  noLegend;
				  shouldAnimateZoom: false;
				  yourself)).
	canvas extent: 400 @ 400.

	scaleEvents := OrderedCollection new.
	canvas when: RSScaleChangedEvent do: [ :event | scaleEvents add: event ] for: self.
	spacePoint := canvas camera fromPixelToSpace: 50 @ 50.

	OPRSZoomableCanvasInteraction
		zoomMove: canvas
		pixelPosition: 50 @ 50
		spacePosition: spacePoint
		newScale: 1.0
		useAnimation: false.
	self assertEmpty: scaleEvents.

	OPRSZoomableCanvasInteraction
		zoomMove: canvas
		pixelPosition: 50 @ 50
		spacePosition: spacePoint
		newScale: 2.0
		useAnimation: false.
	self assert: scaleEvents size equals: 1.
	self assert: scaleEvents first oldScale closeTo: 1.0 precision: 0.001.
	self assert: scaleEvents first newScale closeTo: 2.0 precision: 0.001.

	OPRSZoomableCanvasInteraction
		zoomMove: canvas
		pixelPosition: 50 @ 50
		spacePosition: spacePoint
		newScale: 1.5
		useAnimation: true.
	self denyEmpty: canvas animations
]
