"
Unit tests for OPUndoManager covering recording, undo, redo, capacity limits, reentrancy guards, isolated transactions, and announcements.
"
Class {
	#name : 'OPUndoManagerTest',
	#superclass : 'TestCase',
	#instVars : [
		'undoManager'
	],
	#category : 'OpenPonk-Core-Tests-UndoRedo',
	#package : 'OpenPonk-Core-Tests',
	#tag : 'UndoRedo'
}

{ #category : 'running' }
OPUndoManagerTest >> setUp [

	super setUp.
	undoManager := OPUndoManager new
]

{ #category : 'tests' }
OPUndoManagerTest >> testAnnouncementOnRecordUndoRedoClear [

	| count |
	count := 0.
	undoManager announcer when: OPUndoRedoChanged do: [ count := count + 1 ] for: self.
	undoManager record: (OPUndoTestLoggingCommand log: OrderedCollection new value: 1).
	self assert: count equals: 1.
	undoManager undo.
	self assert: count equals: 2.
	undoManager redo.
	self assert: count equals: 3.
	undoManager clear.
	self assert: count equals: 4
]

{ #category : 'tests' }
OPUndoManagerTest >> testEmptyTransactionNotRecorded [
	undoManager inTransaction: [ "no-op" ].
	self assertEmpty: undoManager undoStack.
	self
		deny: undoManager canUndo
		description: 'Empty transaction must not leave an undoable command on stack'
]

{ #category : 'tests' }
OPUndoManagerTest >> testInTransactionLabeledSetsDescriptionOnCompositeCommand [
	| recordedCommand loggingCommand |
	loggingCommand := OPUndoTestLoggingCommand log: OrderedCollection new value: 1.
	undoManager inTransactionLabeled: 'Layout Diagram' do: [
		undoManager execute: loggingCommand ].
	self assert: undoManager undoStack size equals: 1.
	recordedCommand := undoManager undoStack last.
	self assert: recordedCommand description equals: 'Layout Diagram'
]

{ #category : 'tests' }
OPUndoManagerTest >> testIsBusyTracksExecutionTransactionUndoRedoRollbackAndProcessAffinity [

	| busyDuringExecute busyDuringTransaction busyDuringUndo busyDuringRedo busyDuringRollback rollbackErrorCaught busyOnOtherProcess otherProcessDone targetCommand |
	self deny: undoManager isBusy description: 'Idle undo manager must not report busy'.

	busyDuringExecute := false.
	busyDuringUndo := false.
	busyDuringRedo := false.
	targetCommand := Mock new.
	targetCommand stub execute will: [ busyDuringExecute := undoManager isBusy ].
	targetCommand stub undo will: [ busyDuringUndo := undoManager isBusy ].
	targetCommand stub redo will: [ busyDuringRedo := undoManager isBusy ].
	(targetCommand stub canCoalesceWith: Any) willReturn: false.

	undoManager execute: targetCommand.
	self assert: busyDuringExecute description: 'Undo manager must report busy during command execute'.
	self deny: undoManager isBusy description: 'Undo manager must clear busy after execute completes'.

	undoManager undo.
	self assert: busyDuringUndo description: 'Undo manager must report busy during undo'.
	self deny: undoManager isBusy description: 'Undo manager must clear busy after undo completes'.

	undoManager redo.
	self assert: busyDuringRedo description: 'Undo manager must report busy during redo'.
	self deny: undoManager isBusy description: 'Undo manager must clear busy after redo completes'.

	busyDuringTransaction := false.
	busyOnOtherProcess := true.
	otherProcessDone := Semaphore new.
	undoManager inTransaction: [
			busyDuringTransaction := undoManager isBusy.
			[
				busyOnOtherProcess := undoManager isBusy.
				otherProcessDone signal ] fork.
			otherProcessDone waitTimeoutSeconds: 2 ].
	self assert: busyDuringTransaction description: 'Undo manager must report busy inside transaction on active process'.
	self deny: busyOnOtherProcess description: 'Undo manager must not report busy for a different Pharo process'.
	self deny: undoManager isBusy description: 'Undo manager must clear busy after transaction completes'.

	busyDuringRollback := false.
	rollbackErrorCaught := false.
	[
		undoManager inTransaction: [
				| rollbackCommand |
				rollbackCommand := Mock new.
				rollbackCommand stub undoModel will: [ busyDuringRollback := undoManager isBusy ].
				rollbackCommand stub undoDiagram willReturn: nil.
				(rollbackCommand stub canCoalesceWith: Any) willReturn: false.
				undoManager record: rollbackCommand.
				self error: 'Rollback trigger' ] ]
		on: Error
		do: [ :error | rollbackErrorCaught := true ].
	self assert: rollbackErrorCaught description: 'Rollback test error must be signaled and caught'.
	self assert: busyDuringRollback description: 'Undo manager must report busy during transaction rollback'.
	self deny: undoManager isBusy description: 'Undo manager must clear busy after transaction rollback'
]

{ #category : 'tests' }
OPUndoManagerTest >> testMaxUndoSteps [
	undoManager maxUndoSteps: 3.
	1 to: 5 do: [ :i | undoManager record: (OPUndoTestLoggingCommand log: OrderedCollection new value: i) ].
	self assert: undoManager undoStack size equals: 3.
	undoManager undo.
	undoManager undo.
	undoManager undo.
	self
		deny: undoManager canUndo
		description: 'Undo stack should be exhausted after undoing maxUndoSteps commands'
]

{ #category : 'tests' }
OPUndoManagerTest >> testNestedTransactionRollbackIsolation [

	| target |
	target := OPUndoTestViewModel new.
	target name: 'Initial'.
	target value: 10.
	undoManager inTransaction: [
			target value: 20.
			undoManager record: (OPPropertyChangeCommand
					 viewModel: target
					 selector: #value
					 oldValue: 10
					 newValue: 20).
			[
				undoManager inTransaction: [
						target name: 'Changed'.
						undoManager record: (OPPropertyChangeCommand
								 viewModel: target
								 selector: #name
								 oldValue: 'Initial'
								 newValue: 'Changed').
						self error: 'Inner error' ] ]
				on: Error
				do: [ :ex | "inner error handled" ].
			target value: 30.
			undoManager record: (OPPropertyChangeCommand
					 viewModel: target
					 selector: #value
					 oldValue: 20
					 newValue: 30) ].
	self assert: target name equals: 'Initial'.
	self assert: target value equals: 30.
	self assert: undoManager undoStack size equals: 1.
	undoManager undo.
	self assert: target value equals: 10
]

{ #category : 'tests' }
OPUndoManagerTest >> testNestedTransactions [

	| log cmd1 cmd2 cmd3 cmd4 |
	log := OrderedCollection new.
	cmd1 := OPUndoTestLoggingCommand log: log value: 1.
	cmd2 := OPUndoTestLoggingCommand log: log value: 2.
	cmd3 := OPUndoTestLoggingCommand log: log value: 3.
	cmd4 := OPUndoTestLoggingCommand log: log value: 4.
	undoManager inTransaction: [
			undoManager record: cmd1.
			undoManager inTransaction: [
					undoManager record: cmd2.
					undoManager record: cmd3 ].
			undoManager record: cmd4 ].
	self assert: undoManager undoStack size equals: 1.
	undoManager undo.
	self assert: log asArray equals: #( 'undo:4' 'undo:3' 'undo:2' 'undo:1' )
]

{ #category : 'tests' }
OPUndoManagerTest >> testRecordSimpleCommand [
	| log cmd |
	log := OrderedCollection new.
	cmd := OPUndoTestLoggingCommand log: log value: 1.
	undoManager record: cmd.
	self assert: undoManager undoStack size equals: 1.
	self assertEmpty: undoManager redoStack.
	self
		assert: undoManager canUndo
		description: 'Undo manager should allow undo after recording a command'.
	self
		deny: undoManager canRedo
		description: 'Undo manager must not allow redo right after recording a new command'
]

{ #category : 'tests' }
OPUndoManagerTest >> testRedo [
	| log cmd |
	log := OrderedCollection new.
	cmd := OPUndoTestLoggingCommand log: log value: 1.
	undoManager record: cmd.
	undoManager undo.
	undoManager redo.
	self assert: log asArray equals: #( 'undo:1' 'redo:1' ).
	self assert: undoManager undoStack size equals: 1.
	self assertEmpty: undoManager redoStack.
	self
		assert: undoManager canUndo
		description: 'Undo manager should allow undo after redoing a command'.
	self
		deny: undoManager canRedo
		description: 'Redo stack should be empty after redoing the only command'
]

{ #category : 'tests' }
OPUndoManagerTest >> testRedoFailureClearsUndoStackAndPropagatesException [

	| survivingCommand failingRedoCommand |
	survivingCommand := OPUndoTestLoggingCommand log: OrderedCollection new value: 1.
	failingRedoCommand := Mock new.
	failingRedoCommand stub undo willReturn: nil.
	failingRedoCommand stub redo willRaise: (Error new messageText: 'Intended redo crash').

	undoManager record: survivingCommand.
	undoManager record: failingRedoCommand.
	undoManager undo.
	self assert: undoManager undoStack size equals: 1.
	self assert: undoManager redoStack size equals: 1.

	self should: [ undoManager redo ] raise: Error.
	self assertEmpty: undoManager undoStack.
	self assertEmpty: undoManager redoStack.
	self deny: undoManager isExecutingUndoRedo description: 'isExecutingUndoRedo must be reset even when redo fails'
]

{ #category : 'tests' }
OPUndoManagerTest >> testRedoStackClearedOnNewRecord [

	| log cmd1 cmd2 cmd3 |
	log := OrderedCollection new.
	cmd1 := OPUndoTestLoggingCommand log: log value: 1.
	cmd2 := OPUndoTestLoggingCommand log: log value: 2.
	cmd3 := OPUndoTestLoggingCommand log: log value: 3.
	undoManager record: cmd1.
	undoManager record: cmd2.
	undoManager undo.
	self assert: undoManager redoStack size equals: 1.
	undoManager record: cmd3.
	self assertEmpty: undoManager redoStack.
	self assert: undoManager undoStack size equals: 2
]

{ #category : 'tests' }
OPUndoManagerTest >> testReentrancyGuard [
	| log nestedCmd reentrantCmd |
	log := OrderedCollection new.
	nestedCmd := OPUndoTestLoggingCommand log: log value: #nested.
	reentrantCmd := OPUndoTestReentrantCommand undoManager: undoManager nestedCommand: nestedCmd.
	undoManager record: reentrantCmd.
	self assert: undoManager undoStack size equals: 1.
	undoManager undo.
	self assertEmpty: undoManager undoStack.
	self assert: undoManager redoStack size equals: 1.
	self assertEmpty: log.
	self
		deny: undoManager isExecutingUndoRedo
		description: 'isExecutingUndoRedo flag must be reset after undo completes'
]

{ #category : 'tests' }
OPUndoManagerTest >> testResumableNotificationDuringUndoAndRedoPreservesStacks [

	| firstCommand notifyingCommand thirdCommand |
	firstCommand := OPUndoTestLoggingCommand log: OrderedCollection new value: 1.
	notifyingCommand := Mock new.
	notifyingCommand stub undo will: [ Notification signal: 'Benign rebuild notification' ].
	notifyingCommand stub redo will: [ Notification signal: 'Benign rebuild notification' ].
	thirdCommand := OPUndoTestLoggingCommand log: OrderedCollection new value: 3.

	undoManager record: firstCommand.
	undoManager record: notifyingCommand.
	undoManager record: thirdCommand.

	undoManager undo.
	undoManager undo.
	self assert: undoManager undoStack size equals: 1.
	self assert: undoManager undoStack first identicalTo: firstCommand.
	self assertCollection: undoManager redoStack asArray equals: {
			thirdCommand.
			notifyingCommand }.

	undoManager redo.
	self assertCollection: undoManager undoStack asArray equals: {
			firstCommand.
			notifyingCommand }.
	self assertCollection: undoManager redoStack asArray equals: { thirdCommand }
]

{ #category : 'tests' }
OPUndoManagerTest >> testTransaction [
	| log cmd1 cmd2 |
	log := OrderedCollection new.
	cmd1 := OPUndoTestLoggingCommand log: log value: 1.
	cmd2 := OPUndoTestLoggingCommand log: log value: 2.
	undoManager inTransaction: [
		undoManager record: cmd1.
		undoManager record: cmd2 ].
	self assert: undoManager undoStack size equals: 1.
	self
		assert: undoManager undoStack first isComposite
		description: 'Commands recorded inside a transaction should be grouped into a composite command'.
	self assert: undoManager undoStack first commands size equals: 2.
	undoManager undo.
	self assert: log asArray equals: #( 'undo:2' 'undo:1' )
]

{ #category : 'tests' }
OPUndoManagerTest >> testTransactionRollbackOnException [
	| target caught |
	target := OPUndoTestViewModel new.
	target name: 'Initial'.
	caught := false.
	[
		undoManager inTransaction: [
			target name: 'Step1'.
			undoManager record: (OPPropertyChangeCommand
				viewModel: target
				selector: #name
				oldValue: 'Initial'
				newValue: 'Step1').
			target name: 'Step2'.
			undoManager record: (OPPropertyChangeCommand
				viewModel: target
				selector: #name
				oldValue: 'Step1'
				newValue: 'Step2').
			self error: 'Simulation failure' ] ]
		on: Error
		do: [ :ex | caught := true ].
	self
		assert: caught
		description: 'Exception signaled inside transaction should be re-signaled after rollback'.
	self assert: target name equals: 'Initial'.
	self assertEmpty: undoManager undoStack.
	self assertEmpty: undoManager transactionStack.
	self
		deny: undoManager isExecutingUndoRedo
		description: 'isExecutingUndoRedo flag must be false after transaction rollback'.
	self
		deny: undoManager canUndo
		description: 'Rolled back transaction must not leave commands on undoStack'
]

{ #category : 'tests' }
OPUndoManagerTest >> testUndo [
	| log cmd |
	log := OrderedCollection new.
	cmd := OPUndoTestLoggingCommand log: log value: 1.
	undoManager record: cmd.
	undoManager undo.
	self assert: log asArray equals: #( 'undo:1' ).
	self assertEmpty: undoManager undoStack.
	self assert: undoManager redoStack size equals: 1.
	self
		deny: undoManager canUndo
		description: 'Undo stack should be empty after undoing the only command'.
	self
		assert: undoManager canRedo
		description: 'Redo should be available after undoing a command'
]

{ #category : 'tests' }
OPUndoManagerTest >> testUndoAndRedoOnEmptyStacksAreNoOpsAndMaxUndoStepsAccessor [

	self assert: undoManager maxUndoSteps equals: OPUndoManager defaultMaxUndoSteps.
	undoManager maxUndoSteps: 12.
	self assert: undoManager maxUndoSteps equals: 12.

	undoManager undo.
	undoManager redo.
	self assertEmpty: undoManager undoStack.
	self assertEmpty: undoManager redoStack
]

{ #category : 'tests' }
OPUndoManagerTest >> testUndoFailureDiscardsCommandAndClearsRedo [
	| failingCommand caughtException |
	failingCommand := OPUndoTestFailingCommand new.
	undoManager record: failingCommand.
	self assert: undoManager undoStack size equals: 1.
	caughtException := false.
	[ undoManager undo ]
		on: Error
		do: [ :anException | caughtException := true ].
	self
		assert: caughtException
		description: 'Failing undo command should propagate the error'.
	self assertEmpty: undoManager undoStack.
	self assertEmpty: undoManager redoStack.
	self
		deny: undoManager isExecutingUndoRedo
		description: 'isExecutingUndoRedo must be reset even when undo fails'.
	self
		deny: undoManager canUndo
		description: 'Failed undo command must be discarded from undoStack'
]

{ #category : 'tests' }
OPUndoManagerTest >> testWithoutRecordingDoExecutesWithoutMutatingUndoOrRedoStacks [

	| log firstCommand secondCommand suppressedCommand nestedCommand resumedCommand |
	log := OrderedCollection new.
	firstCommand := OPUndoTestLoggingCommand log: log value: 1.
	secondCommand := OPUndoTestLoggingCommand log: log value: 2.
	suppressedCommand := OPUndoTestLoggingCommand log: log value: 3.
	nestedCommand := OPUndoTestLoggingCommand log: log value: 4.
	resumedCommand := OPUndoTestLoggingCommand log: log value: 5.

	undoManager execute: firstCommand.
	undoManager execute: secondCommand.
	undoManager undo.
	self assert: undoManager undoStack size equals: 1.
	self assert: undoManager redoStack size equals: 1.

	undoManager withoutRecordingDo: [
			undoManager inTransactionLabeled: 'Initial Layout' do: [
					undoManager execute: suppressedCommand.
					undoManager withoutRecordingDo: [ undoManager execute: nestedCommand ] ] ].

	self assertCollection: log includesAll: #( 'execute:3' 'execute:4' ).
	self assert: undoManager undoStack size equals: 1.
	self assert: undoManager undoStack first identicalTo: firstCommand.
	self assert: undoManager redoStack size equals: 1.
	self assert: undoManager redoStack first identicalTo: secondCommand.

	self
		should: [ undoManager withoutRecordingDo: [ self error: 'boom' ] ]
		raise: Error
		withExceptionDo: [ :exception | self assert: exception messageText equals: 'boom' ].

	undoManager execute: resumedCommand.
	self assert: undoManager undoStack size equals: 2.
	self assert: undoManager undoStack last identicalTo: resumedCommand.
	self assertEmpty: undoManager redoStack
]
