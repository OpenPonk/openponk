"
Mock view model for OPTestRelationModel. 
Used exclusively for testing relationship handler logic and domain model attachment.
"
Class {
	#name : 'OPTestRelationViewModel',
	#superclass : 'OPTestModelViewModel',
	#category : 'OpenPonk-Core-Tests-Controllers',
	#package : 'OpenPonk-Core-Tests',
	#tag : 'Controllers'
}

{ #category : 'accessing' }
OPTestRelationViewModel class >> modelClass [
    ^ OPTestRelationModel
]

{ #category : 'construction' }
OPTestRelationViewModel >> attachModelFrom: sourceViewModel to: targetViewModel [
	self model source: sourceViewModel model.
	self model target: targetViewModel model.
]

{ #category : 'private' }
OPTestRelationViewModel >> basicRemoveModel [
	self modelRootViewModel model entities remove: self model ifAbsent: [ ]
]

{ #category : 'accessing' }
OPTestRelationViewModel >> creationPriority [

	^ 200
]

{ #category : 'accessing' }
OPTestRelationViewModel >> dependingOnElements [

	| dependencies |
	dependencies := super dependingOnElements asSet.
	self modelSource ifNotNil: [ :sourceModel | dependencies add: sourceModel ].
	self modelTarget ifNotNil: [ :targetModel | dependencies add: targetModel ].
	^ dependencies
]

{ #category : 'accessing' }
OPTestRelationViewModel >> modelSource [

	^ self model source
]

{ #category : 'accessing' }
OPTestRelationViewModel >> modelTarget [

	^ self model target
]
