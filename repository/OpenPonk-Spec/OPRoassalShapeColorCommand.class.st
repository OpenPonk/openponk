"
Abstract base class for context menu commands that change visual color properties (such as fill, stroke, or font color) of selected Roassal shapes via their shape styles.
"
Class {
	#name : 'OPRoassalShapeColorCommand',
	#superclass : 'OPRoassalShapeCommand',
	#category : 'OpenPonk-Spec-Commands-RoassalShape',
	#package : 'OpenPonk-Spec',
	#tag : 'Commands-RoassalShape'
}

{ #category : 'testing' }
OPRoassalShapeColorCommand class >> canBeExecutedInContext: aToolContext [

	^ (super canBeExecutedInContext: aToolContext) and: [
		  aToolContext controllers anySatisfy: [ :any |
			  any diagramElement supportsColorChangeOfType: self colorAttribute ] ]
]

{ #category : 'accessing' }
OPRoassalShapeColorCommand class >> color [

	^ self subclassResponsibility
]

{ #category : 'accessing' }
OPRoassalShapeColorCommand class >> colorAttribute [

	^ self subclassResponsibility
]

{ #category : 'accessing' }
OPRoassalShapeColorCommand class >> colorFor: aDiagramElement [

	^ self color
]

{ #category : 'accessing' }
OPRoassalShapeColorCommand class >> currentColorOf: aDiagramElement [

	^ aDiagramElement
		  stylePropertyNamed: self colorAttribute
		  ifAbsent: [ self defaultColorOf: aDiagramElement ]
]

{ #category : 'accessing' }
OPRoassalShapeColorCommand class >> defaultColorOf: aDiagramElement [

	^ self subclassResponsibility
]

{ #category : 'accessing' }
OPRoassalShapeColorCommand class >> defaultColorsOfDiagramElements: diagramElements [

	^ (diagramElements select: [ :each |
		   each supportsColorChangeOfType: self colorAttribute ])
		  collect: [ :each | self defaultColorOf: each ]
		  as: Set
]

{ #category : 'testing' }
OPRoassalShapeColorCommand class >> isAbstract [

	^ self = OPRoassalShapeColorCommand or: [
		  self superclass = OPRoassalShapeColorCommand ]
]

{ #category : 'accessing' }
OPRoassalShapeColorCommand >> adaptedMenuSwatchColor [

	^ self subclassResponsibility
]

{ #category : 'accessing' }
OPRoassalShapeColorCommand >> color [

	^ self class color
]

{ #category : 'accessing' }
OPRoassalShapeColorCommand >> colorName [

	| colorName |
	colorName := self color name.
	colorName = #unnamed ifTrue: [ ^ '#' , self color asHexString ].
	^ colorName splitCamelCase last capitalized
]

{ #category : 'execution' }
OPRoassalShapeColorCommand >> commandFor: aDiagramElement [
	^ OPChangeDiagramElementStylePropertyCommand
		element: aDiagramElement
		property: self class colorAttribute
		value: (self class colorFor: aDiagramElement)
]

{ #category : 'accessing - defaults' }
OPRoassalShapeColorCommand >> currentColors [

	^ (diagramElements select: [ :each |
		   each supportsColorChangeOfType: self class colorAttribute ])
		  collect: [ :each | self class currentColorOf: each ]
		  as: Set
]

{ #category : 'accessing - defaults' }
OPRoassalShapeColorCommand >> defaultColors [

	^ self class defaultColorsOfDiagramElements: diagramElements
]

{ #category : 'accessing' }
OPRoassalShapeColorCommand >> defaultMenuIconFormSet [

	| form |
	form := Form extent: 25 @ 20 depth: 32.
	form fillColor: self adaptedMenuSwatchColor.
	form borderWidth: 1 color: OPDiagramTheme current mutedInkColor.
	^ FormSet form: form
]

{ #category : 'accessing' }
OPRoassalShapeColorCommand >> defaultMenuItemName [

	| isDefault isCurrent |
	isDefault := self defaultColors allSatisfy: [ :each |
		             each = self color ].
	isCurrent := self currentColors allSatisfy: [ :each |
		             each = self color ].
	^ String streamContents: [ :s |
		  s << self colorName.
		  isDefault ifTrue: [ s << ' (default)' ].
		  isCurrent ifTrue: [ s << ' [selected]' ] ]
]

{ #category : 'execution' }
OPRoassalShapeColorCommand >> execute [
	| targetElements commands |
	targetElements := diagramElements select: [ :eachElement |
		eachElement supportsColorChangeOfType: self class colorAttribute ].
	targetElements ifEmpty: [ ^ self ].
	commands := targetElements collect: [ :eachElement |
		self commandFor: eachElement ].
	self undoManager
		ifNotNil: [ :activeUndoManager |
			activeUndoManager inTransaction: [
				commands do: [ :eachCommand | activeUndoManager execute: eachCommand ] ] ]
		ifNil: [ commands do: [ :eachCommand | eachCommand execute ] ]
]
