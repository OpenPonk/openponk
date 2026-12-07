"
Root Spec application definition for OpenPonk. 
Handles backend configuration and registers OpenPonk-specific icon providers.
"
Class {
	#name : 'OPApplication',
	#superclass : 'SpApplication',
	#classInstVars : [
		'current'
	],
	#category : 'OpenPonk-Spec-Application',
	#package : 'OpenPonk-Spec',
	#tag : 'Application'
}

{ #category : 'instance creation' }
OPApplication class >> current [

	^ current ifNil: [ current := self new ]
]

{ #category : 'instance creation' }
OPApplication class >> resetCurrent [

	current := nil
]

{ #category : 'instance creation' }
OPApplication class >> use: anApplication during: aBlock [

	| previous |
	previous := current.
	current := anApplication.
	^ aBlock ensure: [ current := previous ]
]

{ #category : 'private - factory' }
OPApplication >> newIconProvider [

	^ OPIconProvider new , StPharoDefaultIconProvider new
]

{ #category : 'running' }
OPApplication >> start [

	^ (OPProjectBrowser newApplication: self) open
]

{ #category : 'accessing - backend' }
OPApplication >> useBackend: aName with: aConfiguration [

	aName = #Morphic ifFalse: [ 
		self error: 'Only Morphic is supported by OpenPonk' ].
	^ super useBackend: aName with: aConfiguration
]
