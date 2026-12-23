"
Verifies diagram-scoped tool window registration, lookup, class-based replacement, closed-window pruning, and singleton management.
"
Class {
	#name : 'OPDiagramWindowRegistryTest',
	#superclass : 'TestCase',
	#instVars : [
		'registry'
	],
	#category : 'OpenPonk-Spec-Tests-Windows',
	#package : 'OpenPonk-Spec-Tests',
	#tag : 'Windows'
}

{ #category : 'running' }
OPDiagramWindowRegistryTest >> setUp [

	super setUp.
	registry := OPDiagramWindowRegistry new
]

{ #category : 'running' }
OPDiagramWindowRegistryTest >> tearDown [

	registry ifNotNil: [ registry closeAll ].
	registry := nil.
	super tearDown
]

{ #category : 'tests' }
OPDiagramWindowRegistryTest >> testDefaultSetAndResetDefault [

	| customRegistry previousDefault |
	previousDefault := OPDiagramWindowRegistry default.
	customRegistry := OPDiagramWindowRegistry new.
	[
		OPDiagramWindowRegistry setDefault: customRegistry.
		self assert: OPDiagramWindowRegistry default identicalTo: customRegistry.
		OPDiagramWindowRegistry resetDefault.
		self deny: OPDiagramWindowRegistry default identicalTo: customRegistry ] ensure: [
		OPDiagramWindowRegistry setDefault: previousDefault ]
]

{ #category : 'tests' }
OPDiagramWindowRegistryTest >> testGuiForOfClassReusesSameClassAndReplacesDifferentClass [

	| controller firstGui secondGui thirdGui closedGui closeCalls |
	controller := Object new.
	closeCalls := OrderedCollection new.
	firstGui := SpLabelPresenter new.
	firstGui stub isOpen willReturn: true.
	firstGui stub close will: [ closeCalls add: #first ].
	secondGui := SpButtonPresenter new.
	secondGui stub isOpen willReturn: true.
	secondGui stub close will: [ closeCalls add: #second ].
	thirdGui := SpTextInputFieldPresenter new.
	thirdGui stub isOpen willReturn: true.
	thirdGui stub close will: [ closeCalls add: #third ].
	closedGui := SpLabelPresenter new.
	closedGui stub isOpen willReturn: false.
	closedGui stub close will: [ closeCalls add: #closed ].

	self assert: (registry guiFor: controller ofClass: SpLabelPresenter ifAbsentPut: [ firstGui ]) identicalTo: firstGui.
	self
		assert: (registry guiFor: controller ofClass: SpLabelPresenter ifAbsentPut: [ self fail: 'Same class must be reused' ])
		identicalTo: firstGui.
	self assertEmpty: closeCalls.

	self assert: (registry guiFor: controller ofClass: SpButtonPresenter ifAbsentPut: [ secondGui ]) identicalTo: secondGui.
	self assert: closeCalls asArray equals: #( #first ).
	self assertCollection: registry openGuis hasSameElements: { secondGui }.

	registry register: closedGui for: controller.
	self assert: (registry guiFor: controller ofClass: SpTextInputFieldPresenter ifAbsentPut: [ thirdGui ]) identicalTo: thirdGui.
	self assert: closeCalls asArray equals: #( #first ).
	self assertCollection: registry openGuis hasSameElements: { thirdGui }
]

{ #category : 'tests' }
OPDiagramWindowRegistryTest >> testRegisterLookupPruneClosedAndCloseAll [

	| controllerA controllerB openGuiA closedGuiA replacementGuiA openGuiB closeCalls |
	controllerA := Object new.
	controllerB := Object new.
	closeCalls := OrderedCollection new.
	openGuiA := Mock new.
	openGuiA stub isOpen willReturn: true.
	openGuiA stub close will: [ closeCalls add: #guiA ].

	self assert: (registry guiFor: controllerA ifAbsentPut: [ openGuiA ]) identicalTo: openGuiA.
	self assert: (registry guiFor: controllerA ifAbsentPut: [ self fail: 'Open GUI must be reused' ]) identicalTo: openGuiA.
	self assertCollection: registry openGuis hasSameElements: { openGuiA }.

	closedGuiA := Mock new.
	closedGuiA stub isOpen willReturn: false.
	registry register: closedGuiA for: controllerA.
	replacementGuiA := Mock new.
	replacementGuiA stub isOpen willReturn: true.
	replacementGuiA stub close will: [ closeCalls add: #replacementA ].
	self assert: (registry guiFor: controllerA ifAbsentPut: [ replacementGuiA ]) identicalTo: replacementGuiA.

	openGuiB := Mock new.
	openGuiB stub isOpen willReturn: true.
	openGuiB stub close will: [ closeCalls add: #guiB ].
	registry register: openGuiB for: controllerB.
	self assertCollection: registry openGuis hasSameElements: {
			replacementGuiA.
			openGuiB }.

	registry unregister: replacementGuiA.
	self assertCollection: registry openGuis hasSameElements: { openGuiB }.

	registry closeAll.
	self assertCollection: closeCalls hasSameElements: #( #guiB ).
	self assertEmpty: registry openGuis
]

{ #category : 'tests' }
OPDiagramWindowRegistryTest >> testUnregisterControllerPruneClosedAndNilControllerGuard [

	| controllerA controllerB openGui closedGui |
	controllerA := Object new.
	controllerB := Object new.
	openGui := Mock new.
	openGui stub isOpen willReturn: true.
	openGui stub close willReturn: nil.
	closedGui := Mock new.
	closedGui stub isOpen willReturn: false.

	registry register: openGui for: nil.
	self assertEmpty: registry openGuis.

	registry
		register: openGui for: controllerA;
		register: closedGui for: controllerB.
	self assertCollection: registry openGuis hasSameElements: { openGui }.

	registry unregisterController: controllerA.
	self assertEmpty: registry openGuis.
	registry unregisterController: controllerA.
	self assertEmpty: registry openGuis.
	self assert: (registry guiFor: controllerA ifAbsent: [ #missing ]) identicalTo: #missing
]
