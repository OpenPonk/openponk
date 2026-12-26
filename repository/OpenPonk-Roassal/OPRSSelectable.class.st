"
Interaction responsible for the visual selection state of a shape. 
When a user clicks a shape, highlights it (usually with a specific border color) and displays associated adornments (like context icons).
"
Class {
	#name : 'OPRSSelectable',
	#superclass : 'RSHighlightable',
	#instVars : [
		'adornmentBuilder'
	],
	#category : 'OpenPonk-Roassal-Interactions',
	#package : 'OpenPonk-Roassal',
	#tag : 'Interactions'
}

{ #category : 'accessing' }
OPRSSelectable class >> highlightAdornments: aBlock [

	^ self new
		  highlightAdornments: aBlock;
		  yourself
]

{ #category : 'accessing' }
OPRSSelectable class >> highlightBorderColor: aColor [

	^ self new
		  highlightBorderColor: aColor;
		  yourself
]

{ #category : 'accessing' }
OPRSSelectable class >> highlightBorderColorBlue [

	^ self highlightBorderColor: [ OPRSTheme current selectionColor ]
]

{ #category : 'accessing' }
OPRSSelectable class >> highlightColor: aColor [

	^ self new
		  highlightColor: aColor;
		  yourself
]

{ #category : 'accessing' }
OPRSSelectable class >> highlightColorBlue [

	^ self highlightColor: [ OPRSTheme current selectionColor ]
]

{ #category : 'announcer' }
OPRSSelectable >> announceHighlight: shape source: shapeOrCanvas [

	(shape propertyAt: self class ifAbsent: [ ^ self ]) announce: [ 
		RSHighlightEvent new
			interaction: self;
			shape: shape;
			source: shapeOrCanvas ]
]

{ #category : 'announcer' }
OPRSSelectable >> announceUnHightlight: shape source: shapeOrCanvas [

	(shape propertyAt: self class ifAbsent: [ ^ self ]) announce: [ 
		RSUnHighlightEvent new
			interaction: self;
			shape: shape;
			source: shapeOrCanvas ]
]

{ #category : 'hooks' }
OPRSSelectable >> clicked: aShape by: anEvent [

	aShape canvas
		propertyAt: OPRSSelectableCanvas
		ifPresent: [ :selectableCanvasInteraction |
			| currentlySelectedShapes |
			currentlySelectedShapes := selectableCanvasInteraction
				                           selectedShapes.
			selectableCanvasInteraction
				selectShapes: (anEvent metaKeyPressed
						 ifTrue: [
							 (currentlySelectedShapes includes: aShape)
								 ifTrue: [
								 RSGroup withAll:
									 (currentlySelectedShapes copyWithout: aShape) ]
								 ifFalse: [
									 (RSGroup withAll: currentlySelectedShapes)
										 add: aShape;
										 yourself ] ]
						 ifFalse: [ RSGroup with: aShape ])
				byEvent: anEvent ]
		ifAbsent: [
			self error:
				'OPRSSelectable requires OPRSSelectableCanvas on canvas' ]
]

{ #category : 'hooks' }
OPRSSelectable >> deselect: aShape [
	aShape canvas ifNil: [ ^ self ].
	aShape canvas propertyAt: OPRSSelectableCanvas ifPresent: [ :interaction |
		| current |
		current := interaction selectedShapes.
		(current includes: aShape) ifTrue: [
			interaction 
				selectShapes: (RSGroup withAll: (current copyWithout: aShape))
				byEvent: (RSMouseClick new canvas: aShape canvas; shape: aShape; yourself) ] ]
]

{ #category : 'hooks' }
OPRSSelectable >> fakeClicked: aShape [
	"variant with fake event"

	self clicked: aShape by: (RSMouseLeftClick new
			 canvas: aShape canvas;
			 shape: aShape;
			 position: aShape position;
			 yourself)
]

{ #category : 'accessing' }
OPRSSelectable >> highlightAdornments: aBlock [
	"Show adornments (little icons with actions). The block receives an OPRSAdornmentBuilder"

	| builder |
	builder := OPRSAdornmentBuilder new.
	aBlock value: builder.
	adornmentBuilder := builder.

	self
		when: RSHighlightEvent do: [ :evt | builder showOn: evt shape ] for: self;
		when: RSUnHighlightEvent do: [ :evt | builder hide ] for: self
]

{ #category : 'accessing' }
OPRSSelectable >> highlightBorderColor: aColor [
	"Set the border color"

	self
		when: RSHighlightEvent do: [ :event |
				(OPRSAppearanceState forShape: event shape)
					setStrokeOfLayerKey: OPRSAppearanceState selectionLayerKey
					priority: OPRSAppearanceState selectionPriority
					color: aColor
					width: nil ]
		for: self;
		when: RSUnHighlightEvent do: [ :event |
			OPRSAppearanceState forShape: event shape ifPresent: [ :state | state removeLayerKey: OPRSAppearanceState selectionLayerKey ] ]
		for: self
]

{ #category : 'public' }
OPRSSelectable >> highlightColor: aColor [

	self
		when: RSHighlightEvent do: [ :event |
				| targetShape |
				targetShape := event shape.
				targetShape isLine
					ifTrue: [
							(OPRSAppearanceState forShape: targetShape)
								setStrokeOfLayerKey: OPRSAppearanceState selectionLayerKey
								priority: OPRSAppearanceState selectionPriority
								color: aColor
								width: nil ]
					ifFalse: [
							(OPRSAppearanceState forShape: targetShape)
								setFillOfLayerKey: OPRSAppearanceState selectionLayerKey
								priority: OPRSAppearanceState selectionPriority
								color: aColor ] ]
		for: self;
		when: RSUnHighlightEvent do: [ :event |
			OPRSAppearanceState forShape: event shape ifPresent: [ :state | state removeLayerKey: OPRSAppearanceState selectionLayerKey ] ]
		for: self
]

{ #category : 'hooks' }
OPRSSelectable >> onShape: aShape [

	aShape propertyAt: self class put: self.
	aShape
		when: RSMouseLeftClick
		do: [ :evt | self clicked: aShape by: evt ]
		for: self
]

{ #category : 'accessing - keys' }
OPRSSelectable >> propertyKey [

	^ propertyKey ifNil: [ propertyKey := #selectedShapes ]
]

{ #category : 'updating' }
OPRSSelectable >> updateColorsFromTheme [

	adornmentBuilder ifNotNil: [ :builder | builder updateColorsFromTheme ]
]
