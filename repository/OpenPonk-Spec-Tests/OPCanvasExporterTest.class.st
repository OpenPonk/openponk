"
Verifies silent and standard diagram exports to PNG, SVG, and PDF files and custom scale camera configuration.
"
Class {
	#name : 'OPCanvasExporterTest',
	#superclass : 'TestCase',
	#instVars : [
		'diagramController',
		'memoryFs'
	],
	#category : 'OpenPonk-Spec-Tests-Export',
	#package : 'OpenPonk-Spec-Tests',
	#tag : 'Export'
}

{ #category : 'running' }
OPCanvasExporterTest >> setUp [
	| project container diagram testCanvas projectController |
	super setUp.
	memoryFs := FileSystem memory.
	project := OPProject new.
	container := OPTestContainerModel new.
	project addModel: container.
	testCanvas := RSCanvas new.
	diagram := OPOpenPonkDiagram forModelElement: container.
	diagram canvas: testCanvas.
	project addDiagram: diagram.
	projectController := OPProjectController forProject: project.
	diagramController := OPTestDiagramController new.
	projectController addDiagramController: diagramController.
	diagramController
		model: container;
		diagramElement: diagram;
		canvasPresenter: (OPCanvasPresenter new canvas: testCanvas; yourself).
	diagramController showInDiagramModel: (container add: OPTestEntityModel new)
]

{ #category : 'tests' }
OPCanvasExporterTest >> testBaseCanvasExporterRoassalExporterIsSubclassResponsibility [

	self should: [ OPCanvasExporter new roassalExporter ] raise: SubclassResponsibility
]

{ #category : 'tests' }
OPCanvasExporterTest >> testExportFromDarkCanvasWithLightThemeExportsLightPixelsAndRestoresDarkCanvasEvenOnError [

	| boundaryController tempPngFile tempSvgFile exportedForm cornerColor failingExporter observedExportShapeColor originalAlwaysExportLight |
	boundaryController := OPDiagramTheme use: OPDiagramTheme light during: [
			                      | createdController |
			                      createdController := diagramController showWithoutDependentInDiagramModel: OPBoundary new.
			                      createdController diagramElement fillColor: Color paleBlue.
			                      self assert: createdController roassalShape color equals: Color paleBlue.
			                      createdController ].
	tempPngFile := FileLocator temp / ('op-theme-export-{1}.png' format: { UUID new asString }).
	tempSvgFile := FileLocator temp / ('op-theme-export-{1}.svg' format: { UUID new asString }).
	originalAlwaysExportLight := OPDiagramTheme alwaysExportLightTheme.
	[
		OPDiagramTheme use: OPDiagramTheme dark during: [
				diagramController canvasPresenter refreshTheme.
				self assert: diagramController canvas color equals: OPDiagramTheme dark canvasColor.
				self assert: boundaryController roassalShape color equals: (OPDiagramTheme dark adaptFillColor: Color paleBlue).

				OPCanvasPNGExporter
					exportSilentlyDiagramController: diagramController
					to: tempPngFile
					zoom: 1.0
					theme: OPDiagramTheme light.

				self assert: tempPngFile exists description: 'Exported PNG file must exist'.
				exportedForm := PNGReadWriter formFromFileNamed: tempPngFile fullName.
				cornerColor := exportedForm colorAt: 1 @ 1.
				self assert: cornerColor luminance > 0.9 description: 'Light-theme export from dark canvas must have a light background'.
				self assert: diagramController canvas color equals: OPDiagramTheme dark canvasColor.
				self assert: boundaryController roassalShape color equals: (OPDiagramTheme dark adaptFillColor: Color paleBlue).

				OPCanvasSVGExporter exportSilentlyDiagramController: diagramController to: tempSvgFile theme: OPDiagramTheme dark.
				self assert: tempSvgFile exists description: 'Silent SVG export with explicit dark theme must write file'.

				OPDiagramTheme alwaysExportLightTheme: false.
				self
					assert: (OPCanvasSVGExporter silent
							 diagramController: diagramController to: tempSvgFile;
							 resolvedExportTheme)
					equals: OPDiagramTheme dark.

				"Even when the underlying exporter signals an error, live dark canvas must be restored"
				failingExporter := OPCanvasPNGExporter silent
					                   diagramController: diagramController to: tempPngFile zoom: 1.0;
					                   exportTheme: OPDiagramTheme light;
					                   yourself.
				self assert: failingExporter exportTheme equals: OPDiagramTheme light.
				observedExportShapeColor := nil.
				failingExporter stub setupExporter will: [
						observedExportShapeColor := boundaryController roassalShape color.
						Error signal: 'simulated export error' ].
				self should: [ failingExporter export ] raise: Error.
				self assert: observedExportShapeColor equals: Color paleBlue.
				self assert: diagramController canvas color equals: OPDiagramTheme dark canvasColor.
				self assert: boundaryController roassalShape color equals: (OPDiagramTheme dark adaptFillColor: Color paleBlue) ] ] ensure: [
			OPDiagramTheme alwaysExportLightTheme: originalAlwaysExportLight.
			tempPngFile ensureDelete.
			tempSvgFile ensureDelete ]
]

{ #category : 'tests' }
OPCanvasExporterTest >> testExportSuspendsActiveHighlightsDuringExportAndRestoresThemInLiveTheme [

	| boundaryController highlighter shape observedSameThemeFill observedSameThemeBorder observedLightExportFill observedLightExportBorder exporter fakeExporter |
	boundaryController := diagramController showWithoutDependentInDiagramModel: OPBoundary new.
	boundaryController diagramElement fillColor: Color paleBlue.
	shape := boundaryController roassalShape.
	highlighter := OPDiagramHighlighter on: diagramController.
	observedSameThemeFill := nil.
	observedSameThemeBorder := nil.
	observedLightExportFill := nil.
	observedLightExportBorder := nil.

	OPDiagramTheme use: OPDiagramTheme dark during: [
			diagramController canvasPresenter refreshTheme.
			highlighter
				highlightFillOfController: boundaryController color: Color yellow;
				highlightStrokeOfController: boundaryController color: [ :theme | theme errorColor ] width: 3.
			self assert: shape color equals: Color yellow.
			self assert: shape borderColor equals: OPDiagramTheme dark errorColor.
			self assert: shape border width equals: 3.

			fakeExporter := Mock new.
			fakeExporter stub export.
			exporter := OPCanvasSVGExporter silent
				            diagramController: diagramController to: memoryFs root / 'same.svg';
				            exportTheme: OPDiagramTheme dark;
				            yourself.
			exporter stub setupExporter will: [
					observedSameThemeFill := shape color.
					observedSameThemeBorder := shape borderColor.
					fakeExporter ].
			exporter export.

			self assert: observedSameThemeFill equals: (OPDiagramTheme dark adaptFillColor: Color paleBlue).
			self assert: observedSameThemeBorder equals: OPDiagramTheme dark mutedInkColor.
			self assert: shape color equals: Color yellow.
			self assert: shape borderColor equals: OPDiagramTheme dark errorColor.
			self assert: shape border width equals: 3.

			exporter := OPCanvasSVGExporter silent
				            diagramController: diagramController to: memoryFs root / 'light.svg';
				            exportTheme: OPDiagramTheme light;
				            yourself.
			exporter stub setupExporter will: [
					observedLightExportFill := shape color.
					observedLightExportBorder := shape borderColor.
					Error signal: 'simulated export failure' ].
			self should: [ exporter export ] raise: Error.

			self assert: observedLightExportFill equals: Color paleBlue.
			self assert: observedLightExportBorder equals: OPDiagramTheme light mutedInkColor.
			self assert: shape color equals: Color yellow.
			self assert: shape borderColor equals: OPDiagramTheme dark errorColor.
			self assert: shape border width equals: 3 ]
]

{ #category : 'tests' }
OPCanvasExporterTest >> testExporterSetupAndCustomScaleCamSetter [

	| pngFile svgFile pdfFile pngExporter svgExporter pdfExporter roassalPngExporter camSetter |
	pngFile := memoryFs root / 'diagram.png'.
	svgFile := memoryFs root / 'diagram.svg'.
	pdfFile := memoryFs root / 'diagram.pdf'.
	pngExporter := OPCanvasPNGExporter silent
		               diagramController: diagramController to: pngFile zoom: 2.0;
		               yourself.
	self assert: pngExporter diagramController identicalTo: diagramController.
	self assert: pngExporter canvas identicalTo: diagramController canvas.
	roassalPngExporter := pngExporter setupExporter.
	camSetter := roassalPngExporter cameraSetter.
	self assert: camSetter class identicalTo: OPRSCustomScaleCamSetter.
	self assert: camSetter scale equals: 2.0.
	svgExporter := OPCanvasSVGExporter silent
		               diagramController: diagramController to: svgFile;
		               yourself.
	self assert: svgExporter setupExporter class identicalTo: RSSVGCairoExporter.
	pdfExporter := OPCanvasPDFExporter silent
		               diagramController: diagramController to: pdfFile;
		               yourself.
	self assert: pdfExporter setupExporter class identicalTo: RSPDFCairoExporter
]

{ #category : 'tests' }
OPCanvasExporterTest >> testShowFinishedPopupInterceptedByProvideAnswerNotification [

	| exporter targetFile capturedMessage expectedMessage |
	targetFile := memoryFs root / 'exported.png'.
	exporter := OPCanvasPNGExporter new
		            diagramController: diagramController to: targetFile;
		            yourself.
	capturedMessage := nil.
	[ exporter showFinishedPopup ]
		on: ProvideAnswerNotification
		do: [ :notification |
				capturedMessage := notification messageText.
				notification resume: true ].
	expectedMessage := String streamContents: [ :stream |
			                   stream << 'Diagram saved to '.
			                   stream << targetFile pathString.
			                   stream cr.
			                   stream cr.
			                   stream << 'Click to open the directory' ].
	self assert: capturedMessage equals: expectedMessage
]

{ #category : 'tests' }
OPCanvasExporterTest >> testSilentPngExportWritesFileAndAppliesCustomScaleCamSetter [

	| tempFile |
	tempFile := FileLocator temp / ('op-canvas-export-' , UUID new asString , '.png').
	[
		OPCanvasPNGExporter exportSilentlyDiagramController: diagramController to: tempFile zoom: 1.5.
		self assert: tempFile exists description: 'Silent PNG export with zoom should write a PNG file'.
		self assert: (tempFile binaryReadStreamDo: [ :stream | stream next: 8 ]) equals: #[ 137 80 78 71 13 10 26 10 ].
		tempFile ensureDelete.

		OPCanvasPNGExporter exportSilentlyDiagramController: diagramController to: tempFile.
		self assert: tempFile exists description: 'Silent PNG export with default zoom should write a PNG file'.
		self assert: (tempFile binaryReadStreamDo: [ :stream | stream next: 8 ]) equals: #[ 137 80 78 71 13 10 26 10 ] ] ensure: [
		tempFile ensureDelete ]
]
