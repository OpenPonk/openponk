"
Minimal contract-compliant selection tool test double for headless diagram controller tests without depending on OpenPonk-Spec.
"
Class {
	#name : 'OPTestSelectionTool',
	#superclass : 'Object',
	#instVars : [
		'selectedControllers',
		'deselectCount'
	],
	#category : 'OpenPonk-Core-Tests-Controllers',
	#package : 'OpenPonk-Core-Tests',
	#tag : 'Controllers'
}

{ #category : 'actions' }
OPTestSelectionTool >> deselect [

	deselectCount := deselectCount + 1.
	selectedControllers := #(  )
]

{ #category : 'accessing' }
OPTestSelectionTool >> deselectCount [

	^ deselectCount
]

{ #category : 'initialization' }
OPTestSelectionTool >> initialize [

	super initialize.
	selectedControllers := #(  ).
	deselectCount := 0
]

{ #category : 'accessing' }
OPTestSelectionTool >> selectedControllers [

	^ selectedControllers
]

{ #category : 'accessing' }
OPTestSelectionTool >> selectedControllers: aCollection [

	selectedControllers := aCollection asArray
]

{ #category : 'accessing' }
OPTestSelectionTool >> selectedControllers: aCollection onPosition: aPoint [

	self selectedControllers: aCollection
]
