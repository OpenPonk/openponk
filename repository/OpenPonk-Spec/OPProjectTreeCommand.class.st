"
An abstract base class for Commander 2 context menu commands available within the OpenPonk project browser tree.
"
Class {
	#name : 'OPProjectTreeCommand',
	#superclass : 'CmCommand',
	#category : 'OpenPonk-Spec-Commands-ProjectTree',
	#package : 'OpenPonk-Spec',
	#tag : 'Commands-ProjectTree'
}

{ #category : 'testing' }
OPProjectTreeCommand class >> isAbstract [
	^ self = OPProjectTreeCommand
]

{ #category : 'converting' }
OPProjectTreeCommand >> asSpecCommand [
	"Answer a Spec2 command representation configured with the command name and optional icon."

	| specCommand |
	specCommand := super asSpecCommand.
	self context ifNotNil: [ :aContext | specCommand iconProvider: aContext application iconProvider ].
	self iconName ifNotNil: [ :anIconName | specCommand iconName: anIconName ].
	^ specCommand
]

{ #category : 'accessing' }
OPProjectTreeCommand >> iconName [
	"Answer the symbol representing the Spec2 menu icon for this command, or nil if no icon is specified."
	^ nil
]

{ #category : 'accessing' }
OPProjectTreeCommand >> projectController [
	^ self context projectController
]

{ #category : 'accessing' }
OPProjectTreeCommand >> selectedViewModel [
	^ self context selectedItem
]

{ #category : 'accessing' }
OPProjectTreeCommand >> workbench [
	^ self context workbench
]
