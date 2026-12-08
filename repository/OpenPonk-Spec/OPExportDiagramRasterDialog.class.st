"
Spec save-file dialog for exporting OpenPonk diagrams to raster image formats (PNG), combining the light-theme export checkbox with a zoom percentage input.
"
Class {
	#name : 'OPExportDiagramRasterDialog',
	#superclass : 'OPExportDiagramDialog',
	#instVars : [
		'zoomLabel',
		'zoomText',
		'zoomPercentageLabel'
	],
	#category : 'OpenPonk-Spec-Dialogs',
	#package : 'OpenPonk-Spec',
	#tag : 'Dialogs'
}

{ #category : 'actions' }
OPExportDiagramRasterDialog >> confirmed [

	| zoomNumber file |
	file := self selectedEntry.
	file ifNil: [ ^ self ].
	zoomNumber := (NumberParser parse: zoomText text onError: [ RSCamera new scale * 100 ]) / 100.
	zoomNumber < 0.01 ifTrue: [ zoomNumber := RSCamera new scale ].
	okAction cull: file cull: zoomNumber cull: self selectedExportTheme
]

{ #category : 'initialization' }
OPExportDiagramRasterDialog >> connectPresenters [

	super connectPresenters.
	self initializeZoom
]

{ #category : 'initialization' }
OPExportDiagramRasterDialog >> initializePresenters [

	super initializePresenters.
	(zoomLabel := self newLabel) label: 'Zoom: '.
	zoomText := self newTextInput.
	(zoomPercentageLabel := self newLabel) label: ' %'
]

{ #category : 'initialization' }
OPExportDiagramRasterDialog >> initializeZoom [

	zoomText
		text: '100';
		whenTextChangedDo: [ :text |
				| digits sanitized |
				digits := text select: #isDigit.
				sanitized := digits first: (4 min: digits size).
				sanitized = text ifFalse: [
							zoomText property: #text rawValue: sanitized.
							zoomText withAdapterDo: [ :zoomAdapter | zoomAdapter widget setText: sanitized ] ] ]
]

{ #category : 'layout' }
OPExportDiagramRasterDialog >> optionsLayout [

	^ SpBoxLayout newLeftToRight
		  add: exportLightThemeCheckBox expand: false;
		  add: SpNullPresenter new;
		  add: zoomLabel expand: false;
		  add: zoomText width: 30;
		  add: zoomPercentageLabel expand: false;
		  yourself
]

{ #category : 'accessing' }
OPExportDiagramRasterDialog >> zoomLabel [

	^ zoomLabel
]

{ #category : 'accessing' }
OPExportDiagramRasterDialog >> zoomPercentageLabel [

	^ zoomPercentageLabel
]

{ #category : 'accessing' }
OPExportDiagramRasterDialog >> zoomText [

	^ zoomText
]
