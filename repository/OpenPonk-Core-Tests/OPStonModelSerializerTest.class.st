"
Unit tests for STON-based model serialization, verifying stream and string roundtrips as well as legacy UUID deserialization.
"
Class {
	#name : 'OPStonModelSerializerTest',
	#superclass : 'OPModelSerializerTest',
	#category : 'OpenPonk-Core-Tests-Persistence',
	#package : 'OpenPonk-Core-Tests',
	#tag : 'Persistence'
}

{ #category : 'accessing' }
OPStonModelSerializerTest >> serializerClass [

	^ OPStonModelSerializer
]

{ #category : 'tests' }
OPStonModelSerializerTest >> testFromStonLegacyByteArrayUuid [

	| parsedUuid expectedUuid |
	parsedUuid := STON fromString: 'UUID[''0102030405060708090a0b0c0d0e0f10'']'.
	expectedUuid := UUID new
		                uuidData: #[ 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 ];
		                yourself.
	self assert: parsedUuid equals: expectedUuid
]

{ #category : 'tests' }
OPStonModelSerializerTest >> testMetadataExportVersionHookAndTieBreaking [

	| v1Info v2Info v3Info v4Info plugin v2Model v3Model v2Folder v3Folder mementoSerializer v2InfoRead v3InfoRead loadedV3 |
	self assert: OPStonModelSerializer minImportVersion equals: 1.
	self assert: OPStonModelSerializer exportVersion equals: 2.
	self assert: OPStonModelSerializer maxImportVersion equals: 3.
	self assert: (serializer exportVersionForModel: model) equals: 2.

	v1Info := OPStonModelSerializer exportInfoForVersion: 1.
	v2Info := OPStonModelSerializer exportInfoForVersion: 2.
	v3Info := OPStonModelSerializer exportInfoForVersion: 3.
	v4Info := OPStonModelSerializer exportInfoForVersion: 4.
	self assert: (OPStonModelSerializer forExportInfo: v1Info) class identicalTo: OPStonModelSerializer.
	self assert: (OPStonModelSerializer forExportInfo: v2Info) class identicalTo: OPStonModelSerializer.
	self assert: (OPStonModelSerializer forExportInfo: v3Info) class identicalTo: OPStonModelSerializer.
	self should: [ OPStonModelSerializer forExportInfo: v4Info ] raise: OPUnsupportedSerializer.

	plugin := Mock new.
	plugin stub modelSerializerClass willReturn: OPTestVersionedStonModelSerializer.
	mementoSerializer := OPMementoDirectorySerializer forPlugin: plugin.

	v2Model := OPTestContainerModel new
		           name: 'v2-model';
		           yourself.
	v2Folder := FileSystem memory / 'model-v2-export'.
	mementoSerializer saveMemento: (OPMemento model: v2Model diagrams: #(  )) to: v2Folder.
	v2InfoRead := v2Folder / 'model' / OPExportInfo fileName readStreamDo: [ :aStream |
		              (NeoJSONReader on: aStream) nextAs: OPExportInfo ].
	self assert: v2InfoRead version equals: 2.

	v3Model := OPTestContainerModel new
		           name: 'v3-model';
		           yourself.
	v3Folder := FileSystem memory / 'model-v3-export'.
	mementoSerializer saveMemento: (OPMemento model: v3Model diagrams: #(  )) to: v3Folder.
	v3InfoRead := v3Folder / 'model' / OPExportInfo fileName readStreamDo: [ :aStream |
		              (NeoJSONReader on: aStream) nextAs: OPExportInfo ].
	self assert: v3InfoRead version equals: 3.

	loadedV3 := mementoSerializer loadMementoFrom: v3Folder.
	self assert: loadedV3 model name equals: 'v3-model'
]

{ #category : 'tests' }
OPStonModelSerializerTest >> testRoundtrip [

	| newModel |
	serializer serializeModel: model to: stream.
	newModel := serializer materializeModelFrom: stream contents readStream.
	self deny: newModel identicalTo: model.
	self assert: newModel equals: model
]

{ #category : 'tests' }
OPStonModelSerializerTest >> testSerializeAndMaterializeFromString [

	| serialized materialized |
	self assert: serializer formatName equals: #ston.
	serialized := serializer serializeModel: model.
	materialized := serializer materializeModelFromString: serialized.
	self deny: materialized identicalTo: model.
	self assert: materialized equals: model
]
