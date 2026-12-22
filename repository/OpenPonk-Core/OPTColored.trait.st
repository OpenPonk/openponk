"
Trait providing basic behavior for colored elements, bridging style properties to their visual representation.
"
Trait {
	#name : 'OPTColored',
	#category : 'OpenPonk-Core-DiagramElements',
	#package : 'OpenPonk-Core',
	#tag : 'DiagramElements'
}

{ #category : 'accessing' }
OPTColored >> color [

	^ self shouldBeImplemented
]

{ #category : 'accessing' }
OPTColored >> renderedColor [

	^ self shouldBeImplemented
]

{ #category : 'initialization' }
OPTColored >> updateColorFromStyles [

	self withBaseAppearanceUpdateDo: [ self updateRoassalShapeColorFromStyles ]
]

{ #category : 'rendering' }
OPTColored >> updateOwnRenderFromStyles [

	self updateColorFromStyles.
	super updateOwnRenderFromStyles.
	self roassalShape signalUpdate
]

{ #category : 'initialization' }
OPTColored >> updateRoassalShapeColorFromStyles [

	self roassalShape color: self renderedColor
]
