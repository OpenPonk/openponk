"
Represents the root visual model of a diagram. 
Specialized bound node containing metadata such as the diagram's name, documentation, and the coordinate resolution for the rendering canvas.
"
Class {
	#name : 'OPDiagram',
	#superclass : 'OPBoundNode',
	#instVars : [
		'name',
		'styleSheet',
		'diagramThemeOverride'
	],
	#category : 'OpenPonk-Core-DiagramElements',
	#package : 'OpenPonk-Core',
	#tag : 'DiagramElements'
}

{ #category : 'ston-core' }
OPDiagram class >> stonAllInstVarNames [

	"Override to encode my instances using a custom set of instance variables or to define their order."

	^ super stonAllInstVarNames , #( #name )
]

{ #category : 'accessing' }
OPDiagram >> canvas: aCanvas [

	self isRendered ifTrue: [
		self
			assert: roassalShape canvas = aCanvas
			description:
			'Reusing same diagram element for 2 canvases not allowed'.
		^ self ].
	roassalShape := aCanvas.
	self updateRenderFromSelf
]

{ #category : 'accessing' }
OPDiagram >> defaultStyleSheet [
	^ self findPlugin
		ifNotNil: [ :plugin | plugin styleSheet copy ]
		ifNil: [ OPStyleSheet new ]
]

{ #category : 'accessing' }
OPDiagram >> diagramTheme [

	^ diagramThemeOverride ifNil: [ OPDiagramTheme current ]
]

{ #category : 'private' }
OPDiagram >> findPlugin [
	| model matchingPlugins |
	model := self ownModelElement ifNil: [ self modelElement ].
	model ifNil: [ ^ nil ].
	matchingPlugins := OPPluginRegistry default plugins select: [ :eachPlugin | eachPlugin isPluginFor: model ].
	matchingPlugins ifEmpty: [ ^ nil ].
	matchingPlugins size = 1 ifTrue: [ ^ matchingPlugins anyOne ].
	^ (matchingPlugins sorted: [ :a :b | a class allSuperclasses includes: b class ]) first
]

{ #category : 'testing' }
OPDiagram >> hasEdgeAttachedToEdge [

	^ self allOwnedElements anySatisfy: [ :each | each isEdge and: [ each isAttachedToEdge ] ]
]

{ #category : 'testing' }
OPDiagram >> isRendered [

	^ roassalShape isNotNil
]

{ #category : 'accessing' }
OPDiagram >> minimumExportVersion [

	| baseVersion |
	baseVersion := self hasEdgeAttachedToEdge
		               ifTrue: [ 3 ]
		               ifFalse: [ super minimumExportVersion ].
	^ self allOwnedElements inject: baseVersion into: [ :maxVersion :eachElement | maxVersion max: eachElement minimumExportVersion ]
]

{ #category : 'accessing' }
OPDiagram >> modelElementType [

	^ self modelElement className
]

{ #category : 'accessing' }
OPDiagram >> name [

	^ name ifNil: [ self modelElement name ]
]

{ #category : 'accessing' }
OPDiagram >> name: anObject [

	name := anObject
]

{ #category : 'initialization' }
OPDiagram >> ownedElement: aShape willRenderIn: aCanvas [

	self canvas: aCanvas
]

{ #category : 'removing' }
OPDiagram >> removeRender [

	self ownedElements do: [ :each | each removeRender ].
	roassalShape ifNil: [ ^ self ].
	self attachedShapesDo: [ :each | each remove ].
	roassalShape := nil
]

{ #category : 'rendering' }
OPDiagram >> renderBasicShape [

	"diagram cannot be rendered directly now, only its owned elements"

	^ nil
]

{ #category : 'rendering' }
OPDiagram >> renderBasicShapeIn: aCanvas [

	self isRendered ifTrue: [ 
		roassalShape canvas = aCanvas ifFalse: [ 
			self error:
				'Reusing same diagram element for 2 canvases not allowed' ] ]
]

{ #category : 'rendering' }
OPDiagram >> renderShapeDetails [
	"diagram cannot be rendered directly now, only its owned elements"

	^ nil
]

{ #category : 'interactions' }
OPDiagram >> shouldBePositionableByUser [

	^ false
]

{ #category : 'accessing' }
OPDiagram >> styleSheet [
	^ styleSheet ifNil: [ styleSheet := self defaultStyleSheet ]
]

{ #category : 'accessing' }
OPDiagram >> styleSheet: aStyleSheet [
	styleSheet := aStyleSheet
]

{ #category : 'initialization' }
OPDiagram >> updateFromRender [
	self bounds: (OPNodeBounds
		withPosition: 0 @ 0
		extent: roassalShape encompassingRectangle extent)
]

{ #category : 'rendering' }
OPDiagram >> updateRenderFromTheme [

	self isRendered ifFalse: [ ^ self ].
	diagramThemeOverride
		ifNotNil: [ :override | OPDiagramTheme use: override during: [ super updateRenderFromTheme ] ]
		ifNil: [ super updateRenderFromTheme ]
]

{ #category : 'accessing' }
OPDiagram >> useDiagramTheme: aDiagramTheme during: aBlock [

	| previousOverride |
	previousOverride := diagramThemeOverride.
	diagramThemeOverride := aDiagramTheme.
	^ aBlock ensure: [ diagramThemeOverride := previousOverride ]
]
