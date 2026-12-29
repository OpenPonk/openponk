"
Unit tests for OPProjectDirectorySerializer. 
Verifies the correct decomposition and serialization of an OPProject into its constituent models and diagrams within a directory structure.
"
Class {
	#name : 'OPProjectDirectorySerializerTest',
	#superclass : 'TestCase',
	#instVars : [
		'persistence'
	],
	#category : 'OpenPonk-Core-Tests-Persistence',
	#package : 'OpenPonk-Core-Tests',
	#tag : 'Persistence'
}

{ #category : 'running' }
OPProjectDirectorySerializerTest >> setUp [

	super setUp.
	persistence := OPProjectDirectorySerializer new.
	OPPluginRegistry setDefaultForTesting
]

{ #category : 'running' }
OPProjectDirectorySerializerTest >> tearDown [

	OPPluginRegistry resetDefault.
	super tearDown
]

{ #category : 'tests' }
OPProjectDirectorySerializerTest >> testCreateFolderStructure [

	| root |
	root := FileSystem memory root / 'project'.
	persistence directory: root.
	self assert: persistence directory equals: root.
	persistence saveProject: OPProject new.
	self assert: root isDirectory description: 'Serializer should create root project directory'.
	self assert: (root / 'project.json') isFile description: 'Serializer should write project.json file'.
	self assert: (root / 'models.json') isFile description: 'Serializer should write models.json file'.
	self assert: (root / 'models') isDirectory description: 'Serializer should create models subdirectory'
]

{ #category : 'tests' }
OPProjectDirectorySerializerTest >> testDeleteOldModels [

	| models folder modelsFolder |
	folder := FileSystem memory root.
	modelsFolder := folder / 'models'.
	models := {
		          (OPTestEntityModel new uuid: UUID new).
		          OPTestEntityModel new }.
	persistence directory: folder.
	persistence
		saveMemento: (OPMemento model: models first diagrams: #(  ))
		with: (OPMementoDirectorySerializer forPlugin: OPTestPlugin new).
	persistence
		saveMemento: (OPMemento model: models second diagrams: #(  ))
		with: (OPMementoDirectorySerializer forPlugin: OPTestPlugin new).
	self assert: modelsFolder children size equals: 2.
	persistence removeModelsNotIn: models allButLast.
	self assert: modelsFolder children size equals: 1.
	self
		assert: modelsFolder children anyOne basename
		equals: models first uuid asString
]

{ #category : 'tests' }
OPProjectDirectorySerializerTest >> testModelReferences [
	| result models |
	models := OPPluginRegistry default plugins collect: [ :each | each modelClass new ].
	result := STON fromString: (String streamContents: [ :stream | stream << (persistence modelReferencesToJson: models) ]).
	self assert: result size equals: models size.
	self assert: (result collect: [ :each | each at: #plugin ]) asSet equals: (OPPluginRegistry default plugins collect: #className) asSet
]

{ #category : 'tests' }
OPProjectDirectorySerializerTest >> testNoModelReferences [

	| result |
	result := String streamContents: [ :stream | stream << (persistence modelReferencesToJson: #(  )) ].
	self assert: result equals: '[ ]'.
	self assertEmpty: (STON fromString: result)
]

{ #category : 'tests' }
OPProjectDirectorySerializerTest >> testProjectFile [

	| result resultString |
	resultString := String streamContents: [ :stream | 
		                stream
		                << (persistence projectToJson: (OPProject new
					                  name: 'My Project';
					                  uuid:
						                  (UUID fromString:
								                   '7f5ee44a-1655-4061-a78e-db9578a2226c'))) ].
	result := STON fromString: resultString.
	(result at: 'export') at: 'timestamp' put: '0'.
	self assert: result equals: { 
			('project' -> { 
				 ('name' -> 'My Project').
				 ('uuid' -> '7f5ee44a-1655-4061-a78e-db9578a2226c') } asDictionary).
			('export' -> { 
				 ('exporter' -> 'OpenPonk').
				 ('timestamp' -> '0') } asDictionary) } asDictionary
]

{ #category : 'tests' }
OPProjectDirectorySerializerTest >> testSaveDiagramSanitizesUnsafeAndNilDiagramNames [

	| model unnamedModel slashDiagram windowsCharsDiagram dotDotDiagram emptyDiagram nilDiagram memento serializer folder savedNames loadedMemento loadedNames project projectController zipFile loadedProject |
	model := OPTestContainerModel new
		         name: 'Root';
		         yourself.
	model instVarNamed: #uuid put: UUID new.
	unnamedModel := OPTestContainerModel new.
	unnamedModel instVarNamed: #uuid put: UUID new.
	unnamedModel stub name willReturn: nil.

	slashDiagram := (OPOpenPonkDiagram forModelElement: model)
		                name: 'Input/Output';
		                yourself.
	windowsCharsDiagram := (OPOpenPonkDiagram forModelElement: model)
		                       name: 'A:B*C?D';
		                       yourself.
	dotDotDiagram := (OPOpenPonkDiagram forModelElement: model)
		                 name: '..';
		                 yourself.
	emptyDiagram := (OPOpenPonkDiagram forModelElement: model)
		                name: '';
		                yourself.
	nilDiagram := OPOpenPonkDiagram forModelElement: unnamedModel.

	memento := OPMemento model: model diagrams: {
			           slashDiagram.
			           windowsCharsDiagram.
			           dotDotDiagram.
			           emptyDiagram }.
	serializer := OPMementoDirectorySerializer forPlugin: OPTestPlugin new.
	folder := FileSystem memory root / 'sanitized-memento'.
	serializer saveMemento: memento to: folder.
	serializer saveDiagram: nilDiagram to: folder / 'diagrams' index: 5.

	savedNames := ((folder / 'diagrams') files reject: [ :eachFile | eachFile basename = OPExportInfo fileName ])
		              collect: #basename
		              as: Array.
	self
		assertCollection: savedNames
		hasSameElements: #( '1-Input_Output.ston' '2-A_B_C_D.ston' '3-unnamed.ston' '4-diagram.ston' '5-diagram.ston' ).

	(folder / 'diagrams' / '5-diagram.ston') ensureDelete.
	loadedMemento := serializer loadMementoFrom: folder.
	loadedNames := loadedMemento diagrams collect: [ :eachDiagram | eachDiagram instVarNamed: #name ] as: Array.
	self assertCollection: loadedNames hasSameElements: #( 'Input/Output' 'A:B*C?D' '..' '' ).

	project := OPProject named: 'Slash Roundtrip'.
	project addModel: model.
	project addDiagram: slashDiagram.
	projectController := OPProjectController forProject: project.
	zipFile := FileSystem memory root / 'slash-roundtrip.opp'.
	projectController saveProjectTo: zipFile.
	loadedProject := OPProjectController fromFile: zipFile.
	self assert: loadedProject diagrams first name equals: 'Input/Output'
]
