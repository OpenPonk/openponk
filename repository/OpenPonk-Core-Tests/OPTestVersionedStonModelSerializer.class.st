"
Test STON model serializer subclass that returns export version 3 for models flagged for v3 export, exercising feature-gated model versioning and serializer tie-breaking.
"
Class {
	#name : 'OPTestVersionedStonModelSerializer',
	#superclass : 'OPStonModelSerializer',
	#category : 'OpenPonk-Core-Tests-Persistence',
	#package : 'OpenPonk-Core-Tests',
	#tag : 'Persistence'
}

{ #category : 'accessing' }
OPTestVersionedStonModelSerializer >> exportVersionForModel: aModel [

	^ aModel name = 'v3-model'
		  ifTrue: [ 3 ]
		  ifFalse: [ super exportVersionForModel: aModel ]
]
