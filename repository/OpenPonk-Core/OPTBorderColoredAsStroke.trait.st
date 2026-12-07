"
Trait providing behavior to update and manage a border color mapped as a stroke color.
Used by diagram elements to bind style properties to Roassal shape stroke colors.
"
Trait {
	#name : 'OPTBorderColoredAsStroke',
	#category : 'OpenPonk-Core-DiagramElements',
	#package : 'OpenPonk-Core',
	#tag : 'DiagramElements'
}

{ #category : 'accessing' }
OPTBorderColoredAsStroke >> borderColor [

	^ self strokeColor
]

{ #category : 'accessing' }
OPTBorderColoredAsStroke >> defaultStrokeColor [

	^ Color black
]

{ #category : 'accessing' }
OPTBorderColoredAsStroke >> renderedBorderColor [

	^ self renderedStrokeColor
]

{ #category : 'accessing' }
OPTBorderColoredAsStroke >> renderedStrokeColor [

	^ self diagramTheme adaptStrokeColor: self strokeColor
]

{ #category : 'accessing' }
OPTBorderColoredAsStroke >> strokeColor [

	^ self
		  stylePropertyNamed: #strokeColor
		  ifAbsent: [ self defaultStrokeColor ]
]

{ #category : 'accessing' }
OPTBorderColoredAsStroke >> strokeColor: aColor [

	^ self stylePropertyNamed: #strokeColor put: aColor
]

{ #category : 'initialization' }
OPTBorderColoredAsStroke >> updateBorderColorFromStyles [

	self roassalShape propertyAt: OPRSSelectable ifPresent: [ :selectable |
			| key |
			key := selectable copyKey , 'border'.
			self roassalShape properties at: key ifPresent: [ :previousBorder |
					previousBorder do: [ :each | each color: self renderedBorderColor ].
					^ self ] ].
	self updateRoassalShapeBorderColorFromStyles
]

{ #category : 'rendering' }
OPTBorderColoredAsStroke >> updateOwnRenderFromStyles [

	self updateBorderColorFromStyles.
	super updateOwnRenderFromStyles.
	self roassalShape signalUpdate
]

{ #category : 'initialization' }
OPTBorderColoredAsStroke >> updateRoassalShapeBorderColorFromStyles [

	self roassalShape borderColor: self renderedBorderColor
]
