"
Transient visual overlay contribution on a single shape, identified by a layer key, priority, and monotonic sequence order. Holds optional fill color, stroke color, and stroke width values (or blocks evaluated against the target shape in the active theme).
"
Class {
	#name : 'OPRSAppearanceLayer',
	#superclass : 'Object',
	#instVars : [
		'key',
		'priority',
		'sequence',
		'fillColor',
		'strokeColor',
		'strokeWidth'
	],
	#category : 'OpenPonk-Roassal-Interactions',
	#package : 'OpenPonk-Roassal',
	#tag : 'Interactions'
}

{ #category : 'instance creation' }
OPRSAppearanceLayer class >> key: aKey priority: aPriority [

	^ self new
		  key: aKey;
		  priority: aPriority;
		  yourself
]

{ #category : 'accessing' }
OPRSAppearanceLayer >> fillColor [

	^ fillColor
]

{ #category : 'accessing' }
OPRSAppearanceLayer >> fillColor: aColorOrBlock [

	fillColor := aColorOrBlock
]

{ #category : 'testing' }
OPRSAppearanceLayer >> hasFill [

	^ fillColor isNotNil
]

{ #category : 'testing' }
OPRSAppearanceLayer >> hasStroke [

	^ strokeColor isNotNil or: [ strokeWidth isNotNil ]
]

{ #category : 'testing' }
OPRSAppearanceLayer >> isEmpty [

	^ self hasFill not and: [ self hasStroke not ]
]

{ #category : 'accessing' }
OPRSAppearanceLayer >> key [

	^ key
]

{ #category : 'accessing' }
OPRSAppearanceLayer >> key: aKey [

	key := aKey
]

{ #category : 'comparing' }
OPRSAppearanceLayer >> precedes: anotherLayer [

	priority = anotherLayer priority ifTrue: [ ^ sequence <= anotherLayer sequence ].
	^ priority < anotherLayer priority
]

{ #category : 'accessing' }
OPRSAppearanceLayer >> priority [

	^ priority
]

{ #category : 'accessing' }
OPRSAppearanceLayer >> priority: anInteger [

	priority := anInteger
]

{ #category : 'resolving' }
OPRSAppearanceLayer >> resolvedFillColorFor: aShape [

	^ fillColor ifNotNil: [ fillColor rsValue: aShape ]
]

{ #category : 'resolving' }
OPRSAppearanceLayer >> resolvedStrokeColorFor: aShape [

	^ strokeColor ifNotNil: [ strokeColor rsValue: aShape ]
]

{ #category : 'accessing' }
OPRSAppearanceLayer >> sequence [

	^ sequence
]

{ #category : 'accessing' }
OPRSAppearanceLayer >> sequence: anInteger [

	sequence := anInteger
]

{ #category : 'accessing' }
OPRSAppearanceLayer >> strokeColor [

	^ strokeColor
]

{ #category : 'accessing' }
OPRSAppearanceLayer >> strokeColor: aColorOrBlock [

	strokeColor := aColorOrBlock
]

{ #category : 'accessing' }
OPRSAppearanceLayer >> strokeWidth [

	^ strokeWidth
]

{ #category : 'accessing' }
OPRSAppearanceLayer >> strokeWidth: aNumberOrNil [

	strokeWidth := aNumberOrNil
]
