"
Verifies that commands correctly declare whether their execution alters domain model semantics for undo tracking.
"
Class {
	#name : 'OPCommandAffectsModelTest',
	#superclass : 'TestCase',
	#category : 'OpenPonk-Core-Tests-UndoRedo',
	#package : 'OpenPonk-Core-Tests',
	#tag : 'UndoRedo'
}

{ #category : 'tests' }
OPCommandAffectsModelTest >> testAffectsDiagramVisibilityForDiagram [

	| project container diagram otherDiagram projectController diagramController entity showCommand hideCommand boundsCommand compositeWithVisibility compositeWithoutVisibility |
	project := OPProject new.
	container := OPTestContainerModel new.
	entity := OPTestEntityModel new.
	container add: entity.
	project addModel: container.
	diagram := OPOpenPonkDiagram forModelElement: container.
	otherDiagram := OPOpenPonkDiagram forModelElement: container.
	project
		addDiagram: diagram;
		addDiagram: otherDiagram.
	projectController := OPProjectController forProject: project.
	diagramController := OPTestDiagramController new.
	projectController addDiagramController: diagramController.
	diagramController
		model: container;
		diagramElement: diagram;
		canvasPresenter: (OPHeadlessCanvasPresenter new
				 canvas: RSCanvas new;
				 yourself).

	showCommand := OPShowDiagramElementCommand model: entity diagramController: diagramController.
	hideCommand := OPHideDiagramElementCommand model: entity diagramController: diagramController.
	boundsCommand := OPChangeBoundsCommand new.
	compositeWithVisibility := OPCompositeCommand withAll: {
			                           boundsCommand.
			                           showCommand }.
	compositeWithoutVisibility := OPCompositeCommand withAll: { boundsCommand }.

	self deny: (boundsCommand affectsDiagramVisibilityFor: diagram) description: 'Bounds command must not affect diagram visibility'.
	self
		assert: (showCommand affectsDiagramVisibilityFor: diagram)
		description: 'Show command must affect its target diagram visibility'.
	self
		deny: (showCommand affectsDiagramVisibilityFor: otherDiagram)
		description: 'Show command must not affect an unrelated diagram'.
	self
		assert: (hideCommand affectsDiagramVisibilityFor: diagram)
		description: 'Hide command must affect its target diagram visibility'.
	self
		deny: (hideCommand affectsDiagramVisibilityFor: otherDiagram)
		description: 'Hide command must not affect an unrelated diagram'.
	self
		assert: (compositeWithVisibility affectsDiagramVisibilityFor: diagram)
		description: 'Composite with visibility command must affect target diagram visibility'.
	self
		deny: (compositeWithVisibility affectsDiagramVisibilityFor: otherDiagram)
		description: 'Composite with visibility command must not affect unrelated diagram'.
	self
		deny: (compositeWithoutVisibility affectsDiagramVisibilityFor: diagram)
		description: 'Composite without visibility command must not affect diagram visibility'
]

{ #category : 'tests' }
OPCommandAffectsModelTest >> testBaseCommandDefaultsAndCoalescingRejection [

	| loggingCommand propertyCommand targetViewModel |
	loggingCommand := OPUndoTestLoggingCommand log: OrderedCollection new value: 1.
	self deny: loggingCommand isComposite description: 'Atomic command must report isComposite = false'.

	targetViewModel := OPUndoTestViewModel new.
	propertyCommand := OPPropertyChangeCommand
		                   viewModel: targetViewModel
		                   selector: #name
		                   oldValue: 'A'
		                   newValue: 'B'.
	self
		deny: (propertyCommand canCoalesceWith: loggingCommand)
		description: 'Non-property command must reject coalescing with property change command'.

	self should: [ loggingCommand coalesceWith: propertyCommand ] raise: ShouldNotImplement
]

{ #category : 'tests' }
OPCommandAffectsModelTest >> testCommandAffectsModelByDefault [
	self
		assert: OPUndoTestLoggingCommand new affectsModel
		description: 'Commands should report affectsModel = true by default'
]

{ #category : 'tests' }
OPCommandAffectsModelTest >> testCommandsScopeAffectsRootModelAcrossMultipleModelsInProject [

	| firstRoot secondRoot firstChild secondChild project firstDiagram projectController diagramController firstChildViewModel secondChildViewModel propertyCommand createCommand removeCommand compositeCommand fallbackPropertyCommand uninitializedCreateCommand uninitializedRemoveCommand |
	OPPluginRegistry setDefault: (OPPluginRegistry new
			 add: OPTestPlugin new;
			 yourself).
	[
		firstRoot := OPTestContainerModel new.
		firstRoot instVarNamed: #uuid put: UUID new.
		secondRoot := OPTestContainerModel new.
		secondRoot instVarNamed: #uuid put: UUID new.
		firstChild := OPTestEntityModel new.
		firstChild instVarNamed: #uuid put: UUID new.
		secondChild := OPTestEntityModel new.
		secondChild instVarNamed: #uuid put: UUID new.
		firstRoot add: firstChild.
		secondRoot add: secondChild.

		project := OPProject named: 'Multi-Model Scope Test'.
		project
			addModel: firstRoot;
			addModel: secondRoot.
		firstDiagram := OPOpenPonkDiagram forModelElement: firstRoot.
		project addDiagram: firstDiagram.
		projectController := OPProjectController forProject: project.
		diagramController := OPTestDiagramController new.
		projectController addDiagramController: diagramController.
		diagramController
			canvasPresenter: OPHeadlessCanvasPresenter new;
			diagramElement: firstDiagram;
			model: firstRoot.

		firstChildViewModel := projectController viewModelRegistry viewModelFor: firstChild.
		secondChildViewModel := projectController viewModelRegistry viewModelFor: secondChild.

		propertyCommand := OPPropertyChangeCommand
			                   viewModel: firstChildViewModel
			                   selector: #name
			                   oldValue: ''
			                   newValue: 'A'.
		self assert: (propertyCommand affectsRootModel: firstRoot) description: 'Property command must affect its owning root model'.
		self
			deny: (propertyCommand affectsRootModel: secondRoot)
			description: 'Property command must not affect an unrelated root model'.

		fallbackPropertyCommand := OPPropertyChangeCommand
			                           viewModel: OPUndoTestViewModel new
			                           selector: #name
			                           oldValue: ''
			                           newValue: 'Fallback'.
		self
			assert: (fallbackPropertyCommand affectsRootModel: firstRoot)
			description: 'Property command without registered OPViewModel must conservatively affect root models'.

		createCommand := OPCreateNodeCommand new
			                 diagramController: diagramController;
			                 yourself.
		self assert: (createCommand affectsRootModel: firstRoot) description: 'Create command must affect its diagram root model'.
		self deny: (createCommand affectsRootModel: secondRoot) description: 'Create command must not affect an unrelated root model'.

		uninitializedCreateCommand := OPCreateNodeCommand new.
		self
			assert: (uninitializedCreateCommand affectsRootModel: firstRoot)
			description: 'Uninitialized create command must fall back to affectsModel'.

		removeCommand := OPRemoveModelElementCommand model: firstChild projectController: projectController.
		projectController undoManager execute: removeCommand.
		self
			assert: (removeCommand affectsRootModel: firstRoot)
			description: 'Remove command must still identify its captured root model after execute detaches the element'.
		self deny: (removeCommand affectsRootModel: secondRoot) description: 'Remove command must not affect an unrelated root model'.

		uninitializedRemoveCommand := OPRemoveModelElementCommand new.
		self
			assert: (uninitializedRemoveCommand affectsRootModel: firstRoot)
			description: 'Uninitialized remove command must fall back to affectsModel'.

		compositeCommand := OPCompositeCommand withAll: {
				                    OPChangeBoundsCommand new.
				                    (OPPropertyChangeCommand
					                     viewModel: secondChildViewModel
					                     selector: #name
					                     oldValue: ''
					                     newValue: 'B') }.
		self
			deny: (compositeCommand affectsRootModel: firstRoot)
			description: 'Composite affecting only second root must not affect first root'.
		self
			assert: (compositeCommand affectsRootModel: secondRoot)
			description: 'Composite must affect root model of its model-affecting subcommand' ] ensure: [ OPPluginRegistry resetDefault ]
]

{ #category : 'tests' }
OPCommandAffectsModelTest >> testCompositeCommandAffectsModelOnlyIfAnySubcommandDoes [
	| compositeCommand |
	compositeCommand := OPCompositeCommand new.
	self
		deny: compositeCommand affectsModel
		description: 'Empty composite command must not affect model'.

	compositeCommand add: OPChangeBoundsCommand new.
	self
		deny: compositeCommand affectsModel
		description: 'Composite command with only diagram geometry commands must not affect model'.

	compositeCommand add: OPUndoTestLoggingCommand new.
	self
		assert: compositeCommand affectsModel
		description: 'Composite command containing a model command must report affectsModel = true'
]

{ #category : 'tests' }
OPCommandAffectsModelTest >> testDiagramCommandsDoNotAffectModel [

	self deny: OPChangeBoundsCommand new affectsModel description: 'OPChangeBoundsCommand must not affect domain model'.
	self
		deny: OPChangeAnchoredBoundsCommand new affectsModel
		description: 'OPChangeAnchoredBoundsCommand must not affect domain model'.
	self deny: OPModifyEdgeWaypointsCommand new affectsModel description: 'OPModifyEdgeWaypointsCommand must not affect domain model'.
	self deny: OPModifyEdgeAnchorCommand new affectsModel description: 'OPModifyEdgeAnchorCommand must not affect domain model'.
	self
		deny: OPChangeDiagramElementStylePropertyCommand new affectsModel
		description: 'OPChangeDiagramElementStylePropertyCommand must not affect domain model'.
	self deny: OPHideDiagramElementCommand new affectsModel description: 'OPHideDiagramElementCommand must not affect domain model'.
	self deny: OPShowDiagramElementCommand new affectsModel description: 'OPShowDiagramElementCommand must not affect domain model'.
	self deny: OPRenameDiagramCommand new affectsModel description: 'OPRenameDiagramCommand must not affect domain model'.
	self deny: OPAddDiagramCommand new affectsModel description: 'OPAddDiagramCommand must not affect domain model'.
	self deny: OPRemoveDiagramCommand new affectsModel description: 'OPRemoveDiagramCommand must not affect domain model'
]

{ #category : 'tests' }
OPCommandAffectsModelTest >> testDiagramOnlyNoteAndBoundaryCommandsDoNotAffectModel [

	| rootModel project diagram projectController diagramController undoManager createNoteCommand createBoundaryCommand note boundary noteViewModel boundaryViewModel editNoteCommand editBoundaryCommand removeNoteCommand removeBoundaryCommand |
	OPPluginRegistry setDefault: (OPPluginRegistry new
			 add: OPTestPlugin new;
			 yourself).
	[
		rootModel := OPTestContainerModel new.
		rootModel instVarNamed: #uuid put: UUID new.
		project := OPProject named: 'Diagram Only Command Scope Test'.
		project addModel: rootModel.
		diagram := OPOpenPonkDiagram forModelElement: rootModel.
		project addDiagram: diagram.
		projectController := OPProjectController forProject: project.
		diagramController := OPTestDiagramController new.
		projectController addDiagramController: diagramController.
		diagramController
			canvasPresenter: OPHeadlessCanvasPresenter new;
			diagramElement: diagram;
			model: rootModel.
		undoManager := projectController undoManager.

		createNoteCommand := OPCreateNodeCommand
			                     controllerClass: OPNoteController
			                     parentModel: rootModel
			                     diagramController: diagramController
			                     position: 20 @ 20.
		self deny: createNoteCommand affectsModel description: 'Creating an OPNote must not affect domain model before execute'.
		self
			deny: (createNoteCommand affectsRootModel: rootModel)
			description: 'Creating an OPNote must not affect root model before execute'.
		undoManager execute: createNoteCommand.
		self deny: createNoteCommand affectsModel description: 'Creating an OPNote must not affect domain model after execute'.
		self
			deny: (createNoteCommand affectsRootModel: rootModel)
			description: 'Creating an OPNote must not affect root model after execute'.

		createBoundaryCommand := OPCreateNodeCommand
			                         controllerClass: OPBoundaryController
			                         parentModel: rootModel
			                         diagramController: diagramController
			                         position: 80 @ 80.
		self deny: createBoundaryCommand affectsModel description: 'Creating an OPBoundary must not affect domain model before execute'.
		undoManager execute: createBoundaryCommand.
		self
			deny: (createBoundaryCommand affectsRootModel: rootModel)
			description: 'Creating an OPBoundary must not affect root model after execute'.

		note := createNoteCommand model.
		boundary := createBoundaryCommand model.
		noteViewModel := projectController viewModelRegistry viewModelFor: note.
		boundaryViewModel := projectController viewModelRegistry viewModelFor: boundary.

		editNoteCommand := OPPropertyChangeCommand
			                   viewModel: noteViewModel
			                   selector: #text
			                   oldValue: ''
			                   newValue: 'Annotation'.
		self deny: editNoteCommand affectsModel description: 'Editing OPNote text must not affect domain model'.
		self deny: (editNoteCommand affectsRootModel: rootModel) description: 'Editing OPNote text must not affect root model'.

		editBoundaryCommand := OPPropertyChangeCommand
			                       viewModel: boundaryViewModel
			                       selector: #name
			                       oldValue: ''
			                       newValue: 'Region'.
		self deny: editBoundaryCommand affectsModel description: 'Editing OPBoundary name must not affect domain model'.
		self deny: (editBoundaryCommand affectsRootModel: rootModel) description: 'Editing OPBoundary name must not affect root model'.

		removeNoteCommand := OPRemoveModelElementCommand model: note projectController: projectController.
		self deny: removeNoteCommand affectsModel description: 'Removing an OPNote must not affect domain model before execute'.
		undoManager execute: removeNoteCommand.
		self
			deny: (removeNoteCommand affectsRootModel: rootModel)
			description: 'Removing an OPNote must not affect root model after execute'.

		removeBoundaryCommand := OPRemoveModelElementCommand model: boundary projectController: projectController.
		self deny: removeBoundaryCommand affectsModel description: 'Removing an OPBoundary must not affect domain model before execute'.
		undoManager execute: removeBoundaryCommand.
		self
			deny: (removeBoundaryCommand affectsRootModel: rootModel)
			description: 'Removing an OPBoundary must not affect root model after execute' ] ensure: [ OPPluginRegistry resetDefault ]
]

{ #category : 'tests' }
OPCommandAffectsModelTest >> testRenameProjectCommandDoesNotAffectModel [

	| project command |
	project := OPProject named: 'Original'.
	command := OPRenameProjectCommand project: project newName: 'Renamed'.
	self deny: command affectsModel description: 'Renaming a project must not count as modifying a domain model'.
	self deny: (command affectsRootModel: Object new) description: 'Non-model commands must not affect any root model'
]

{ #category : 'tests' }
OPCommandAffectsModelTest >> testUndoManagerNotifiesCommandOnRecordAndUndo [
	| undoManager capturedCommands loggingCommand |
	undoManager := OPUndoManager new.
	capturedCommands := OrderedCollection new.
	undoManager announcer
		when: OPUndoRedoChanged
		do: [ :anAnnouncement | capturedCommands add: anAnnouncement command ]
		for: self.

	loggingCommand := OPUndoTestLoggingCommand new
		log: OrderedCollection new;
		value: 'test';
		yourself.
	undoManager execute: loggingCommand.
	self assert: capturedCommands last identicalTo: loggingCommand.

	undoManager undo.
	self assert: capturedCommands last identicalTo: loggingCommand.

	undoManager redo.
	self assert: capturedCommands last identicalTo: loggingCommand
]

{ #category : 'tests' }
OPCommandAffectsModelTest >> testUndoRedoChangedCarriesCommand [
	| command announcement |
	command := OPUndoTestLoggingCommand new.
	announcement := OPUndoRedoChanged command: command.
	self assert: announcement command identicalTo: command
]
