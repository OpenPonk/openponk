"
Registry mapping open diagram controllers to their active tool windows. Prevents duplicate tool windows per diagram controller, supports replacing an open window when switching window classes, and prunes closed windows automatically on lookup.
"
Class {
	#name : 'OPDiagramWindowRegistry',
	#superclass : 'Object',
	#instVars : [
		'openGuis'
	],
	#classInstVars : [
		'default'
	],
	#category : 'OpenPonk-Spec-Windows',
	#package : 'OpenPonk-Spec',
	#tag : 'Windows'
}

{ #category : 'accessing' }
OPDiagramWindowRegistry class >> default [

	^ default ifNil: [ default := self new ]
]

{ #category : 'initialization' }
OPDiagramWindowRegistry class >> resetDefault [

	default := nil
]

{ #category : 'accessing' }
OPDiagramWindowRegistry class >> setDefault: aRegistry [

	default := aRegistry
]

{ #category : 'managing' }
OPDiagramWindowRegistry >> closeAll [

	| activeGuis |
	activeGuis := openGuis values copy.
	openGuis removeAll.
	activeGuis select: [ :eachGui | eachGui isOpen ] thenDo: [ :eachGui | eachGui close ]
]

{ #category : 'accessing' }
OPDiagramWindowRegistry >> guiFor: aDiagramController ifAbsent: aBlock [

	| existingGui |
	existingGui := openGuis at: aDiagramController ifAbsent: [ ^ aBlock value ].
	existingGui isOpen ifTrue: [ ^ existingGui ].
	openGuis removeKey: aDiagramController.
	^ aBlock value
]

{ #category : 'accessing' }
OPDiagramWindowRegistry >> guiFor: aDiagramController ifAbsentPut: aBlock [

	^ self guiFor: aDiagramController ifAbsent: [
			  | newGui |
			  newGui := aBlock value.
			  self register: newGui for: aDiagramController.
			  newGui ]
]

{ #category : 'accessing' }
OPDiagramWindowRegistry >> guiFor: aDiagramController ofClass: aGuiClass ifAbsentPut: aBlock [

	| existingGui newGui |
	existingGui := self guiFor: aDiagramController ifAbsent: [ nil ].
	existingGui ifNotNil: [
			existingGui class == aGuiClass ifTrue: [ ^ existingGui ].
			openGuis removeKey: aDiagramController.
			existingGui close ].
	newGui := aBlock value.
	self register: newGui for: aDiagramController.
	^ newGui
]

{ #category : 'initialization' }
OPDiagramWindowRegistry >> initialize [

	super initialize.
	openGuis := IdentityDictionary new
]

{ #category : 'accessing' }
OPDiagramWindowRegistry >> openGuis [

	self pruneClosedGuis.
	^ openGuis values asArray
]

{ #category : 'managing' }
OPDiagramWindowRegistry >> pruneClosedGuis [

	openGuis keys copy
		reject: [ :eachController | (openGuis at: eachController) isOpen ]
		thenDo: [ :eachController | openGuis removeKey: eachController ]
]

{ #category : 'managing' }
OPDiagramWindowRegistry >> register: aToolGui for: aDiagramController [

	aDiagramController ifNil: [ ^ self ].
	openGuis at: aDiagramController put: aToolGui
]

{ #category : 'managing' }
OPDiagramWindowRegistry >> unregister: aToolGui [

	openGuis keys copy
		select: [ :eachController | (openGuis at: eachController) == aToolGui ]
		thenDo: [ :eachController | openGuis removeKey: eachController ]
]

{ #category : 'managing' }
OPDiagramWindowRegistry >> unregisterController: aDiagramController [

	openGuis removeKey: aDiagramController ifAbsent: [ ]
]
