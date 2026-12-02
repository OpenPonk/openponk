"
Abstract base class for serializers in OpenPonk. 
Provides common definitions for file extensions, formatting names, and versioning for importing and exporting project artifacts.
"
Class {
	#name : 'OPSerializer',
	#superclass : 'Object',
	#category : 'OpenPonk-Core-Persistence',
	#package : 'OpenPonk-Core',
	#tag : 'Persistence'
}

{ #category : 'metadata' }
OPSerializer class >> exportInfo [

	^ self exportInfoForVersion: self exportVersion
]

{ #category : 'metadata' }
OPSerializer class >> exportInfoForVersion: aVersion [

	^ OPExportInfo new
		  subject: self exportSubject;
		  version: aVersion;
		  format: self formatName;
		  yourself
]

{ #category : 'accessing' }
OPSerializer class >> exportSubject [

	^ self subclassResponsibility
]

{ #category : 'accessing' }
OPSerializer class >> exportVersion [

	^ self subclassResponsibility
]

{ #category : 'accessing' }
OPSerializer class >> fileExtension [

	^ self fileExtensions first
]

{ #category : 'accessing' }
OPSerializer class >> fileExtensions [

	^ { self formatName }
]

{ #category : 'metadata' }
OPSerializer class >> forExportInfo: anExportInfo [

	| possibleClasses |
	possibleClasses := self withAllSubclasses select: [ :each | each supportsExportInfo: anExportInfo ].
	possibleClasses ifEmpty: [
			OPUnsupportedSerializer signal:
				'This version of OpenPonk does not support given format/version of project file. Try loading the project in latest build' ].
	^ (possibleClasses sorted: [ :a :b |
			   a maxImportVersion = b maxImportVersion
				   ifTrue: [
						   a minImportVersion = b minImportVersion
							   ifTrue: [ a == self ]
							   ifFalse: [ a minImportVersion > b minImportVersion ] ]
				   ifFalse: [ a maxImportVersion > b maxImportVersion ] ]) first new
]

{ #category : 'metadata' }
OPSerializer class >> forExportInfoFile: aFile [

	^ self forExportInfo: (aFile asFileReference readStreamDo: [ :s | 
			   (NeoJSONReader on: s) nextAs: OPExportInfo ])
]

{ #category : 'formatting' }
OPSerializer class >> formatName [

	^ self subclassResponsibility
]

{ #category : 'accessing' }
OPSerializer class >> maxImportVersion [

	^ self exportVersion
]

{ #category : 'accessing' }
OPSerializer class >> minImportVersion [

	^ self subclassResponsibility
]

{ #category : 'metadata' }
OPSerializer class >> saveExportInfo: anExportInfo to: aDirectory [

	| exportInfoFile |
	exportInfoFile := aDirectory / anExportInfo class fileName.
	exportInfoFile
		ensureDelete;
		writeStreamDo: [ :stream | (OPJsonWriter on: stream) nextPut: anExportInfo ]
]

{ #category : 'metadata' }
OPSerializer class >> saveExportInfoTo: aDirectory [

	self saveExportInfo: self exportInfo to: aDirectory
]

{ #category : 'testing' }
OPSerializer class >> supportsExportInfo: anExportInfo [

	^ [ 
	  anExportInfo subject = self exportSubject and: [ 
		  anExportInfo format = self formatName and: [ 
			  anExportInfo version
				  between: self minImportVersion
				  and: self maxImportVersion ] ] ]
		  on: SubclassResponsibility
		  do: [ false ]
]

{ #category : 'accessing' }
OPSerializer >> fileExtension [
	^ self class fileExtension
]

{ #category : 'accessing' }
OPSerializer >> fileExtensions [
	^ self class fileExtensions
]

{ #category : 'formatting' }
OPSerializer >> formatName [
	^ self class formatName
]
