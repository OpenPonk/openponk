Class {
	#name : 'OPCanvasPresenterTest',
	#superclass : 'OPAbstractUITest',
	#category : 'OpenPonk-Spec-Tests-Windows',
	#package : 'OpenPonk-Spec-Tests',
	#tag : 'Windows'
}

{ #category : 'running' }
OPCanvasPresenterTest >> tearDown [
	(self currentWorld submorphs select: [ :each | each isKindOf: GrowlMorph ])
		do: [ :each | each delete ].
	super tearDown
]

{ #category : 'tests' }
OPCanvasPresenterTest >> testCanvasInitializesAndRefreshesThemeOnOPThemeChangedAndRSThemeChangedEvent [

	| editor canvasPresenter project container diagram projectController diagramController boundaryController unhighlightedBoundaryController highlighter |
	editor := OPEditor new.
	canvasPresenter := editor canvasPresenter.
	project := OPProject new.
	container := OPTestContainerModel new.
	project addModel: container.
	diagram := OPOpenPonkDiagram forModelElement: container.
	project addDiagram: diagram.
	projectController := OPProjectController forProject: project.
	diagramController := OPTestDiagramController new.
	projectController addDiagramController: diagramController.
	diagramController
		model: container;
		diagramElement: diagram.
	canvasPresenter attachController: diagramController.
	highlighter := OPDiagramHighlighter on: diagramController.
	boundaryController := nil.
	unhighlightedBoundaryController := nil.

	OPDiagramTheme use: OPDiagramTheme light during: [
			boundaryController := diagramController showWithoutDependentInDiagramModel: OPBoundary new.
			boundaryController diagramElement fillColor: Color paleBlue.
			unhighlightedBoundaryController := diagramController showWithoutDependentInDiagramModel: OPBoundary new.
			unhighlightedBoundaryController diagramElement fillColor: Color paleBlue.
			canvasPresenter initializeCanvas: canvasPresenter canvas.
			self assert: canvasPresenter canvas color equals: OPDiagramTheme light canvasColor.
			self assert: unhighlightedBoundaryController roassalShape color equals: Color paleBlue.
			highlighter highlightFillOfController: boundaryController color: Color yellow.
			self assert: boundaryController roassalShape color equals: Color yellow ].

	OPDiagramTheme use: OPDiagramTheme dark during: [
			OPDiagramTheme announceThemeChanged.
			self assert: canvasPresenter canvas color equals: OPDiagramTheme dark canvasColor.
			self assert: unhighlightedBoundaryController roassalShape color equals: (OPDiagramTheme dark adaptFillColor: Color paleBlue).
			highlighter clearAll.
			self assert: boundaryController roassalShape color equals: (OPDiagramTheme dark adaptFillColor: Color paleBlue) ].

	OPDiagramTheme use: OPDiagramTheme light during: [
			canvasPresenter canvas announce: RSThemeChangedEvent new.
			self assert: canvasPresenter canvas color equals: OPDiagramTheme light canvasColor.
			self assert: unhighlightedBoundaryController roassalShape color equals: Color paleBlue ].

	canvasPresenter unsubscribeFromThemeChanges.
	OPDiagramTheme use: OPDiagramTheme dark during: [
			OPDiagramTheme announceThemeChanged.
			self assert: canvasPresenter canvas color equals: OPDiagramTheme light canvasColor ]
]

{ #category : 'tests' }
OPCanvasPresenterTest >> testCommandContextAndDefaultExportFolderAndZoom [

	| project container testCanvas diagram projectController diagramController workbench presenter diagramFile zoomed extentChanged |
	project := OPProject new.
	container := OPTestContainerModel new.
	project addModel: container.
	testCanvas := RSCanvas new.
	diagram := OPOpenPonkDiagram forModelElement: container.
	diagram canvas: testCanvas.
	project addDiagram: diagram.
	projectController := OPProjectController forProject: project.
	workbench := OPWorkbench new.
	workbench instVarNamed: #projectController put: projectController.
	projectController workbench: workbench.
	diagramController := OPTestDiagramController new.
	projectController addDiagramController: diagramController.
	presenter := OPCanvasPresenter new
		             canvas: testCanvas;
		             yourself.
	diagramController
		model: container;
		diagramElement: diagram;
		canvasPresenter: presenter.
	presenter attachController: diagramController.
	diagramController showInDiagramModel: (container add: OPTestEntityModel new).
	diagramFile := FileSystem workingDirectory / 'dummy.opp'.
	project storageFile: diagramFile.
	presenter owner: (OPEditor new
			 instVarNamed: #workbench put: workbench;
			 yourself).
	self assert: presenter defaultExportFolder equals: FileSystem workingDirectory.
	self assert: presenter createCommandContext class equals: OPRoassalShapeContext.
	zoomed := false.
	extentChanged := false.
	presenter whenZoomChanged: [ :evt | zoomed := true ].
	presenter whenExtentChangedDo: [ :evt | extentChanged := true ].
	presenter zoom: 1.5.
	self assert: presenter zoom closeTo: 1.5.
	self assert: zoomed description: 'Changing zoom scale should invoke whenZoomChanged callback'.
	presenter zoom: 100.
	self assert: presenter zoom closeTo: 7.0.
	presenter zoomToFit.
	presenter signalUpdate
]

{ #category : 'tests' }
OPCanvasPresenterTest >> testDefaultCallbacksDoNotErrorBeforeRegistration [

	| presenter |
	presenter := OPCanvasPresenter new.
	presenter zoom: 1.25.
	presenter canvas announce: (RSExtentChangedEvent new
			 canvas: presenter canvas;
			 yourself).
	self assert: presenter zoom closeTo: 1.25 precision: 0.001
]

{ #category : 'tests' }
OPCanvasPresenterTest >> testDefaultExportFileNameUsesSanitizer [
	| canvasPresenter diagramController viewModel |
	canvasPresenter := OPCanvasPresenter new.
	diagramController := Mock new.
	viewModel := Mock new.
	canvasPresenter diagramController: diagramController.
	diagramController stub viewModel willReturn: viewModel.
	viewModel stub nameOfModel willReturn: 'My Diagram / Invalid * Name'.

	self
		assert: (canvasPresenter defaultExportFileNameWithExtension: 'svg')
		equals: (FileNameSanitizer sanitize: 'My Diagram / Invalid * Name') , '.svg'
]

{ #category : 'tests' }
OPCanvasPresenterTest >> testExportAsPdfPngAndSvg [

	| editor canvasPresenter project container diagram projectController diagramController entity tempPdfFile tempPngFile tempDirectPngFile tempSvgFile mockDiagramDialog mockRasterDialog storedPdfAction storedPngAction storedSvgAction |
	storedPdfAction := nil.
	storedPngAction := nil.
	storedSvgAction := nil.

	editor := OPEditor new.
	canvasPresenter := editor canvasPresenter.
	project := OPProject new.
	container := OPTestContainerModel new.
	project addModel: container.
	diagram := OPOpenPonkDiagram forModelElement: container.
	project addDiagram: diagram.
	projectController := OPProjectController forProject: project.
	diagramController := OPTestDiagramController new.
	projectController addDiagramController: diagramController.
	diagramController
		model: container;
		diagramElement: diagram.
	canvasPresenter attachController: diagramController.
	entity := OPTestEntityModel new.
	container add: entity.
	diagramController showInDiagramModel: entity.

	tempPdfFile := FileLocator temp / ('openponk-test-{1}.pdf' format: { UUID new asString }).
	tempPngFile := FileLocator temp / ('openponk-test-{1}.png' format: { UUID new asString }).
	tempDirectPngFile := FileLocator temp / ('openponk-test-direct-{1}.png' format: { UUID new asString }).
	tempSvgFile := FileLocator temp / ('openponk-test-{1}.svg' format: { UUID new asString }).

	[
		canvasPresenter exportAsPng: tempDirectPngFile.
		self assert: tempDirectPngFile exists description: 'exportAsPng: must write a PNG file'.

		mockDiagramDialog := Mock new.
		(OPExportDiagramDialog stub newApplication: canvasPresenter application) willReturn: mockDiagramDialog.
		mockDiagramDialog stub title: Any.
		mockDiagramDialog stub nameText: Any.
		mockDiagramDialog stub defaultFolder: Any.
		mockDiagramDialog stub extensions: Any named: Any.
		(mockDiagramDialog stub okAction: Any) will: [ :action | storedPdfAction := action ].
		mockDiagramDialog stub openModal will: [ storedPdfAction value: tempPdfFile value: OPDiagramTheme light ].
		canvasPresenter exportAsPdf.
		self assert: tempPdfFile exists description: 'exportAsPdf must export a PDF file on dialog confirmation'.

		(mockDiagramDialog stub okAction: Any) will: [ :action | storedSvgAction := action ].
		mockDiagramDialog stub openModal will: [ storedSvgAction value: tempSvgFile value: OPDiagramTheme dark ].
		canvasPresenter exportAsSvg.
		self assert: tempSvgFile exists description: 'exportAsSvg must export an SVG file on dialog confirmation'.

		mockRasterDialog := Mock new.
		(OPExportDiagramRasterDialog stub newApplication: canvasPresenter application) willReturn: mockRasterDialog.
		mockRasterDialog stub title: Any.
		mockRasterDialog stub nameText: Any.
		mockRasterDialog stub defaultFolder: Any.
		mockRasterDialog stub extensions: Any named: Any.
		(mockRasterDialog stub okAction: Any) will: [ :action | storedPngAction := action ].
		mockRasterDialog stub openModal will: [ storedPngAction value: tempPngFile value: 1.5 value: OPDiagramTheme light ].
		canvasPresenter exportAsPng.
		self assert: tempPngFile exists description: 'exportAsPng must export a PNG file on dialog confirmation' ] ensure: [
			tempPdfFile ensureDelete.
			tempPngFile ensureDelete.
			tempDirectPngFile ensureDelete.
			tempSvgFile ensureDelete ]
]

{ #category : 'tests' }
OPCanvasPresenterTest >> testExportAsPdfPngAndSvgCleansUpGrowlMorphs [
	| isolatedTest |
	isolatedTest := self class selector: #testExportAsPdfPngAndSvg.
	isolatedTest runCase.
	self assertEmpty: (self currentWorld submorphs select: [ :each | each isKindOf: GrowlMorph ])
]

{ #category : 'tests' }
OPCanvasPresenterTest >> testExportWithCleanCanvasSuspendsAndRestoresActiveHighlights [

	| canvasPresenter project container diagram projectController diagramController boundaryController shape highlighter observedFill observedBorder |
	canvasPresenter := OPCanvasPresenter new.
	project := OPProject new.
	container := OPTestContainerModel new.
	project addModel: container.
	diagram := OPOpenPonkDiagram forModelElement: container.
	project addDiagram: diagram.
	projectController := OPProjectController forProject: project.
	diagramController := OPTestDiagramController new.
	projectController addDiagramController: diagramController.
	diagramController
		model: container;
		diagramElement: diagram.
	canvasPresenter attachController: diagramController.
	observedFill := nil.
	observedBorder := nil.

	OPDiagramTheme use: OPDiagramTheme light during: [
			boundaryController := diagramController showWithoutDependentInDiagramModel: OPBoundary new.
			boundaryController diagramElement fillColor: Color paleBlue.
			shape := boundaryController roassalShape.
			highlighter := OPDiagramHighlighter on: diagramController.
			highlighter
				highlightFillOfController: boundaryController color: Color yellow;
				highlightStrokeOfController: boundaryController color: Color red width: 3.

			canvasPresenter exportWithCleanCanvasDo: [
					observedFill := shape color.
					observedBorder := shape borderColor ].

			self assert: observedFill equals: Color paleBlue.
			self assert: observedBorder equals: OPDiagramTheme light mutedInkColor.
			self assert: shape color equals: Color yellow.
			self assert: shape borderColor equals: Color red.
			self assert: shape border width equals: 3 ]
]

{ #category : 'tests' }
OPCanvasPresenterTest >> testExportWithCleanCanvasUnhighlightsAndRestoresSelectionAndHandles [

	| canvasPresenter canvas shape resizable selectable mockController originalBorder highlightedBorder initialHandles wasExported |
	canvasPresenter := OPCanvasPresenter new.
	canvas := canvasPresenter canvas.

	mockController := Mock new.
	canvasPresenter diagramController: mockController.
	mockController stub canvasPresenter willReturn: canvasPresenter.
	mockController stub canvas willReturn: canvas.
	mockController stub selectedShapes: Any onPosition: Any.

	shape := RSBox new
		         size: 80;
		         color: Color white;
		         borderColor: Color black;
		         yourself.
	canvas add: shape.
	shape @ OPRSSelectable.
	shape @ OPRSResizable.

	selectable := shape propertyAt: OPRSSelectable.
	selectable highlightBorderColor: Color blue.
	resizable := shape propertyAt: OPRSResizable.
	originalBorder := shape border copy.

	(canvas propertyAt: OPRSSelectableCanvas) selectShapes: (RSGroup with: shape) byEvent: (RSMouseClick new
			 canvas: canvas;
			 position: shape position;
			 yourself).
	resizable showHandles: (OPRSSelectionEndEvent new
			 canvas: canvas;
			 selectedShapes: (RSGroup with: shape);
			 originalEvent: (RSMouseClick new
					  canvas: canvas;
					  position: shape position;
					  yourself);
			 yourself).
	selectable doHighlightShapes: { shape }.

	highlightedBorder := shape border copy.
	self deny: highlightedBorder color equals: originalBorder color.
	self denyEmpty: resizable handles.

	initialHandles := resizable handles copy.
	self assertCollection: canvas shapes includesAll: initialHandles.

	mockController stub selectedElements willReturn: (RSGroup with: shape).
	(mockController stub withoutHighlightsDo: Any) will: [ :exportBlock | exportBlock value ].
	(mockController stub withoutSelectionDo: Any) will: [ :exportBlock |
			| previousElements |
			previousElements := RSGroup with: shape.
			(shape propertyAt: OPRSSelectable) unhighlightRecordedShapes: canvas.
			(canvas propertyAt: OPRSSelectableCanvas) selectShapes: RSGroup new byEvent: (RSMouseClick new
					 canvas: canvas;
					 position: 0 @ 0;
					 yourself).
			[ exportBlock value ] ensure: [
					(shape propertyAt: OPRSSelectable) doHighlightShapes: previousElements.
					(canvas propertyAt: OPRSSelectableCanvas) selectShapes: previousElements byEvent: (RSMouseClick new
							 canvas: canvas;
							 position: shape position;
							 yourself) ] ].

	wasExported := false.
	canvasPresenter exportWithCleanCanvasDo: [
			wasExported := true.
			self assert: shape border color equals: originalBorder color.
			self assert: resizable handles identicalTo: nil.
			self denyCollection: canvas shapes includesAny: initialHandles ].

	self assert: wasExported description: 'Export block was not executed'.
	self assert: shape border color equals: highlightedBorder color.
	self assert: resizable handles size equals: initialHandles size.
	self assertCollection: canvas shapes includesAll: resizable handles.
	mockController should receive withoutSelectionDo: Any.
	mockController should receive withoutHighlightsDo: Any
]

{ #category : 'tests' }
OPCanvasPresenterTest >> testInitializeCanvasDoesNotDuplicateScrollBarAnimationsOnRepeatedZoom [

	| presenter canvas |
	presenter := OPCanvasPresenter new.
	canvas := presenter canvas.
	canvas extent: 200 @ 200.
	canvas add: (RSBox new
			 size: 40;
			 yourself).
	5 timesRepeat: [
			presenter zoom: 1.25.
			presenter zoom: 1.0 ].
	self assert: canvas animations size equals: 1
]

{ #category : 'tests' }
OPCanvasPresenterTest >> testStandaloneCanvasFallbacksAndCallbacks [

	| editor canvasPresenter window extentChanged project container diagram projectController diagramController entity standaloneExecuted |
	editor := OPEditor new.
	canvasPresenter := editor canvasPresenter.
	window := editor open.
	[
		self assert: canvasPresenter workbench identicalTo: nil.
		self assert: canvasPresenter defaultExportFolder equals: FileSystem workingDirectory.
		self assert: (canvasPresenter defaultExportFileNameWithExtension: 'pdf') equals: 'diagram.pdf'.

		extentChanged := false.
		canvasPresenter whenExtentChangedDo: [ :event | extentChanged := true ].
		canvasPresenter canvas announce: (RSExtentChangedEvent new
				 canvas: canvasPresenter canvas;
				 yourself).
		self assert: extentChanged description: 'Canvas extent change should invoke whenExtentChangedDo: callback'.

		canvasPresenter zoom: 2.0.
		self assert: canvasPresenter zoom closeTo: 2.0.
		canvasPresenter zoomToFit.
		self assert: canvasPresenter zoom closeTo: 1.0.

		standaloneExecuted := false.
		canvasPresenter exportWithCleanCanvasDo: [ standaloneExecuted := true ].
		self
			assert: standaloneExecuted
			description: 'exportWithCleanCanvasDo: must execute block directly when diagramController is nil'.

		project := OPProject new.
		container := OPTestContainerModel new.
		project addModel: container.
		diagram := OPOpenPonkDiagram forModelElement: container.
		project addDiagram: diagram.
		projectController := OPProjectController forProject: project.
		diagramController := OPTestDiagramController new.
		projectController addDiagramController: diagramController.
		diagramController
			model: container;
			diagramElement: diagram.
		canvasPresenter attachController: diagramController.
		entity := OPTestEntityModel new.
		container add: entity.
		diagramController showInDiagramModel: entity.

		self assert: canvasPresenter model identicalTo: container.
		self assert: (canvasPresenter defaultExportFileNameWithExtension: 'pdf') equals: 'container.pdf'.
		container name: '   '.
		self assert: (canvasPresenter defaultExportFileNameWithExtension: 'pdf') equals: 'diagram.pdf' ] ensure: [
		window ifNotNil: [ window close ] ]
]

{ #category : 'tests' }
OPCanvasPresenterTest >> testThemeSubscriptionIsWeakMessageSend [

	| canvasPresenter subscriptions subscription |
	canvasPresenter := OPCanvasPresenter new.
	[
		subscriptions := OPDiagramTheme announcer subscriptions subscriptions select: [ :each | each subscriber == canvasPresenter ].
		self assert: subscriptions size equals: 1.
		subscription := subscriptions anyOne.
		self assert: subscription class identicalTo: WeakAnnouncementSubscription.
		self assert: subscription announcementClass identicalTo: OPThemeChanged.
		self assert: subscription subscriber identicalTo: canvasPresenter.
		self assert: subscription action class identicalTo: WeakMessageSend.
		self assert: subscription action receiver identicalTo: canvasPresenter.
		self assert: subscription action selector equals: #refreshTheme ] ensure: [ canvasPresenter unsubscribeFromThemeChanges ]
]

{ #category : 'tests' }
OPCanvasPresenterTest >> testWheelAndKeyZoomSynchronizeScrollbarsAfterTranslation [

	| presenter canvas scrollbars afterWheelPos expectedWheelPos afterKeyPos expectedKeyPos |
	presenter := OPCanvasPresenter new.
	canvas := presenter canvas.
	canvas add: (RSBox new
			 size: 100;
			 position: 0 @ 0;
			 yourself).
	canvas createMorph.
	canvas morph extent: 400 @ 400.
	canvas extent: 400 @ 400.
	(canvas morph instVarNamed: #eventProcessor) lastMousePosition: 50 @ 50.
	scrollbars := canvas controllerInteraction interactions detect: [ :each | each isKindOf: OPRSScrollBarsCanvasInteraction ].

	canvas announce: (RSMouseWheelEvent new
			 canvas: canvas;
			 direction: #up;
			 yourself).
	afterWheelPos := {
		                 (scrollbars instVarNamed: #horizontal) position.
		                 (scrollbars instVarNamed: #vertical) position }.
	scrollbars updateBasicScrollbars.
	expectedWheelPos := {
		                    (scrollbars instVarNamed: #horizontal) position.
		                    (scrollbars instVarNamed: #vertical) position }.
	self assert: afterWheelPos first closeTo: expectedWheelPos first precision: 0.01.
	self assert: afterWheelPos second closeTo: expectedWheelPos second precision: 0.01.

	canvas announce: (RSKeyDown new
			 canvas: canvas;
			 keyName: #+;
			 yourself).
	afterKeyPos := {
		               (scrollbars instVarNamed: #horizontal) position.
		               (scrollbars instVarNamed: #vertical) position }.
	scrollbars updateBasicScrollbars.
	expectedKeyPos := {
		                  (scrollbars instVarNamed: #horizontal) position.
		                  (scrollbars instVarNamed: #vertical) position }.
	self assert: afterKeyPos first closeTo: expectedKeyPos first precision: 0.01.
	self assert: afterKeyPos second closeTo: expectedKeyPos second precision: 0.01
]

{ #category : 'tests' }
OPCanvasPresenterTest >> testZoomClampsToConfigurationLimitsAndEmptyZoomToFitRecenters [

	| presenter toolbar |
	presenter := OPCanvasPresenter newApplication: SpApplication defaultApplication.
	toolbar := OPZoomToolbarPresenter newApplication: SpApplication defaultApplication model: presenter.
	presenter zoom: 100.
	self assert: presenter zoom closeTo: 7.0 precision: 0.001.
	presenter zoom: 0.001.
	self assert: presenter zoom closeTo: 0.04 precision: 0.001.

	presenter zoom: 3.81.
	toolbar zoomIn.
	self assert: presenter zoom closeTo: 3.81 * 1.25 precision: 0.001.

	presenter zoom: 5.5.
	toolbar zoomOut.
	self assert: presenter zoom closeTo: 5.5 * 0.8 precision: 0.001.

	presenter canvas camera translateTo: 120 @ -80.
	presenter zoomToFit.
	self assert: presenter zoom closeTo: 1.0 precision: 0.001.
	self assert: presenter canvas camera position closeTo: 0 @ 0 precision: 0.001
]
