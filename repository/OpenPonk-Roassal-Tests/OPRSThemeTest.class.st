"
Tests theme-provider delegation and light/dark color adaptation across Roassal overlays, markers, handles, adornments, anchor guidelines, and live label recoloring.
"
Class {
	#name : 'OPRSThemeTest',
	#superclass : 'TestCase',
	#category : 'OpenPonk-Roassal-Tests-Theme',
	#package : 'OpenPonk-Roassal-Tests',
	#tag : 'Theme'
}

{ #category : 'tests' }
OPRSThemeTest >> testActiveSelectionOverlaysRefreshColorsOnThemeChange [

	| lightTheme darkTheme canvas box hostSource hostTarget hostLine edgeLine resizable selectable controlPoints adornment anchor unrenderedHandle |
	lightTheme := OPRSTheme default.
	darkTheme := OPRSStubDarkTheme new.
	canvas := RSCanvas new.
	canvas @ OPRSSelectableCanvas.

	OPRSTheme use: lightTheme during: [
			box := RSBox new
				       extent: 60 @ 40;
				       translateTo: 0 @ 0;
				       yourself.
			hostSource := RSBox new
				              size: 20;
				              translateTo: 0 @ 100;
				              yourself.
			hostTarget := RSBox new
				              size: 20;
				              translateTo: 200 @ 100;
				              yourself.
			hostLine := RSPolyline new
				            from: hostSource;
				            to: hostTarget;
				            controlPoints: {
						            (0 @ 100).
						            (200 @ 100) };
				            yourself.
			canvas
				add: box;
				add: hostSource;
				add: hostTarget;
				add: hostLine.
			anchor := OPRSEdgeEndpointAnchor on: hostLine balance: 0.5.
			anchor addAnchorShapeToCanvas.
			edgeLine := RSPolyline new
				            from: box;
				            to: anchor anchorShape;
				            controlPoints: {
						            (0 @ 0).
						            (50 @ 50).
						            (100 @ 100) };
				            yourself.
			canvas add: edgeLine.

			resizable := OPRSResizable new.
			box @ resizable.
			selectable := OPRSSelectable highlightAdornments: [ :builder |
					              builder
						              addIconShape: (RSBox new
								               size: 8;
								               yourself)
						              action: [ ].
					              adornment := (builder instVarNamed: #adornments) first ].
			box @ selectable.
			controlPoints := OPRSDraggableControlPoints new.
			edgeLine @ controlPoints.

			resizable showHandles: (RSMouseClick new
					 canvas: canvas;
					 shape: box;
					 yourself).
			selectable announceHighlight: box source: canvas.
			controlPoints showHandles ].

	OPRSTheme use: darkTheme during: [
			unrenderedHandle := OPRSDraggableControlPointHandle new.
			unrenderedHandle updateColorsFromTheme.
			self assert: unrenderedHandle shape identicalTo: nil.

			resizable updateColorsFromTheme.
			selectable updateColorsFromTheme.
			controlPoints updateColorsFromTheme.

			self assert: resizable handles first borderColor equals: darkTheme selectionColor translucent.
			self assert: resizable handles second color equals: darkTheme handleFillColor.
			self assert: resizable handles second borderColor equals: darkTheme handleBorderColor.
			self assert: adornment shape color equals: darkTheme adornmentBackgroundColor.
			self assert: adornment shape borderColor equals: darkTheme adornmentBorderColor.
			self assert: controlPoints handles first shape color equals: darkTheme handleFillColor.
			self assert: controlPoints handles first shape borderColor equals: darkTheme handleBorderColor.
			self assert: controlPoints midpointHandles first shape color equals: darkTheme handleFillColor.
			self assert: controlPoints midpointHandles first shape borderColor equals: darkTheme handleBorderColor.
			self assert: controlPoints anchorHandles first shape color equals: darkTheme handleFillColor.
			self assert: controlPoints anchorHandles first shape borderColor equals: darkTheme anchorHandleBorderColor ]
]

{ #category : 'tests' }
OPRSThemeTest >> testAdornmentUsesThemeColorsAndRefreshesWhenShown [

	| lightTheme darkTheme canvas targetBox adornment |
	lightTheme := OPRSTheme default.
	darkTheme := OPRSStubDarkTheme new.
	canvas := RSCanvas new.
	targetBox := RSBox new
		             extent: 40 @ 30;
		             translateTo: 50 @ 50;
		             yourself.
	canvas add: targetBox.
	adornment := OPRSAdornment
		             withIconShape: (RSBox new
				              size: 8;
				              yourself)
		             action: [ ].
	adornment updateColorsFromTheme.

	OPRSTheme use: lightTheme during: [
			adornment
				showOnShape: targetBox
				horizontal: RSLocation new outer right
				vertical: RSLocation new inner top
				offset: 0 @ 0.
			self assert: adornment shape color equals: lightTheme adornmentBackgroundColor.
			self assert: adornment shape borderColor equals: lightTheme adornmentBorderColor ].

	adornment remove.
	OPRSTheme use: darkTheme during: [
			adornment
				showOnShape: targetBox
				horizontal: RSLocation new outer right
				vertical: RSLocation new inner top
				offset: 0 @ 0.
			self assert: adornment shape color equals: darkTheme adornmentBackgroundColor.
			self assert: adornment shape borderColor equals: darkTheme adornmentBorderColor ].

	OPRSTheme use: lightTheme during: [
			adornment updateColorsFromTheme.
			self assert: adornment shape color equals: lightTheme adornmentBackgroundColor.
			self assert: adornment shape borderColor equals: lightTheme adornmentBorderColor ].
	adornment remove
]

{ #category : 'tests' }
OPRSThemeTest >> testAnchorConstraintGuideLineUsesThemeColorsAndPreservesNoGuideLine [

	| lightTheme darkTheme canvas sourceBox targetBox line anchoredShape constraint hiddenConstraint |
	lightTheme := OPRSTheme default.
	darkTheme := OPRSStubDarkTheme new.
	canvas := RSCanvas new.
	sourceBox := RSBox new
		             size: 20;
		             translateTo: 0 @ 0;
		             yourself.
	targetBox := RSBox new
		             size: 20;
		             translateTo: 200 @ 0;
		             yourself.
	line := RSPolyline new
		        from: sourceBox;
		        to: targetBox;
		        controlPoints: {
				        (0 @ 0).
				        (200 @ 0) };
		        yourself.
	anchoredShape := RSBox new
		                 size: 10;
		                 yourself.
	canvas
		add: sourceBox;
		add: targetBox;
		add: line;
		add: anchoredShape.

	OPRSTheme use: lightTheme during: [
			constraint := OPRSAnchorConstraint new.
			self assert: constraint guideLine color equals: lightTheme mutedInkColor.
			constraint alwaysShowGuideLine.
			self assert: constraint guideLine color equals: lightTheme inkColor ].

	OPRSTheme use: darkTheme during: [
			constraint updateGuideLineColor.
			self assert: constraint guideLine color equals: darkTheme inkColor.
			constraint useGuideLine.
			self assert: constraint guideLine color equals: darkTheme mutedInkColor.
			constraint alwaysShowGuideLine.
			self assert: constraint guideLine color equals: darkTheme inkColor.
			constraint
				balance: 0.5;
				stick: anchoredShape on: line.
			self assert: constraint guideLine color equals: darkTheme inkColor ].
	constraint remove.

	OPRSTheme use: darkTheme during: [
			hiddenConstraint := OPRSAnchorConstraint new.
			hiddenConstraint noGuideLine.
			hiddenConstraint alwaysShowGuideLine.
			hiddenConstraint updateGuideLineColor.
			self assert: hiddenConstraint guideLine color equals: Color transparent ]
]

{ #category : 'tests' }
OPRSThemeTest >> testEmptyMarkerAndDiamondLetterAdaptToTheme [

	| lightTheme darkTheme emptyTriangle diamondComposite letterLabel line |
	lightTheme := OPRSTheme default.
	darkTheme := OPRSStubDarkTheme new.

	OPRSTheme use: lightTheme during: [
			emptyTriangle := OPRSMarkerBuilder triangle asEmptyMarker.
			self assert: (emptyTriangle instVarNamed: #shape) color equals: lightTheme surfaceColor.
			diamondComposite := OPRSMarkerBuilder diamondShapeWithLetter: $M.
			letterLabel := diamondComposite shapes second.
			self assert: letterLabel color equals: lightTheme surfaceColor ].

	OPRSTheme use: darkTheme during: [
			emptyTriangle := OPRSMarkerBuilder triangle asEmptyMarker.
			self assert: (emptyTriangle instVarNamed: #shape) color equals: darkTheme surfaceColor.
			diamondComposite := OPRSMarkerBuilder diamondShapeWithLetter: $M.
			letterLabel := diamondComposite shapes second.
			self assert: letterLabel color equals: darkTheme surfaceColor ].

	line := RSLine new
		        markerEnd: emptyTriangle;
		        yourself.
	OPRSTheme use: lightTheme during: [
			line color: lightTheme inkColor.
			self assert: (emptyTriangle instVarNamed: #shape) color equals: lightTheme surfaceColor.
			self assert: (emptyTriangle instVarNamed: #shape) borderColor equals: lightTheme inkColor ].

	OPRSTheme use: darkTheme during: [
			emptyTriangle shape color: darkTheme inkColor.
			self assert: (emptyTriangle instVarNamed: #shape) color equals: darkTheme surfaceColor.
			self assert: (emptyTriangle instVarNamed: #shape) borderColor equals: darkTheme inkColor ]
]

{ #category : 'tests' }
OPRSThemeTest >> testLabeledColorUpdatesRenderedSingleAndMultilineLabelsInPlace [

	| canvas singleBox singleLabeled wrappedBox wrappedLabeled initialWrappedShape |
	canvas := RSCanvas new.
	singleBox := RSBox new
		             size: 80;
		             yourself.
	canvas add: singleBox.
	singleLabeled := OPRSLabeled new
		                 text: 'Single';
		                 color: Color black;
		                 yourself.
	singleBox @ singleLabeled.
	self assert: singleLabeled labelShape color equals: Color black.
	singleLabeled color: Color white.
	self assert: singleLabeled labelShape color equals: Color white.

	wrappedBox := RSBox new
		              size: 80;
		              yourself.
	canvas add: wrappedBox.
	wrappedLabeled := OPRSLabeled new.
	wrappedLabeled shapeBuilder wrapStrategy: (RSWrapStrategy new wrapMaxWidth: 40).
	wrappedLabeled
		text: 'Multiple wrapped words';
		color: Color black.
	wrappedBox @ wrappedLabeled.
	initialWrappedShape := wrappedLabeled labelShape.
	self assert: initialWrappedShape isComposite description: 'Wrapped OPRSLabeled should produce a composite label shape'.
	wrappedLabeled color: Color yellow.
	self assert: wrappedLabeled labelShape identicalTo: initialWrappedShape.
	self
		assert: (initialWrappedShape shapes allSatisfy: [ :each | each color = Color yellow ])
		description: 'Recoloring OPRSLabeled must update all rendered child RSLabel shapes in place'
]

{ #category : 'tests' }
OPRSThemeTest >> testProviderDelegationResetAndScopedUseDuring [

	| originalProvider originalDefault darkTheme defaultTheme |
	originalProvider := OPRSTheme providerBlock.
	originalDefault := OPRSTheme instVarNamed: #defaultInstance.
	darkTheme := OPRSStubDarkTheme new.
	[
		OPRSTheme instVarNamed: #defaultInstance put: nil.
		OPRSTheme resetProvider.
		defaultTheme := OPRSTheme current.
		self assert: defaultTheme identicalTo: OPRSTheme default.
		self assert: defaultTheme surfaceColor equals: Color white.
		self assert: defaultTheme inkColor equals: Color black.
		self assert: defaultTheme mutedInkColor equals: Color gray slightlyDarker.
		self assert: defaultTheme selectionColor equals: Color blue.
		self assert: defaultTheme selectionBoxColor equals: (Color black alpha: 0.2).
		self assert: defaultTheme handleFillColor equals: Color white.
		self assert: defaultTheme handleBorderColor equals: Color blue.
		self assert: defaultTheme anchorHandleBorderColor equals: Color orange.
		self assert: defaultTheme alignmentLineColor equals: (Color lightOrange alpha: 0.8).
		self assert: defaultTheme adornmentBackgroundColor equals: Color white.
		self assert: defaultTheme adornmentBorderColor equals: Color lightGray.
		self assert: defaultTheme acceptColor equals: Color green.
		self assert: defaultTheme denyColor equals: Color red.

		OPRSTheme providerBlock: [ darkTheme ].
		self assert: OPRSTheme current identicalTo: darkTheme.

		OPRSTheme use: defaultTheme during: [ self assert: OPRSTheme current identicalTo: defaultTheme ].
		self assert: OPRSTheme current identicalTo: darkTheme.

		self should: [ OPRSTheme use: defaultTheme during: [ self error: 'boom' ] ] raise: Error.
		self assert: OPRSTheme current identicalTo: darkTheme ] ensure: [
			OPRSTheme providerBlock: originalProvider.
			OPRSTheme instVarNamed: #defaultInstance put: originalDefault ]
]

{ #category : 'tests' }
OPRSThemeTest >> testResizableAndControlPointAndAnchorHandlesAdaptToTheme [

	| darkTheme canvas sourceBox targetBox externalBox hostLine anchor childLine resizable handles cpInteraction cpHandle anchorHandle alignmentLines |
	darkTheme := OPRSStubDarkTheme new.
	canvas := RSCanvas new.
	sourceBox := RSBox new
		             extent: 40 @ 40;
		             translateTo: 0 @ 0;
		             yourself.
	targetBox := RSBox new
		             extent: 40 @ 40;
		             translateTo: 200 @ 0;
		             yourself.
	externalBox := RSBox new
		               extent: 20 @ 20;
		               translateTo: 100 @ 100;
		               yourself.
	canvas
		add: sourceBox;
		add: targetBox;
		add: externalBox.

	OPRSTheme use: darkTheme during: [
			resizable := OPRSResizable new.
			resizable onShape: sourceBox.
			resizable showHandles: (RSSelectionChangedEvent new
					 canvas: canvas;
					 yourself).
			handles := resizable handles.
			self assert: handles first borderColor equals: darkTheme selectionColor translucent.
			self assert: handles second color equals: darkTheme handleFillColor.
			self assert: handles second borderColor equals: darkTheme handleBorderColor.
			resizable removeHandles: nil.

			hostLine := OPRSPolyline new
				            attachPoint: OPRSOrthogonalBorderAttachPoint new;
				            controlPointsController: OPRSDraggableCPController new;
				            from: sourceBox;
				            to: targetBox;
				            controlPoints: {
						            (20 @ 0).
						            (100 @ 30).
						            (180 @ 0) };
				            yourself.
			canvas add: hostLine.
			hostLine update.
			cpInteraction := OPRSDraggableControlPoints new.
			hostLine addInteraction: cpInteraction.
			cpInteraction showHandles.
			cpHandle := cpInteraction handles first.
			self assert: cpHandle shape color equals: darkTheme handleFillColor.
			self assert: cpHandle shape borderColor equals: darkTheme handleBorderColor.
			cpInteraction remove.

			anchor := OPRSEdgeEndpointAnchor on: hostLine balance: 0.25.
			childLine := OPRSPolyline new
				             attachPoint: OPRSOrthogonalBorderAttachPoint new;
				             controlPointsController: OPRSDraggableCPController new;
				             from: externalBox;
				             to: anchor anchorShape;
				             yourself.
			canvas add: childLine.
			childLine update.
			cpInteraction := OPRSDraggableControlPoints new.
			childLine addInteraction: cpInteraction.
			cpInteraction showHandles.
			anchorHandle := cpInteraction anchorHandles first.
			self assert: anchorHandle shape color equals: darkTheme handleFillColor.
			self assert: anchorHandle shape borderColor equals: darkTheme anchorHandleBorderColor.
			anchorHandle showAlignmentLineFrom: 100 @ 0 to: 100 @ 100.
			alignmentLines := canvas shapes select: [ :each | (each isKindOf: RSLine) and: [ each color = darkTheme alignmentLineColor ] ].
			self assert: alignmentLines size equals: 1.
			cpInteraction remove ]
]

{ #category : 'tests' }
OPRSThemeTest >> testSelectableAndSelectableCanvasAdaptDynamicallyToTheme [

	| lightTheme darkTheme canvas selectableCanvas borderBox fillBox borderSelectable fillSelectable elasticBox |
	lightTheme := OPRSTheme default.
	darkTheme := OPRSStubDarkTheme new.
	canvas := RSCanvas new.
	borderBox := RSBox new
		             size: 30;
		             color: Color white;
		             borderColor: Color black;
		             yourself.
	fillBox := RSBox new
		           size: 30;
		           color: Color white;
		           yourself.
	canvas
		add: borderBox;
		add: fillBox.

	OPRSTheme use: lightTheme during: [
			selectableCanvas := OPRSSelectableCanvas new.
			canvas @ selectableCanvas.
			borderSelectable := OPRSSelectable highlightBorderColorBlue.
			fillSelectable := OPRSSelectable highlightColorBlue.
			borderBox @ borderSelectable.
			fillBox @ fillSelectable.
			self assert: selectableCanvas color equals: lightTheme selectionBoxColor.
			self assert: selectableCanvas defaultBox color equals: lightTheme selectionBoxColor ].

	OPRSTheme use: darkTheme during: [
			self assert: selectableCanvas color equals: darkTheme selectionBoxColor.
			self assert: selectableCanvas defaultBox color equals: darkTheme selectionBoxColor.
			self assert: selectableCanvas defaultBox borderColor equals: darkTheme selectionColor.
			elasticBox := selectableCanvas createElasticBox: (RSMouseLeftDragStart new
					               canvas: canvas;
					               yourself).
			self assert: elasticBox color equals: darkTheme selectionBoxColor.
			self assert: elasticBox borderColor equals: darkTheme selectionColor.
			elasticBox remove.

			borderSelectable announceHighlight: borderBox source: canvas.
			self assert: borderBox border color equals: darkTheme selectionColor.
			borderSelectable announceUnHightlight: borderBox source: canvas.

			fillSelectable announceHighlight: fillBox source: canvas.
			self assert: fillBox color equals: darkTheme selectionColor.
			fillSelectable announceUnHightlight: fillBox source: canvas ]
]

{ #category : 'tests' }
OPRSThemeTest >> testSelectionDraggableAndAcceptDenyFeedbackAdaptToTheme [

	| darkTheme canvas draggedBox neighborBox line acceptFeedback denyFeedback dragInteraction alignmentLines |
	darkTheme := OPRSStubDarkTheme new.
	canvas := RSCanvas new.
	canvas @ OPRSSelectableCanvas.
	draggedBox := RSBox new
		              extent: 40 @ 40;
		              translateTo: 100 @ 100;
		              yourself.
	neighborBox := RSBox new
		               extent: 40 @ 40;
		               translateTo: 200 @ 102;
		               yourself.
	line := RSLine new
		        from: draggedBox;
		        to: neighborBox;
		        color: Color black;
		        yourself.
	canvas
		add: draggedBox;
		add: neighborBox;
		add: line.
	dragInteraction := OPRSSelectionDraggable thatDoesNotDragAnyInnerShapes.
	draggedBox @ dragInteraction.
	neighborBox @ OPRSSelectionDraggable thatDoesNotDragAnyInnerShapes.

	OPRSTheme use: darkTheme during: [
			acceptFeedback := OPRSAcceptDenyFeedbackBuilder acceptFeedbackFor: line.
			self assert: line color equals: darkTheme acceptColor.
			acceptFeedback remove.
			denyFeedback := OPRSAcceptDenyFeedbackBuilder denyFeedbackFor: line.
			self assert: line color equals: darkTheme denyColor.
			denyFeedback remove.

			canvas propertyAt: #selectedShapes put: { draggedBox }.
			draggedBox announce: (RSMouseDragStart new
					 shape: draggedBox;
					 canvas: canvas;
					 position: draggedBox position;
					 yourself).
			draggedBox announce: (RSMouseDragging new
					 shape: draggedBox;
					 canvas: canvas;
					 step: 0 @ 0;
					 yourself).
			alignmentLines := canvas shapes select: [ :each | (each isKindOf: RSLine) and: [ each color = darkTheme alignmentLineColor ] ].
			self denyEmpty: alignmentLines.
			draggedBox announce: (RSMouseDragEnd new
					 shape: draggedBox;
					 canvas: canvas;
					 position: draggedBox position;
					 yourself) ]
]
