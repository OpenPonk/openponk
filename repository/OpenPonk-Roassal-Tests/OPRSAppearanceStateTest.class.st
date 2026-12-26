"
Verifies layered appearance composition, priority and recency ordering, in-place border mutation, re-entrant base updates, and selection integration in OPRSAppearanceState.
"
Class {
	#name : 'OPRSAppearanceStateTest',
	#superclass : 'TestCase',
	#instVars : [
		'canvas',
		'box',
		'line'
	],
	#category : 'OpenPonk-Roassal-Tests-Interactions',
	#package : 'OpenPonk-Roassal-Tests',
	#tag : 'Interactions'
}

{ #category : 'running' }
OPRSAppearanceStateTest >> setUp [

	super setUp.
	canvas := RSCanvas new.
	box := RSBox new
		       size: 40;
		       color: Color white;
		       border: (RSBorder new
				        color: Color black;
				        width: 2;
				        dashArray: #( 4 );
				        yourself);
		       yourself.
	line := RSLine new
		        from: (RSBox new size: 10);
		        to: (RSBox new size: 10);
		        color: Color black;
		        width: 1.5;
		        yourself.
	canvas
		add: box;
		add: line
]

{ #category : 'tests' }
OPRSAppearanceStateTest >> testBorderlessFillAndStrokeIndependenceDashUpdateAndAbsentClears [

	| borderlessBox borderlessState dashedBox dashedState |
	borderlessBox := RSBox new
		                 size: 30;
		                 color: Color white;
		                 noBorder;
		                 yourself.
	canvas add: borderlessBox.
	borderlessState := OPRSAppearanceState forShape: borderlessBox.

	"Idempotent clears on absent keys do nothing"
	borderlessState
		clearFillOfLayerKey: #missing;
		clearStrokeOfLayerKey: #missing;
		removeLayerKey: #missing.
	self deny: borderlessState hasActiveLayers description: 'Clearing absent layers must keep state empty'.

	"Clearing stroke while fill remains on a borderless shape restores noBorder immediately"
	borderlessState
		setFillOfLayerKey: #highlight priority: 200 color: Color yellow;
		setStrokeOfLayerKey: #highlight
		priority: 200
		color: Color red
		width: 2.
	self assert: borderlessBox color equals: Color yellow.
	self assert: borderlessBox hasBorder description: 'Stroke overlay must add temporary border'.
	borderlessState clearStrokeOfLayerKey: #highlight.
	self assert: borderlessBox color equals: Color yellow.
	self deny: borderlessBox hasBorder description: 'Clearing stroke while fill stays must restore noBorder'.
	borderlessState clearFillOfLayerKey: #highlight.
	self assert: borderlessBox color equals: Color white.

	"Width-only stroke layer on borderless shape falls back to active theme ink color"
	borderlessState
		setStrokeOfLayerKey: #widthOnly
		priority: 200
		color: nil
		width: 3.
	self assert: borderlessBox borderColor equals: OPRSTheme current inkColor.
	self assert: borderlessBox border width equals: 3.
	borderlessState removeLayerKey: #widthOnly.
	self deny: borderlessBox hasBorder description: 'Removing width-only layer must restore noBorder'.

	"Base dash array changes and resets to solid (style: nil) are restored cleanly"
	dashedBox := RSBox new
		             size: 30;
		             borderColor: Color black;
		             yourself.
	canvas add: dashedBox.
	dashedState := OPRSAppearanceState forShape: dashedBox.
	dashedState
		setStrokeOfLayerKey: #validation
		priority: 100
		color: Color red
		width: nil.
	dashedState withBaseAppearanceUpdateDo: [ dashedBox border dashArray: #( 6 3 ) ].
	self assert: dashedBox border dashArray equals: #( 6 3 ).
	dashedBox border style: nil.
	dashedState removeLayerKey: #validation.
	self assert: dashedBox border dashArray equals: #( 6 3 ).

	dashedBox border style: nil.
	dashedState
		setStrokeOfLayerKey: #validation
		priority: 100
		color: Color red
		width: nil.
	dashedBox border dashArray: #( 2 2 ).
	dashedState removeLayerKey: #validation.
	self assert: dashedBox border dashArray identicalTo: nil
]

{ #category : 'tests' }
OPRSAppearanceStateTest >> testLineLayersAndSelectableColorLineComposition [

	| state selectable |
	selectable := OPRSSelectable highlightColorBlue.
	line @ selectable.
	state := OPRSAppearanceState forShape: line.

	state
		setStrokeOfLayerKey: #validation
		priority: 100
		color: Color red
		width: nil.
	self assert: line color equals: Color red.
	self assert: line border width equals: 1.5.

	state
		setStrokeOfLayerKey: #animation
		priority: 350
		color: Color orange
		width: 3.
	self assert: line color equals: Color orange.
	self assert: line border width equals: 3.

	selectable announceHighlight: line source: canvas.
	self assert: line color equals: OPRSTheme current selectionColor.
	self assert: line border width equals: 3.

	state removeLayerKey: #animation.
	self assert: line color equals: OPRSTheme current selectionColor.
	self assert: line border width equals: 1.5.

	selectable announceUnHightlight: line source: canvas.
	self assert: line color equals: Color red.
	self assert: line border width equals: 1.5.

	state removeLayerKey: #validation.
	self assert: line color equals: Color black.
	self assert: line border width equals: 1.5
]

{ #category : 'tests' }
OPRSAppearanceStateTest >> testPriorityAndRecencyTieBreakingAcrossFillAndStroke [

	| state borderlessBox borderlessState |
	state := OPRSAppearanceState forShape: box.
	self assert: state shape identicalTo: box.
	self deny: state hasActiveLayers description: 'Fresh appearance state should have no active layers'.

	state
		setStrokeOfLayerKey: #validation
		priority: 100
		color: Color red
		width: nil;
		setStrokeOfLayerKey: #simulation
		priority: 300
		color: Color green
		width: 4;
		setFillOfLayerKey: #searchFirst priority: 200 color: Color yellow;
		setFillOfLayerKey: #searchSecond priority: 200 color: Color orange.

	self assert: state hasActiveLayers description: 'Appearance state should report active layers'.
	self assert: state layers size equals: 4.
	self assert: box borderColor equals: Color green.
	self assert: box border width equals: 4.
	self assert: box border dashArray equals: #( 4 ).
	self assert: box color equals: Color orange.

	"Updating stroke color with nil width preserves that layer's active width"
	state
		setStrokeOfLayerKey: #simulation
		priority: 300
		color: Color purple
		width: nil.
	self assert: box borderColor equals: Color purple.
	self assert: box border width equals: 4.

	"Clearing the newer equal-priority layer reveals the earlier one"
	state clearFillOfLayerKey: #searchSecond.
	self assert: box color equals: Color yellow.
	state clearFillOfLayerKey: #searchFirst.
	self assert: box color equals: Color white.

	"Clearing higher-priority stroke reveals lower-priority stroke with base width"
	state clearStrokeOfLayerKey: #simulation.
	self assert: box borderColor equals: Color red.
	self assert: box border width equals: 2.

	state removeLayerKey: #validation.
	self deny: state hasActiveLayers description: 'Removing final layer should leave no active layers'.
	self assert: box borderColor equals: Color black.
	self assert: box border width equals: 2.
	self assert: box border dashArray equals: #( 4 ).

	"Originally borderless shape restores noBorder cleanly"
	borderlessBox := RSBox new
		                 size: 20;
		                 color: Color gray;
		                 noBorder;
		                 yourself.
	canvas add: borderlessBox.
	borderlessState := OPRSAppearanceState forShape: borderlessBox.
	borderlessState
		setStrokeOfLayerKey: #validation
		priority: 100
		color: Color red
		width: nil.
	self assert: borderlessBox hasBorder description: 'Stroke highlight must add temporary border to borderless shape'.
	self assert: borderlessBox borderColor equals: Color red.
	self assert: borderlessBox border width equals: 1.
	borderlessState removeLayerKey: #validation.
	self deny: borderlessBox hasBorder description: 'Removing stroke highlight must restore noBorder'
]

{ #category : 'tests' }
OPRSAppearanceStateTest >> testReentrantBaseUpdatesPreserveBorderIdentityAndOverlays [

	| state originalBorder themeColor nilPresentCalled |
	originalBorder := box border.
	state := OPRSAppearanceState forShape: box.
	themeColor := Color red.
	state
		setStrokeOfLayerKey: #dynamic
		priority: 200
		color: [ themeColor ]
		width: 3.
	self assert: box border identicalTo: originalBorder.
	self assert: box borderColor equals: Color red.
	self assert: box border width equals: 3.

	"Re-entrant base updates write clean base attributes without detaching RSBorder or losing overlays"
	state withBaseAppearanceUpdateDo: [
			box color: Color paleBlue.
			state withBaseAppearanceUpdateDo: [
					originalBorder
						color: Color blue;
						width: 5;
						dashArray: #( 8 2 ) ] ].

	self assert: box border identicalTo: originalBorder.
	self assert: box color equals: Color paleBlue.
	self assert: box borderColor equals: Color red.
	self assert: box border width equals: 3.
	self assert: box border dashArray equals: #( 8 2 ).

	"Recompute re-evaluates dynamic color blocks cleanly"
	themeColor := Color green.
	state recompute.
	self assert: box borderColor equals: Color green.

	"Clearing overlay reveals updated base values"
	state removeLayerKey: #dynamic.
	self assert: box border identicalTo: originalBorder.
	self assert: box color equals: Color paleBlue.
	self assert: box borderColor equals: Color blue.
	self assert: box border width equals: 5.
	self assert: box border dashArray equals: #( 8 2 ).

	"Removing last layer inside base update clears captured base cleanly"
	state setFillOfLayerKey: #temp priority: 100 color: Color yellow.
	state withBaseAppearanceUpdateDo: [
			box color: Color cyan.
			state removeLayerKey: #temp ].
	self assert: box color equals: Color cyan.
	self deny: state hasActiveLayers description: 'Layer removed inside base update should remain cleared'.

	"Guard on nil shape does not evaluate block"
	nilPresentCalled := false.
	OPRSAppearanceState forShape: nil ifPresent: [ :found | nilPresentCalled := true ].
	self deny: nilPresentCalled description: 'forShape:ifPresent: on nil must be a no-op'
]

{ #category : 'tests' }
OPRSAppearanceStateTest >> testSelectionAndHighlightInterleavingInBothOrders [

	| state selectable |
	selectable := OPRSSelectable highlightBorderColorBlue.
	box @ selectable.
	state := OPRSAppearanceState forShape: box.

	"Order 1: Highlight -> Select -> Unhighlight -> Deselect"
	state
		setStrokeOfLayerKey: #simulation
		priority: 300
		color: Color green
		width: 3.
	selectable announceHighlight: box source: canvas.
	self assert: box borderColor equals: OPRSTheme current selectionColor.

	state removeLayerKey: #simulation.
	self assert: box borderColor equals: OPRSTheme current selectionColor.
	self assert: box border width equals: 2.

	selectable announceUnHightlight: box source: canvas.
	self assert: box borderColor equals: Color black.
	self assert: box border width equals: 2.

	"Order 2: Select -> Highlight -> Deselect -> Unhighlight"
	selectable announceHighlight: box source: canvas.
	state
		setStrokeOfLayerKey: #simulation
		priority: 300
		color: Color green
		width: 3.
	self assert: box borderColor equals: OPRSTheme current selectionColor.

	selectable announceUnHightlight: box source: canvas.
	self assert: box borderColor equals: Color green.
	self assert: box border width equals: 3.

	state removeLayerKey: #simulation.
	self assert: box borderColor equals: Color black.
	self assert: box border width equals: 2
]

{ #category : 'tests' }
OPRSAppearanceStateTest >> testWidthOnlyStrokeOnBorderlessShapeUsesThemeInkColor [

	| darkTheme borderlessBox state |
	darkTheme := OPRSStubDarkTheme new.
	borderlessBox := RSBox new
		                 size: 30;
		                 color: Color white;
		                 noBorder;
		                 yourself.
	canvas add: borderlessBox.
	state := OPRSAppearanceState forShape: borderlessBox.

	OPRSTheme use: darkTheme during: [
			state
				setStrokeOfLayerKey: #widthOnly
				priority: 200
				color: nil
				width: 3.
			self assert: borderlessBox borderColor equals: darkTheme inkColor.
			self assert: borderlessBox border width equals: 3 ]
]
