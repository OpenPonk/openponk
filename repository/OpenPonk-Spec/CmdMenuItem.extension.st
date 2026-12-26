Extension { #name : 'CmdMenuItem' }

{ #category : '*OpenPonk-Spec' }
CmdMenuItem >> buildSpecMenuOn: aMenu [
	self subclassResponsibility
]

{ #category : '*OpenPonk-Spec' }
CmdMenuItem >> isMenuItemEnabled [

	^ self subclassResponsibility
]
