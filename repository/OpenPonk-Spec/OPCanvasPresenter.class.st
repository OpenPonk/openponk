"
Spec presenter responsible for embedding the Roassal canvas into the OpenPonk editor. Bridges user interactions on the canvas (like zooming, panning, and selections) to the OPDiagramController, and manages diagram export functionalities (PDF, PNG, SVG).
"
Class {
	#name : 'OPCanvasPresenter',
	#superclass : 'SpRoassalPresenter',
	#instVars : [
		'diagramController',
		'onZoomChange',
		'onExtentChange'
	],
	#category : 'OpenPonk-Spec-Windows',
	#package : 'OpenPonk-Spec',
	#tag : 'Windows'
}

{ #category : 'accessing' }
OPCanvasPresenter >> attachController: aDiagramController [

	(diagramController := aDiagramController) canvasPresenter: self
]

{ #category : 'accessing' }
OPCanvasPresenter >> canvas [

	currentCanvas ifNil: [ 
		self initializeCanvas: (currentCanvas := RSCanvas new) ].
	^ currentCanvas
]

{ #category : 'accessing' }
OPCanvasPresenter >> canvas: aCanvas [
	currentCanvas := aCanvas.
	self initializeCanvas: currentCanvas.
	^ currentCanvas
]

{ #category : 'initialization' }
OPCanvasPresenter >> connectPresenters [
	super connectPresenters.
	self whenBuiltDo: [ :adptr |
		CmdKMDispatcher attachedTo: adptr widget withCommandsFrom: self ]
]

{ #category : 'private-focus' }
OPCanvasPresenter >> createCommandContext [
	"Subclases should override it if they provide any selection"

	^ self createCommandContextForSelection: self selectedElements
]

{ #category : 'private-focus' }
OPCanvasPresenter >> createCommandContextForSelection: selectedItems [
	"simple context has no information about selected items"

	^ OPRoassalShapeContext for: self of: selectedItems
]

{ #category : 'exporting' }
OPCanvasPresenter >> defaultExportFileNameWithExtension: anExtension [
	| baseName |
	baseName := self diagramController
		ifNotNil: [ :activeDiagramController |
			activeDiagramController viewModel
				ifNotNil: [ :activeViewModel | activeViewModel nameOfModel ] ]
		ifNil: [ nil ].
	(baseName isNil or: [ baseName trimBoth isEmpty ])
		ifTrue: [ baseName := 'diagram' ].
	^ (FileNameSanitizer sanitize: baseName trimBoth) , '.' , anExtension
]

{ #category : 'exporting' }
OPCanvasPresenter >> defaultExportFolder [
	self workbench ifNotNil: [ :activeWorkbench |
		activeWorkbench projectController ifNotNil: [ :currentProjectController |
			currentProjectController project ifNotNil: [ :currentProject |
				currentProject storageFile ifNotNil: [ :file |
					file parent ifNotNil: [ :folder |
						folder exists ifTrue: [ ^ folder ] ] ] ] ] ].
	^ FileSystem workingDirectory
]

{ #category : 'accessing' }
OPCanvasPresenter >> diagramController [
	^ diagramController
]

{ #category : 'accessing' }
OPCanvasPresenter >> diagramController: aDiagramController [
	diagramController := aDiagramController
]

{ #category : 'updating' }
OPCanvasPresenter >> diagramTheme [

	self diagramController ifNotNil: [ :controller | controller diagramElement ifExists: [ :diagram | ^ diagram diagramTheme ] ].
	^ OPDiagramTheme current
]

{ #category : 'accessing' }
OPCanvasPresenter >> editor [
	^ self owner
]

{ #category : 'private' }
OPCanvasPresenter >> ensureExportableShapesIfEmpty: aBlock [

	self hasExportableShapes ifTrue: [ ^ self ].
	UIManager default inform: 'Cannot export an empty diagram.'.
	^ aBlock value
]

{ #category : 'toolbar' }
OPCanvasPresenter >> exportAsPdf [

	self ensureExportableShapesIfEmpty: [ ^ self ].
	self
		exportWithSaveDialogTitle: 'Choose a PDF file to export the diagram'
		extension: 'pdf'
		fileTypeName: 'PDF documents'
		exporter: OPCanvasPDFExporter
]

{ #category : 'toolbar' }
OPCanvasPresenter >> exportAsPng [

	| dialog |
	self ensureExportableShapesIfEmpty: [ ^ self ].
	dialog := (OPExportDiagramRasterDialog newApplication: self application)
		          title: 'Choose a PNG file to export the diagram';
		          nameText: (self defaultExportFileNameWithExtension: 'png');
		          defaultFolder: self defaultExportFolder;
		          okAction: [ :file :zoom :exportTheme |
				          OPCanvasPNGExporter
					          exportDiagramController: diagramController
					          to: file
					          zoom: zoom
					          theme: exportTheme ];
		          extensions: #( png ) named: 'PNG images';
		          yourself.
	dialog openModal
]

{ #category : 'toolbar' }
OPCanvasPresenter >> exportAsPng: aFile [

	OPCanvasPNGExporter
		exportDiagramController: diagramController
		to: aFile
]

{ #category : 'toolbar' }
OPCanvasPresenter >> exportAsSvg [

	self ensureExportableShapesIfEmpty: [ ^ self ].
	self
		exportWithSaveDialogTitle: 'Choose a SVG file to export the diagram'
		extension: 'svg'
		fileTypeName: 'SVG images'
		exporter: OPCanvasSVGExporter
]

{ #category : 'exporting' }
OPCanvasPresenter >> exportWithCleanCanvasDo: aBlock [

	^ self diagramController
		  ifNotNil: [ :activeDiagramController |
		  activeDiagramController withoutSelectionDo: [ activeDiagramController withoutHighlightsDo: aBlock ] ]
		  ifNil: [ aBlock value ]
]

{ #category : 'private' }
OPCanvasPresenter >> exportWithSaveDialogTitle: aTitleString extension: anExtensionString fileTypeName: aFileTypeName exporter: anExporterClass [

	| dialog |
	dialog := (OPExportDiagramDialog newApplication: self application)
		          title: aTitleString;
		          nameText: (self defaultExportFileNameWithExtension: anExtensionString);
		          defaultFolder: self defaultExportFolder;
		          okAction: [ :file :exportTheme |
			          anExporterClass exportDiagramController: diagramController to: file theme: exportTheme ];
		          extensions: { anExtensionString asSymbol } named: aFileTypeName;
		          yourself.
	dialog openModal
]

{ #category : 'testing' }
OPCanvasPresenter >> hasExportableShapes [

	^ self canvas shapes isNotEmpty
]

{ #category : 'initialization' }
OPCanvasPresenter >> initialize [

	super initialize.
	onZoomChange := [ :event |  ].
	onExtentChange := [ :event |  ].
	OPDiagramTheme announcer weak when: OPThemeChanged send: #refreshTheme to: self.
	self script: [ :canvas | self initializeCanvas: canvas ]
]

{ #category : 'initialization' }
OPCanvasPresenter >> initializeCanvas: aCanvas [

	aCanvas
		color: self diagramTheme canvasColor;
		@ (RSCanvasController new
				 interactionsFromArray: {
						 (RSDraggableCanvasInteraction right
							  hasDraggableAnimation: false;
							  yourself).
						 OPRSKeyNavigationCanvasInteraction new.
						 OPRSZoomableCanvasInteraction new.
						 OPRSScrollBarsCanvasInteraction new };
				 configuration: (OPRSControlConfiguration new
						  noLegend;
						  shouldAnimateZoom: false;
						  yourself));
		@ OPRSSelectableCanvas.

	(aCanvas propertyAt: OPRSSelectableCanvas)
		when: OPRSSelectionEndEvent
		do: [ :evt | self selectedShapes: evt selectedShapes onPosition: evt originalEvent position ]
		for: self.

	aCanvas when: RSExtentChangedEvent do: [ :event | onExtentChange ifNotNil: [ onExtentChange cull: event ] ] for: self.
	aCanvas when: RSScaleChangedEvent do: [ :event | onZoomChange ifNotNil: [ onZoomChange cull: event ] ] for: self.
	aCanvas when: RSThemeChangedEvent do: [ :event | self refreshTheme ] for: self
]

{ #category : 'accessing' }
OPCanvasPresenter >> model [
	^ diagramController model
]

{ #category : 'updating' }
OPCanvasPresenter >> refreshTheme [

	currentCanvas ifNil: [ ^ self ].
	currentCanvas color: self diagramTheme canvasColor.
	self diagramController ifNotNil: [ :controller |
			controller diagramElement ifExists: [ :diagram | diagram updateRenderFromTheme ].
			controller refreshHighlightersAfterThemeChange ].
	currentCanvas signalUpdate
]

{ #category : 'accessing' }
OPCanvasPresenter >> selectedElements [

	^ self diagramController selectedElements
]

{ #category : 'selection handling' }
OPCanvasPresenter >> selectedShapes: shapes onPosition: aPoint [
	self diagramController selectedShapes: shapes onPosition: aPoint
]

{ #category : 'signalling' }
OPCanvasPresenter >> signalUpdate [
	self canvas signalUpdate
]

{ #category : 'updating' }
OPCanvasPresenter >> unsubscribeFromThemeChanges [

	OPDiagramTheme announcer unsubscribe: self.
	currentCanvas ifNotNil: [ :canvas | canvas announcer unsubscribe: self ]
]

{ #category : 'accessing' }
OPCanvasPresenter >> whenExtentChangedDo:  aOneArgBlock [
	onExtentChange := aOneArgBlock
]

{ #category : 'accessing' }
OPCanvasPresenter >> whenZoomChanged: aOneArgBlock [
	onZoomChange := aOneArgBlock
]

{ #category : 'accessing' }
OPCanvasPresenter >> workbench [
	^ self editor workbench
]

{ #category : 'accessing' }
OPCanvasPresenter >> zoom [
	"1: default zoom
	 2: zoomed in to 200%"

	^ self canvas camera scale
]

{ #category : 'accessing' }
OPCanvasPresenter >> zoom: aScale [
	"1: default zoom
	 2: zoomed in to 200%"

	| configuration clampedScale |
	configuration := self canvas controllerInteraction configuration.
	clampedScale := (aScale min: configuration maxScale) max: configuration minScale.
	self canvas camera scale: clampedScale.
	self canvas signalUpdate
]

{ #category : 'zoom' }
OPCanvasPresenter >> zoomToFit [

	self canvas shapes
		ifEmpty: [
				self canvas camera
					scale: 1;
					translateTo: 0 @ 0.
				self canvas signalUpdate ]
		ifNotEmpty: [ self canvas zoomToFit ]
]
