"
Spec save-file dialog for exporting OpenPonk diagrams (SVG, PDF, and subclasses) with an option to export using the light diagram theme.
"
Class {
	#name : 'OPExportDiagramDialog',
	#superclass : 'StSaveFilePresenter',
	#instVars : [
		'exportLightThemeCheckBox'
	],
	#category : 'OpenPonk-Spec-Dialogs',
	#package : 'OpenPonk-Spec',
	#tag : 'Dialogs'
}

{ #category : 'actions' }
OPExportDiagramDialog >> confirmed [

	| file |
	file := self selectedEntry.
	file ifNil: [ ^ self ].
	okAction cull: file cull: self selectedExportTheme
]

{ #category : 'layout' }
OPExportDiagramDialog >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  add: super defaultLayout;
		  add: self optionsLayout expand: false;
		  yourself
]

{ #category : 'accessing' }
OPExportDiagramDialog >> exportLightThemeCheckBox [

	^ exportLightThemeCheckBox
]

{ #category : 'initialization' }
OPExportDiagramDialog >> initializePresenters [

	super initializePresenters.
	exportLightThemeCheckBox := self newCheckBox
		                            label: 'Export in light theme';
		                            state: OPDiagramTheme alwaysExportLightTheme;
		                            yourself
]

{ #category : 'layout' }
OPExportDiagramDialog >> optionsLayout [

	^ SpBoxLayout newLeftToRight
		  add: exportLightThemeCheckBox expand: false;
		  add: SpNullPresenter new;
		  yourself
]

{ #category : 'accessing' }
OPExportDiagramDialog >> selectedExportTheme [

	^ self shouldExportInLightTheme
		  ifTrue: [ OPDiagramTheme light ]
		  ifFalse: [ OPDiagramTheme current ]
]

{ #category : 'accessing' }
OPExportDiagramDialog >> shouldExportInLightTheme [

	^ exportLightThemeCheckBox state
]
