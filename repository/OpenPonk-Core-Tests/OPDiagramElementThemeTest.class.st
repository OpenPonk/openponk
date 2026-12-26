"
Tests OPDiagramElement, OPDiagram, OPTColored traits, OPLabel, OPNote, and OPBoundary theme resolution, live switching, and canonical persistence invariants across light and dark themes.
"
Class {
	#name : 'OPDiagramElementThemeTest',
	#superclass : 'TestCase',
	#category : 'OpenPonk-Core-Tests-DiagramElements',
	#package : 'OpenPonk-Core-Tests',
	#tag : 'DiagramElements'
}

{ #category : 'tests' }
OPDiagramElementThemeTest >> testColoredTraitsCanonicalVsRenderedAndLiveThemeSwitch [

	| lightTheme darkTheme canvas diagram fillNode borderNode fontNode strokeEdge fillSelectable borderSelectable markerShape |
	lightTheme := OPDiagramTheme light.
	darkTheme := OPDiagramTheme dark.
	self should: [ OPTestRawColoredShape new color ] raise: ShouldBeImplemented.
	self should: [ OPTestRawColoredShape new renderedColor ] raise: ShouldBeImplemented.

	canvas := RSCanvas new.
	canvas @ OPRSSelectableCanvas.
	diagram := OPOpenPonkDiagram new.
	diagram canvas: canvas.
	fillNode := OPTestColoredFillShape in: diagram.
	borderNode := OPTestBorderColoredShape in: diagram.
	fontNode := OPTestColoredFontLabel in: diagram.
	strokeEdge := (OPTestColoredStrokeEdge in: diagram)
		              source: fillNode;
		              target: borderNode;
		              yourself.

	OPDiagramTheme use: lightTheme during: [
			fillNode renderIn: canvas.
			borderNode renderIn: canvas.
			fontNode renderIn: canvas.
			strokeEdge renderIn: canvas.

			self assert: fillNode fillColor equals: Color white.
			self assert: fillNode roassalShape color equals: Color white.
			self assert: borderNode strokeColor equals: Color black.
			self assert: borderNode roassalShape borderColor equals: Color black.
			self assert: fontNode fontColor equals: Color black.
			self assert: fontNode roassalShape color equals: Color black.
			self assert: strokeEdge strokeColor equals: Color black.
			self assert: strokeEdge roassalShape color equals: Color black.

			fillSelectable := fillNode roassalShape propertyAt: OPRSSelectable.
			borderSelectable := borderNode roassalShape propertyAt: OPRSSelectable.
			fillSelectable announceHighlight: fillNode roassalShape source: canvas.
			borderSelectable announceHighlight: borderNode roassalShape source: canvas ].

	OPDiagramTheme use: darkTheme during: [
			diagram updateRenderFromTheme.
			"Canonical accessors remain in light space"
			self assert: fillNode fillColor equals: Color white.
			self assert: borderNode strokeColor equals: Color black.
			self assert: fontNode fontColor equals: Color black.
			self assert: strokeEdge strokeColor equals: Color black.
			"Non-selected elements update immediately"
			self assert: fontNode roassalShape color equals: darkTheme textColor.
			self assert: strokeEdge roassalShape color equals: darkTheme inkColor.
			markerShape := strokeEdge roassalShape markerEnd instVarNamed: #shape.
			self assert: markerShape color equals: darkTheme surfaceColor.
			self assert: markerShape borderColor equals: darkTheme inkColor.
			"Selected elements restore the NEW dark theme colors when unhighlighted"
			fillSelectable announceUnHightlight: fillNode roassalShape source: canvas.
			borderSelectable announceUnHightlight: borderNode roassalShape source: canvas.
			self assert: fillNode roassalShape color equals: darkTheme surfaceColor.
			self assert: borderNode roassalShape borderColor equals: darkTheme inkColor ].

	"Custom local colors remain canonical while rendered colors adapt"
	OPDiagramTheme use: darkTheme during: [
			fillNode fillColor: Color paleBlue.
			borderNode strokeColor: Color blue.
			fontNode fontColor: Color red.
			strokeEdge strokeColor: Color darkGray.
			self assert: fillNode fillColor equals: Color paleBlue.
			self assert: fillNode roassalShape color equals: (darkTheme adaptFillColor: Color paleBlue).
			self assert: borderNode borderColor equals: Color blue.
			self assert: borderNode roassalShape borderColor equals: (darkTheme adaptStrokeColor: Color blue).
			self assert: fontNode fontColor equals: Color red.
			self assert: fontNode roassalShape color equals: (darkTheme adaptFontColor: Color red).
			self assert: strokeEdge strokeColor equals: Color darkGray.
			self assert: strokeEdge roassalShape color equals: (darkTheme adaptStrokeColor: Color darkGray) ]
]

{ #category : 'tests' }
OPDiagramElementThemeTest >> testDarkRenderingPreservesCanonicalLocalStyleAndStonSerialization [

	| darkTheme canvas diagram note boundary label stonString restored restoredNote restoredBoundary restoredLabel |
	darkTheme := OPDiagramTheme dark.
	canvas := RSCanvas new.
	diagram := OPOpenPonkDiagram new.
	diagram canvas: canvas.
	note := OPNote in: diagram.
	note
		text: 'Persisted note';
		fillColor: Color paleYellow;
		strokeColor: Color black.
	boundary := OPBoundary in: diagram.
	boundary
		name: 'Persisted boundary';
		fillColor: Color white;
		strokeColor: Color blue.
	label := OPTestLabel in: diagram.
	label stylePropertyNamed: #fontColor put: Color black.

	OPDiagramTheme use: darkTheme during: [
			note renderIn: canvas.
			boundary renderIn: canvas.
			label renderIn: canvas.
			self assert: note roassalShape color equals: Color transparent.
			self assert: note attachedElementShapes first color equals: (darkTheme adaptFillColor: Color paleYellow).
			self assert: boundary roassalShape color equals: darkTheme surfaceColor.
			self assert: boundary roassalShape borderColor equals: (darkTheme adaptStrokeColor: Color blue).
			self assert: label roassalShape color equals: darkTheme textColor.

			self assert: (note localStyle at: #fillColor) equals: Color paleYellow.
			self assert: (note localStyle at: #strokeColor) equals: Color black.
			self assert: (boundary localStyle at: #fillColor) equals: Color white.
			self assert: (boundary localStyle at: #strokeColor) equals: Color blue.
			self assert: (label localStyle at: #fontColor) equals: Color black.

			stonString := STON toString: diagram ].

	restored := STON fromString: stonString.
	restoredNote := restored ownedElements detect: [ :each | each isKindOf: OPNote ].
	restoredBoundary := restored ownedElements detect: [ :each | each isKindOf: OPBoundary ].
	restoredLabel := restored ownedElements detect: [ :each | each isKindOf: OPTestLabel ].
	self assert: restoredNote fillColor equals: Color paleYellow.
	self assert: restoredNote strokeColor equals: Color black.
	self assert: restoredBoundary fillColor equals: Color white.
	self assert: restoredBoundary strokeColor equals: Color blue.
	self assert: restoredLabel fontColor equals: Color black
]

{ #category : 'tests' }
OPDiagramElementThemeTest >> testDiagramThemeDelegationAndPerDiagramOverrideIsolation [

	| lightTheme darkTheme diagramA diagramB childA nestedChildA orphan canvasA edgeA sourceA targetA markerShape |
	lightTheme := OPDiagramTheme light.
	darkTheme := OPDiagramTheme dark.
	diagramA := OPOpenPonkDiagram new.
	diagramB := OPOpenPonkDiagram new.
	childA := OPTestBoundNode in: diagramA.
	nestedChildA := OPTestLabel in: childA.
	orphan := OPTestLabel new.

	OPDiagramTheme use: lightTheme during: [
			self assert: orphan diagramTheme equals: lightTheme.
			self assert: diagramA diagramTheme equals: lightTheme.
			self assert: nestedChildA diagramTheme equals: lightTheme.

			"Unrendered diagram updateRenderFromTheme is a safe no-op"
			diagramA updateRenderFromTheme.

			canvasA := RSCanvas new.
			diagramA canvas: canvasA.
			sourceA := OPTestBoundNode in: diagramA.
			targetA := OPTestBoundNode in: diagramA.
			edgeA := (OPTestColoredStrokeEdge in: diagramA)
				         source: sourceA;
				         target: targetA;
				         yourself.
			sourceA renderIn: canvasA.
			targetA renderIn: canvasA.
			edgeA renderIn: canvasA.

			diagramA useDiagramTheme: darkTheme during: [
					self assert: diagramA diagramTheme equals: darkTheme.
					self assert: nestedChildA diagramTheme equals: darkTheme.
					self assert: diagramB diagramTheme equals: lightTheme.
					self assert: orphan diagramTheme equals: lightTheme.

					diagramA updateRenderFromTheme.
					self assert: edgeA roassalShape color equals: darkTheme inkColor.
					markerShape := edgeA roassalShape markerEnd instVarNamed: #shape.
					self assert: markerShape color equals: darkTheme surfaceColor ].

			self assert: diagramA diagramTheme equals: lightTheme.
			self assert: nestedChildA diagramTheme equals: lightTheme.

			self should: [ diagramA useDiagramTheme: darkTheme during: [ self error: 'abort' ] ] raise: Error.
			self assert: diagramA diagramTheme equals: lightTheme ]
]

{ #category : 'tests' }
OPDiagramElementThemeTest >> testLabelNoteAndBoundaryRenderAndUpdateAcrossThemes [

	| lightTheme darkTheme canvas diagram label note boundary sourceNode targetNode edge edgeLabel constraint noteLabeled boundaryLabeled noteTriangle |
	lightTheme := OPDiagramTheme light.
	darkTheme := OPDiagramTheme dark.
	canvas := RSCanvas new.
	diagram := OPOpenPonkDiagram new.
	diagram canvas: canvas.

	label := OPTestLabel in: diagram.
	note := OPNote in: diagram.
	note text: 'Note text'.
	boundary := OPBoundary in: diagram.
	boundary name: 'Boundary title'.
	"Unrendered element updateRenderFromTheme is a safe no-op; canonical accessors stay in light space"
	note updateRenderFromTheme.
	self assert: note color equals: Color paleYellow.
	self assert: note borderColor equals: Color black.
	self assert: boundary color equals: Color transparent.
	self assert: boundary borderColor equals: Color gray slightlyDarker.

	sourceNode := OPTestBoundNode in: diagram.
	sourceNode bounds: (OPNodeBounds withPosition: 0 @ 0 extent: 40 @ 40).
	targetNode := OPTestBoundNode in: diagram.
	targetNode bounds: (OPNodeBounds withPosition: 200 @ 0 extent: 40 @ 40).
	edge := (OPTestEdge in: diagram)
		        source: sourceNode;
		        target: targetNode;
		        yourself.
	edgeLabel := OPTestEdgeLabel in: edge.

	OPDiagramTheme use: lightTheme during: [
			label renderIn: canvas.
			note renderIn: canvas.
			boundary renderIn: canvas.
			sourceNode renderIn: canvas.
			targetNode renderIn: canvas.
			edge renderIn: canvas.
			edgeLabel renderIn: canvas.
			constraint := edgeLabel roassalShape propertyAt: OPRSAnchorConstraint.
			constraint alwaysShowGuideLine.

			noteTriangle := note attachedElementShapes last.
			noteLabeled := note instVarNamed: #labeled.
			boundaryLabeled := boundary instVarNamed: #labeled.

			self assert: label roassalShape color equals: lightTheme textColor.
			self assert: note attachedElementShapes first color equals: Color paleYellow.
			self assert: noteTriangle color equals: Color paleYellow slightlyDarker.
			self assert: noteTriangle borderColor equals: (Color black alphaMixed: 0.35 with: lightTheme surfaceColor).
			self
				assert: (noteLabeled labelShape shapes allSatisfy: [ :each | each color = lightTheme textColor ])
				description: 'Note text should use light theme textColor in light mode'.
			self assert: boundary roassalShape borderColor equals: lightTheme mutedInkColor.
			self
				assert: (boundaryLabeled labelShape shapes allSatisfy: [ :each | each color = lightTheme textColor ])
				description: 'Boundary text should use light theme textColor in light mode'.
			self assert: constraint guideLine color equals: lightTheme inkColor ].

	OPDiagramTheme use: darkTheme during: [
			diagram updateRenderFromTheme.

			self assert: label roassalShape color equals: darkTheme textColor.
			self assert: note attachedElementShapes first color equals: (darkTheme adaptFillColor: Color paleYellow).
			self assert: noteTriangle color equals: (darkTheme adaptFillColor: Color paleYellow) slightlyDarker.
			self assert: noteTriangle borderColor equals: (darkTheme inkColor alphaMixed: 0.35 with: darkTheme surfaceColor).
			self
				assert: (noteLabeled labelShape shapes allSatisfy: [ :each | each color = darkTheme textColor ])
				description: 'Note text must live-update to dark theme textColor'.
			self assert: boundary roassalShape borderColor equals: darkTheme mutedInkColor.
			self
				assert: (boundaryLabeled labelShape shapes allSatisfy: [ :each | each color = darkTheme textColor ])
				description: 'Boundary text must live-update to dark theme textColor'.
			self assert: constraint guideLine color equals: darkTheme inkColor.

			boundary strokeColor: Color blue.
			self assert: boundary strokeColor equals: Color blue.
			self assert: boundary roassalShape borderColor equals: (darkTheme adaptStrokeColor: Color blue) ]
]

{ #category : 'tests' }
OPDiagramElementThemeTest >> testUpdateRenderFromThemeRefreshesActiveResizeControlPointsAndAdornmentOverlays [

	| lightTheme darkTheme canvas diagram node target edge resizable selectable controlPoints adornment |
	lightTheme := OPDiagramTheme light.
	darkTheme := OPDiagramTheme dark.
	canvas := RSCanvas new.
	canvas @ OPRSSelectableCanvas.
	diagram := OPOpenPonkDiagram new.
	diagram canvas: canvas.
	node := OPTestBoundNode in: diagram.
	target := OPTestBoundNode in: diagram.
	edge := (OPTestColoredStrokeEdge in: diagram)
		        source: node;
		        target: target;
		        yourself.

	OPDiagramTheme use: lightTheme during: [
			node renderIn: canvas.
			target renderIn: canvas.
			edge renderIn: canvas.
			resizable := OPRSResizable new.
			node roassalShape @ resizable.
			selectable := node roassalShape propertyAt: OPRSSelectable.
			selectable highlightAdornments: [ :builder |
					builder
						addIconShape: (RSBox new
								 size: 8;
								 yourself)
						action: [ ].
					adornment := (builder instVarNamed: #adornments) first ].
			controlPoints := OPRSDraggableControlPoints new.
			edge roassalShape @ controlPoints.
			resizable showHandles: (RSMouseClick new
					 canvas: canvas;
					 shape: node roassalShape;
					 yourself).
			selectable announceHighlight: node roassalShape source: canvas.
			controlPoints showHandles ].

	OPDiagramTheme use: darkTheme during: [
			diagram updateRenderFromTheme.
			self assert: resizable handles first borderColor equals: darkTheme selectionColor translucent.
			self assert: resizable handles second color equals: darkTheme handleFillColor.
			self assert: resizable handles second borderColor equals: darkTheme handleBorderColor.
			self assert: adornment shape color equals: darkTheme adornmentBackgroundColor.
			self assert: adornment shape borderColor equals: darkTheme adornmentBorderColor.
			self assert: controlPoints midpointHandles first shape color equals: darkTheme handleFillColor.
			self assert: controlPoints midpointHandles first shape borderColor equals: darkTheme handleBorderColor ]
]
