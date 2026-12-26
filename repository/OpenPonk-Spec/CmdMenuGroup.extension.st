Extension { #name : 'CmdMenuGroup' }

{ #category : '*OpenPonk-Spec' }
CmdMenuGroup >> buildSpecMenuInlineOn: aGroup [
	self contents do: [ :each | each buildSpecMenuOn: aGroup ]
]

{ #category : '*OpenPonk-Spec' }
CmdMenuGroup >> buildSpecMenuOn: aMenu [
	"Builds this group onto a Spec menu presenter, skipping inactive groups."

	self isActive ifFalse: [ ^ self ].
	aMenu addGroup: [ :group |
			self isInlined
				ifTrue: [ self buildSpecMenuInlineOn: group ]
				ifFalse: [
						| groupIcon |
						groupIcon := self iconName
							             ifNotNil: [ :iconName | group application iconProvider iconNamed: iconName ifAbsent: [ self icon ] ]
							             ifNil: [ self icon ].
						group addItem: [ :item |
								item
									name: self name;
									icon: groupIcon;
									enabled: [ self isMenuItemEnabled ].
								self buildSpecSubMenuOn: item ] ] ]
]

{ #category : '*OpenPonk-Spec' }
CmdMenuGroup >> buildSpecSubMenuOn: aMenuItem [

	| menu |
	menu := SpMenuPresenter newApplication: aMenuItem application.
	aMenuItem subMenu: menu.
	menu addGroup: [ :group | self buildSpecMenuInlineOn: group ]
]

{ #category : '*OpenPonk-Spec' }
CmdMenuGroup >> isMenuItemEnabled [

	^ self contents anySatisfy: [ :each | each isMenuItemEnabled ]
]
