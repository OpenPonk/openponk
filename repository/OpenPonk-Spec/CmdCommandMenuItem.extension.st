Extension { #name : 'CmdCommandMenuItem' }

{ #category : '*OpenPonk-Spec' }
CmdCommandMenuItem >> buildSpecMenuOn: aGroup [
	activator buildSpecMenuOn: aGroup
]

{ #category : '*OpenPonk-Spec' }
CmdCommandMenuItem >> isMenuItemEnabled [

	^ activator isCommandEnabled
]
