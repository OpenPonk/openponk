"
Abstract base class for exporting an OpenPonk diagram canvas. 
Coordinates the diagram controller, file selection, and visual rendering for export formats.
"
Class {
	#name : 'OPCanvasExporter',
	#superclass : 'Object',
	#instVars : [
		'silently',
		'diagramController',
		'file',
		'exportTheme'
	],
	#category : 'OpenPonk-Spec-Export',
	#package : 'OpenPonk-Spec',
	#tag : 'Export'
}

{ #category : 'as yet unclassified' }
OPCanvasExporter class >> exportDiagramController: aDiagramController to: aFileReference [

	self new
		diagramController: aDiagramController to: aFileReference;
		export
]

{ #category : 'exporting' }
OPCanvasExporter class >> exportDiagramController: aDiagramController to: aFileReference theme: aDiagramTheme [

	self new
		diagramController: aDiagramController to: aFileReference;
		exportTheme: aDiagramTheme;
		export
]

{ #category : 'as yet unclassified' }
OPCanvasExporter class >> exportSilentlyDiagramController: aDiagramController to: aFileReference [

	self silent
		diagramController: aDiagramController to: aFileReference;
		export
]

{ #category : 'exporting' }
OPCanvasExporter class >> exportSilentlyDiagramController: aDiagramController to: aFileReference theme: aDiagramTheme [

	self silent
		diagramController: aDiagramController to: aFileReference;
		exportTheme: aDiagramTheme;
		export
]

{ #category : 'accessing' }
OPCanvasExporter class >> silent [

	^ self new
		  silent;
		  yourself
]

{ #category : 'accessing' }
OPCanvasExporter >> canvas [

	^ self diagramController canvas
]

{ #category : 'accessing' }
OPCanvasExporter >> diagramController [

	^ diagramController
]

{ #category : 'accessing' }
OPCanvasExporter >> diagramController: aDiagramController to: aFileReference [

	diagramController := aDiagramController.
	file := aFileReference
]

{ #category : 'actions' }
OPCanvasExporter >> export [

	| jobBlock |
	jobBlock := [ :job |
		            job title: 'Exporting diagram'.
		            [
		            self diagramController withoutSelectionDo: [ self diagramController withoutHighlightsDo: [ self exportInJob: job ] ] ]
			            ensure: [
					            job progress: 0.8.
					            self canvas signalUpdate ] ].

	silently ifTrue: [ ^ jobBlock value: Job new ].
	jobBlock asJob run.

	self showFinishedPopup
]

{ #category : 'private - actions' }
OPCanvasExporter >> exportInJob: job [

	self withExportThemeDo: [
			| morph previousSurface |
			morph := self canvas morph.
			previousSurface := morph ifNotNil: [ morph surface ].
			[ self setupExporter export ] ensure: [
				(morph isNotNil and: [ morph surface ~~ previousSurface ]) ifTrue: [ morph surface: previousSurface ] ] ]
]

{ #category : 'accessing' }
OPCanvasExporter >> exportTheme [

	^ exportTheme
]

{ #category : 'accessing' }
OPCanvasExporter >> exportTheme: aDiagramTheme [

	exportTheme := aDiagramTheme
]

{ #category : 'initialization' }
OPCanvasExporter >> initialize [

	super initialize.
	silently := false
]

{ #category : 'accessing' }
OPCanvasExporter >> liveCanvasTheme [

	self diagramController ifNotNil: [ :controller | controller diagramElement ifExists: [ :diagram | ^ diagram diagramTheme ] ].
	^ OPDiagramTheme current
]

{ #category : 'accessing' }
OPCanvasExporter >> resolvedExportTheme [

	exportTheme ifNotNil: [ ^ exportTheme ].
	^ OPDiagramTheme alwaysExportLightTheme
		  ifTrue: [ OPDiagramTheme light ]
		  ifFalse: [ self liveCanvasTheme ]
]

{ #category : 'hooks' }
OPCanvasExporter >> roassalExporter [

	^ self subclassResponsibility
]

{ #category : 'hooks' }
OPCanvasExporter >> setupExporter [

	^ self roassalExporter
		  fileName: file pathString;
		  zoomToShapes;
		  yourself
]

{ #category : 'actions' }
OPCanvasExporter >> showFinishedPopup [
	| message |
	message := String streamContents: [ :s |
		s << 'Diagram saved to ' << file pathString.
		s cr; cr.
		s << 'Click to open the directory' ].
	(ProvideAnswerNotification signal: message) ifNil: [
		(GrowlMorph 
			openWithLabel: 'Information' translated 
			contents: message)
			vanishDelay: 5 seconds;
			actionBlock: [ file openInOSFileBrowser ] ]
]

{ #category : 'actions' }
OPCanvasExporter >> silent [

	silently := true
]

{ #category : 'private - actions' }
OPCanvasExporter >> withExportThemeDo: aBlock [

	| targetTheme liveTheme diagram canvas previousCanvasColor |
	targetTheme := self resolvedExportTheme.
	liveTheme := self liveCanvasTheme.
	targetTheme = liveTheme ifTrue: [ ^ aBlock value ].
	canvas := self canvas.
	previousCanvasColor := canvas color.
	diagram := self diagramController diagramElement.
	[
		diagram useDiagramTheme: targetTheme during: [
				canvas color: targetTheme canvasColor.
				diagram updateRenderFromTheme.
				aBlock value ] ] ensure: [
			canvas color: previousCanvasColor.
			diagram updateRenderFromTheme.
			canvas signalUpdate ]
]
