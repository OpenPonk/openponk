"
Trait combining OPTColoredAsFill and OPTBorderColoredAsStroke to manage both fill and border (stroke) colors from style properties.
"
Trait {
	#name : 'OPTColoredAsFillAndBorderColoredAsStroke',
	#traits : 'OPTColoredAsFill + OPTBorderColoredAsStroke',
	#classTraits : 'OPTColoredAsFill classTrait + OPTBorderColoredAsStroke classTrait',
	#category : 'OpenPonk-Core-DiagramElements',
	#package : 'OpenPonk-Core',
	#tag : 'DiagramElements'
}

{ #category : 'rendering' }
OPTColoredAsFillAndBorderColoredAsStroke >> updateOwnRenderFromStyles [

	self updateColorFromStyles.
	self updateBorderColorFromStyles.
	super updateOwnRenderFromStyles.
	self roassalShape signalUpdate
]
