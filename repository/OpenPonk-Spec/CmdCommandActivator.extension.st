Extension { #name : 'CmdCommandActivator' }

{ #category : '*OpenPonk-Spec' }
CmdCommandActivator >> buildSpecMenuOn: aGroup [

	| menuIcon |
	self canExecuteCommand ifFalse: [ ^ self ].
	menuIcon := self command defaultMenuIconName
		            ifNotNil: [ :iconName | aGroup application iconProvider iconNamed: iconName ifAbsent: [ self menuItemIcon ] ]
		            ifNil: [ self menuItemIcon ].
	aGroup addItem: [ :item |
			item
				name: self menuItemName;
				icon: menuIcon;
				action: [ self executeCommand ] ]
]
