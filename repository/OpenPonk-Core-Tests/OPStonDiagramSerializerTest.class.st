"
Tests for STON diagram serialization, feature-gated diagram export versioning (v2 vs v3), anchor balance persistence roundtrips, and legacy v1/v2 compatibility.
"
Class {
	#name : 'OPStonDiagramSerializerTest',
	#superclass : 'TestCase',
	#instVars : [
		'serializer'
	],
	#category : 'OpenPonk-Core-Tests-Persistence',
	#package : 'OpenPonk-Core-Tests',
	#tag : 'Persistence'
}

{ #category : 'helpers' }
OPStonDiagramSerializerTest >> newContainerWithEntitiesAndHostEdge [

	| container entityA entityB entityC hostRelation |
	container := OPTestContainerModel new.
	container instVarNamed: #uuid put: UUID new.
	entityA := OPTestEntityModel new.
	entityA instVarNamed: #uuid put: UUID new.
	entityB := OPTestEntityModel new.
	entityB instVarNamed: #uuid put: UUID new.
	entityC := OPTestEntityModel new.
	entityC instVarNamed: #uuid put: UUID new.
	hostRelation := OPTestRelationModel new.
	hostRelation instVarNamed: #uuid put: UUID new.
	hostRelation
		source: entityA;
		target: entityB.
	container
		add: entityA;
		add: entityB;
		add: entityC;
		add: hostRelation.
	^ {
		  container.
		  entityA.
		  entityB.
		  entityC.
		  hostRelation }
]

{ #category : 'helpers' }
OPStonDiagramSerializerTest >> readExportInfoFrom: aDirectory [

	^ aDirectory / OPExportInfo fileName readStreamDo: [ :stream | (NeoJSONReader on: stream) nextAs: OPExportInfo ]
]

{ #category : 'running' }
OPStonDiagramSerializerTest >> setUp [

	super setUp.
	OPPluginRegistry setDefault: (OPPluginRegistry new
			 add: OPTestPlugin new;
			 yourself).
	serializer := OPStonDiagramSerializer new
]

{ #category : 'running' }
OPStonDiagramSerializerTest >> tearDown [

	OPPluginRegistry resetDefault.
	super tearDown
]

{ #category : 'tests' }
OPStonDiagramSerializerTest >> testDiagramWithElementRequiringVersion3ExportsVersion3 [

	| fixture container entityA entityB plainDiagram plainNode versionedDiagram nestedContainer version3Element |
	fixture := self newContainerWithEntitiesAndHostEdge.
	container := fixture first.
	entityA := fixture second.
	entityB := fixture third.

	plainDiagram := OPOpenPonkDiagram forModelElement: container.
	plainNode := OPTestDiagramElement in: plainDiagram forModelElement: entityA.
	self assert: plainNode minimumExportVersion equals: 2.
	self assert: plainDiagram minimumExportVersion equals: 2.
	self assert: (serializer exportVersionForDiagrams: { plainDiagram }) equals: 2.
	self assert: (serializer exportVersionForDiagrams: #(  )) equals: 2.

	versionedDiagram := OPOpenPonkDiagram forModelElement: container.
	nestedContainer := OPTestDiagramElement in: versionedDiagram forModelElement: entityA.
	version3Element := OPTestVersion3DiagramElement in: nestedContainer forModelElement: entityB.
	self assert: version3Element minimumExportVersion equals: 3.
	self assert: versionedDiagram minimumExportVersion equals: 3.
	self
		assert: (serializer exportVersionForDiagrams: {
					 plainDiagram.
					 versionedDiagram })
		equals: 3
]

{ #category : 'tests' }
OPStonDiagramSerializerTest >> testEdgeAttachedDiagramExportsVersion3AndRoundtripsBalances [

	| fixture container entityA entityB entityC hostRelation childRelation plainDiagram anchoredDiagram nodeA nodeB nodeC hostEdge childEdge nestedDiagram nestedContainer nestedNodeA nestedNodeB nestedHostEdge nestedChildEdge folder mementoSerializer exportInfo loadedMemento loadedAnchoredDiagram loadedChildEdge |
	fixture := self newContainerWithEntitiesAndHostEdge.
	container := fixture first.
	entityA := fixture second.
	entityB := fixture third.
	entityC := fixture fourth.
	hostRelation := fixture fifth.
	childRelation := OPTestRelationModel new.
	childRelation instVarNamed: #uuid put: UUID new.
	childRelation
		source: entityC;
		target: hostRelation.
	container add: childRelation.

	plainDiagram := OPOpenPonkDiagram forModelElement: container.
	plainDiagram name: 'Plain'.

	anchoredDiagram := OPOpenPonkDiagram forModelElement: container.
	anchoredDiagram name: 'Anchored'.
	nodeA := OPTestDiagramElement in: anchoredDiagram forModelElement: entityA.
	nodeB := OPTestDiagramElement in: anchoredDiagram forModelElement: entityB.
	nodeC := OPTestDiagramElement in: anchoredDiagram forModelElement: entityC.
	hostEdge := (OPTestEdge in: anchoredDiagram forModelElement: hostRelation)
		            source: nodeA;
		            target: nodeB;
		            yourself.
	childEdge := (OPTestEdge in: anchoredDiagram forModelElement: childRelation)
		             source: nodeC;
		             target: hostEdge;
		             targetAnchorBalance: 0.35;
		             yourself.

	self
		assert: anchoredDiagram hasEdgeAttachedToEdge
		description: 'Diagram with edge attached to edge must report hasEdgeAttachedToEdge = true'.
	self
		assert: (serializer exportVersionForDiagrams: {
					 plainDiagram.
					 anchoredDiagram })
		equals: 3.

	nestedDiagram := OPOpenPonkDiagram forModelElement: container.
	nestedContainer := OPTestDiagramElement in: nestedDiagram forModelElement: entityC.
	nestedNodeA := OPTestDiagramElement in: nestedContainer forModelElement: entityA.
	nestedNodeB := OPTestDiagramElement in: nestedContainer forModelElement: entityB.
	nestedHostEdge := (OPTestEdge in: nestedContainer forModelElement: hostRelation)
		                  source: nestedNodeA;
		                  target: nestedNodeB;
		                  yourself.
	nestedChildEdge := (OPTestEdge in: nestedContainer forModelElement: childRelation)
		                   source: nestedHostEdge;
		                   target: nestedNodeA;
		                   sourceAnchorBalance: 0.65;
		                   yourself.
	self
		assert: nestedDiagram hasEdgeAttachedToEdge
		description: 'Nested edge attached to edge must trigger hasEdgeAttachedToEdge = true'.

	folder := FileSystem memory / 'v3-diagram-memento'.
	mementoSerializer := OPMementoDirectorySerializer forPlugin: OPTestPlugin new.
	mementoSerializer
		saveMemento: (OPMemento model: container diagrams: {
					 plainDiagram.
					 anchoredDiagram })
		to: folder.
	exportInfo := self readExportInfoFrom: folder / 'diagrams'.
	self assert: exportInfo version equals: 3.

	loadedMemento := mementoSerializer loadMementoFrom: folder.
	loadedAnchoredDiagram := loadedMemento diagrams detect: [ :each | each name = 'Anchored' ].
	loadedChildEdge := loadedAnchoredDiagram ownedElements detect: [ :each | each modelElement uuid = childRelation uuid ].
	self assert: loadedChildEdge target isEdge description: 'Materialized child edge target must remain the host edge'.
	self assert: loadedChildEdge target modelElement uuid equals: hostRelation uuid.
	self assert: loadedChildEdge sourceAnchorBalance identicalTo: nil.
	self assert: loadedChildEdge targetAnchorBalance equals: 0.35
]

{ #category : 'tests' }
OPStonDiagramSerializerTest >> testLegacyV1AndV2StonDiagramsLoadWithNilAnchorBalances [

	| fixture container entityA entityB hostRelation diagram nodeA nodeB hostEdge stonString folder diagramsFolder mementoSerializer loadedMemento loadedEdge |
	fixture := self newContainerWithEntitiesAndHostEdge.
	container := fixture first.
	entityA := fixture second.
	entityB := fixture third.
	hostRelation := fixture fifth.

	diagram := OPOpenPonkDiagram forModelElement: container.
	diagram name: 'LegacySton'.
	nodeA := OPTestDiagramElement in: diagram forModelElement: entityA.
	nodeB := OPTestDiagramElement in: diagram forModelElement: entityB.
	hostEdge := (OPTestEdge in: diagram forModelElement: hostRelation)
		            source: nodeA;
		            target: nodeB;
		            yourself.
	stonString := serializer serializeDiagram: diagram.

	#( 1 2 ) do: [ :legacyVersion |
			folder := FileSystem memory / 'legacy-ston' / legacyVersion asString.
			folder ensureCreateDirectory.
			(folder / 'model') ensureCreateDirectory.
			OPStonModelSerializer saveExportInfo: (OPStonModelSerializer exportInfoForVersion: legacyVersion) to: folder / 'model'.
			folder / 'model' / 'model.ston' writeStreamDo: [ :stream | OPStonModelSerializer new serializeModel: container to: stream ].
			diagramsFolder := folder / 'diagrams'.
			diagramsFolder ensureCreateDirectory.
			OPStonDiagramSerializer saveExportInfo: (OPStonDiagramSerializer exportInfoForVersion: legacyVersion) to: diagramsFolder.
			diagramsFolder / '1-LegacySton.ston' writeStreamDo: [ :stream | stream nextPutAll: stonString ].

			mementoSerializer := OPMementoDirectorySerializer forPlugin: OPTestPlugin new.
			loadedMemento := mementoSerializer loadMementoFrom: folder.
			loadedEdge := loadedMemento diagrams first ownedElements detect: [ :each | each isEdge ].
			self assert: loadedEdge sourceAnchorBalance identicalTo: nil.
			self assert: loadedEdge targetAnchorBalance identicalTo: nil ]
]

{ #category : 'tests' }
OPStonDiagramSerializerTest >> testMetadataAndExportInfoLookup [

	| v1Info v2Info v3Info v4Info |
	self assert: OPStonDiagramSerializer minImportVersion equals: 1.
	self assert: OPStonDiagramSerializer exportVersion equals: 2.
	self assert: OPStonDiagramSerializer maxImportVersion equals: 3.
	self assert: OPStonDiagramSerializer formatName equals: #ston.

	v1Info := OPStonDiagramSerializer exportInfoForVersion: 1.
	v2Info := OPStonDiagramSerializer exportInfoForVersion: 2.
	v3Info := OPStonDiagramSerializer exportInfoForVersion: 3.
	v4Info := OPStonDiagramSerializer exportInfoForVersion: 4.
	self assert: (OPSerializer forExportInfo: v1Info) class identicalTo: OPStonDiagramSerializer.
	self assert: (OPSerializer forExportInfo: v2Info) class identicalTo: OPStonDiagramSerializer.
	self assert: (OPSerializer forExportInfo: v3Info) class identicalTo: OPStonDiagramSerializer.
	self should: [ OPSerializer forExportInfo: v4Info ] raise: OPUnsupportedSerializer
]

{ #category : 'tests' }
OPStonDiagramSerializerTest >> testNodeToNodeDiagramExportsVersion2AndOmitsAnchorKeys [

	| fixture container entityA entityB hostRelation diagram nodeA nodeB hostEdge stonString folder mementoSerializer exportInfo loadedMemento loadedEdge |
	fixture := self newContainerWithEntitiesAndHostEdge.
	container := fixture first.
	entityA := fixture second.
	entityB := fixture third.
	hostRelation := fixture fifth.

	diagram := OPOpenPonkDiagram forModelElement: container.
	diagram name: 'Plain'.
	nodeA := OPTestDiagramElement in: diagram forModelElement: entityA.
	nodeB := OPTestDiagramElement in: diagram forModelElement: entityB.
	hostEdge := (OPTestEdge in: diagram forModelElement: hostRelation)
		            source: nodeA;
		            target: nodeB;
		            yourself.

	self
		deny: diagram hasEdgeAttachedToEdge
		description: 'Diagram without edge-to-edge connections must report hasEdgeAttachedToEdge = false'.
	self assert: (serializer exportVersionForDiagrams: { diagram }) equals: 2.
	stonString := serializer serializeDiagram: diagram.
	self
		deny: (stonString includesSubstring: 'sourceAnchorBalance')
		description: 'STON output for node-to-node edges must omit nil sourceAnchorBalance'.
	self
		deny: (stonString includesSubstring: 'targetAnchorBalance')
		description: 'STON output for node-to-node edges must omit nil targetAnchorBalance'.

	folder := FileSystem memory / 'v2-diagram-memento'.
	mementoSerializer := OPMementoDirectorySerializer forPlugin: OPTestPlugin new.
	mementoSerializer saveMemento: (OPMemento model: container diagrams: { diagram }) to: folder.
	exportInfo := self readExportInfoFrom: folder / 'diagrams'.
	self assert: exportInfo version equals: 2.

	loadedMemento := mementoSerializer loadMementoFrom: folder.
	loadedEdge := loadedMemento diagrams first ownedElements detect: [ :each | each isEdge ].
	self assert: loadedEdge sourceAnchorBalance identicalTo: nil.
	self assert: loadedEdge targetAnchorBalance identicalTo: nil
]
