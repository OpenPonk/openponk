"
Roassal event announced when a user drags an edge endpoint anchor handle to a new normalized balance along its host line.
"
Class {
	#name : 'OPRSEdgeAnchorChangedEvent',
	#superclass : 'RSShapeEvent',
	#instVars : [
		'line',
		'endpoint',
		'oldBalance',
		'newBalance'
	],
	#category : 'OpenPonk-Roassal-Polyline',
	#package : 'OpenPonk-Roassal',
	#tag : 'Polyline'
}

{ #category : 'accessing' }
OPRSEdgeAnchorChangedEvent >> endpoint [

	^ endpoint
]

{ #category : 'accessing' }
OPRSEdgeAnchorChangedEvent >> endpoint: aSymbol [

	endpoint := aSymbol
]

{ #category : 'accessing' }
OPRSEdgeAnchorChangedEvent >> line [

	^ line ifNil: [ shape ]
]

{ #category : 'accessing' }
OPRSEdgeAnchorChangedEvent >> line: aLine [

	line := aLine.
	shape := aLine
]

{ #category : 'accessing' }
OPRSEdgeAnchorChangedEvent >> newBalance [

	^ newBalance
]

{ #category : 'accessing' }
OPRSEdgeAnchorChangedEvent >> newBalance: aNumber [

	newBalance := aNumber
]

{ #category : 'accessing' }
OPRSEdgeAnchorChangedEvent >> oldBalance [

	^ oldBalance
]

{ #category : 'accessing' }
OPRSEdgeAnchorChangedEvent >> oldBalance: aNumber [

	oldBalance := aNumber
]
