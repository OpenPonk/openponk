"
Abstract base command for diagram canvas image and vector export actions, enabling menu items only when the active canvas has visible shapes to export.
"
Class {
	#name : 'OPExportDiagramCommand',
	#superclass : 'OPDiagramCanvasCommand',
	#category : 'OpenPonk-Spec-Commands-CanvasPresenter',
	#package : 'OpenPonk-Spec',
	#tag : 'Commands-CanvasPresenter'
}

{ #category : 'activation' }
OPExportDiagramCommand class >> diagramMenuActivation [

	^ self subclassResponsibility
]

{ #category : 'testing' }
OPExportDiagramCommand class >> isAbstract [

	^ self = OPExportDiagramCommand
]

{ #category : 'testing' }
OPExportDiagramCommand class >> isEnabledInContext: aToolContext [

	^ (self canvasPresenterFromContext: aToolContext) hasExportableShapes
]
