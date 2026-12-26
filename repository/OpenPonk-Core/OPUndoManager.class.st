"
Manages undo and redo histories for an OPProjectController. Coordinates command recording, history limits, isolated nested transactions, exception rollbacks, and reentrancy protection.
"
Class {
	#name : 'OPUndoManager',
	#superclass : 'Object',
	#instVars : [
		'undoStack',
		'redoStack',
		'maxUndoSteps',
		'isExecutingUndoRedo',
		'transactionStack',
		'announcer',
		'busyDepth',
		'busyProcess',
		'recordingSuppressionDepth'
	],
	#category : 'OpenPonk-Core-UndoRedo',
	#package : 'OpenPonk-Core',
	#tag : 'UndoRedo'
}

{ #category : 'constants' }
OPUndoManager class >> defaultMaxUndoSteps [
	"Answer the default limit for undo steps in history."
	^ 100
]

{ #category : 'announcing' }
OPUndoManager >> announceChanged [
	"Announce history change without a specific triggering command."
	self announceChangedFor: nil
]

{ #category : 'announcing' }
OPUndoManager >> announceChangedFor: aCommand [
	"Announce history change carrying the specific triggering command."
	self announcer announce: (OPUndoRedoChanged command: aCommand)
]

{ #category : 'accessing' }
OPUndoManager >> announcer [

	^ announcer
]

{ #category : 'testing' }
OPUndoManager >> canRedo [
	"Answer whether redo can currently be initiated."
	^ redoStack isNotEmpty and: [ self isInTransaction not and: [ self isExecutingUndoRedo not ] ]
]

{ #category : 'testing' }
OPUndoManager >> canUndo [
	"Answer whether undo can currently be initiated."
	^ undoStack isNotEmpty and: [ self isInTransaction not and: [ self isExecutingUndoRedo not ] ]
]

{ #category : 'accessing' }
OPUndoManager >> clear [
	"Purge all history stacks and transactions."
	undoStack removeAll.
	redoStack removeAll.
	transactionStack removeAll.
	isExecutingUndoRedo := false.
	self announceChanged
]

{ #category : 'private' }
OPUndoManager >> enforceMaxUndoSteps [
	"Discard the oldest steps exceeding maxUndoSteps."
	[ undoStack size > maxUndoSteps ] whileTrue: [
		undoStack removeFirst ]
]

{ #category : 'public' }
OPUndoManager >> execute: aCommand [
	"Execute aCommand and record it into history in a single atomic step."

	self whileBusyDo: [ aCommand execute ].
	self record: aCommand
]

{ #category : 'undo/redo' }
OPUndoManager >> inTransaction: aBlockClosure [
	"Group all recorded actions within aBlockClosure into a single composite command."
	^ self inTransactionLabeled: nil do: aBlockClosure
]

{ #category : 'undo/redo' }
OPUndoManager >> inTransactionLabeled: aString do: aBlockClosure [
	"Group all recorded actions within aBlockClosure into a single composite command with an optional explicit label."

	| transaction isSuccess |
	transaction := OPCompositeCommand new.
	aString ifNotNil: [ transaction description: aString ].
	transactionStack addLast: transaction.
	isSuccess := false.
	^ [
		  | result |
		  result := self whileBusyDo: [ aBlockClosure cull: transaction ].
		  isSuccess := true.
		  result ] ensure: [
			  | current |
			  current := transactionStack removeLast.
			  isSuccess
				  ifTrue: [
						  current isNotEmpty ifTrue: [
								  transactionStack isNotEmpty
									  ifTrue: [ transactionStack last add: current ]
									  ifFalse: [ self pushToUndo: current ] ] ]
				  ifFalse: [
						  isExecutingUndoRedo := true.
						  self whileBusyDo: [ [ current undo ] ensure: [ isExecutingUndoRedo := false ] ] ] ]
]

{ #category : 'initialization' }
OPUndoManager >> initialize [

	super initialize.
	undoStack := OrderedCollection new.
	redoStack := OrderedCollection new.
	transactionStack := OrderedCollection new.
	maxUndoSteps := self class defaultMaxUndoSteps.
	isExecutingUndoRedo := false.
	busyDepth := 0.
	recordingSuppressionDepth := 0.
	announcer := Announcer new
]

{ #category : 'testing' }
OPUndoManager >> isBusy [
	"Answer whether a command, transaction, undo, or redo is currently in progress on the active process."

	^ busyDepth > 0 and: [ busyProcess == Processor activeProcess ]
]

{ #category : 'accessing' }
OPUndoManager >> isExecutingUndoRedo [
	^ isExecutingUndoRedo
]

{ #category : 'testing' }
OPUndoManager >> isInTransaction [
	^ transactionStack isNotEmpty
]

{ #category : 'testing' }
OPUndoManager >> isRecordingSuppressed [

	^ recordingSuppressionDepth > 0
]

{ #category : 'accessing' }
OPUndoManager >> maxUndoSteps [
	^ maxUndoSteps
]

{ #category : 'accessing' }
OPUndoManager >> maxUndoSteps: anInteger [
	"Set the maximum number of undo steps and trim existing history if needed."
	maxUndoSteps := anInteger.
	self enforceMaxUndoSteps.
	self announceChanged
]

{ #category : 'private' }
OPUndoManager >> pushToUndo: aCommand [
	undoStack addLast: aCommand.
	redoStack removeAll.
	self enforceMaxUndoSteps.
	self announceChangedFor: aCommand
]

{ #category : 'actions api' }
OPUndoManager >> record: aCommand [
	"Record an executed command into the active transaction or directly into undo history."

	(self isExecutingUndoRedo or: [ self isRecordingSuppressed ]) ifTrue: [ ^ self ].
	self isInTransaction
		ifTrue: [ self recordInTransaction: aCommand ]
		ifFalse: [ self recordDirectly: aCommand ]
]

{ #category : 'private' }
OPUndoManager >> recordDirectly: aCommand [
	redoStack removeAll.
	(undoStack isNotEmpty and: [ undoStack last canCoalesceWith: aCommand ])
		ifTrue: [
			undoStack last coalesceWith: aCommand.
			self announceChangedFor: undoStack last ]
		ifFalse: [
			self pushToUndo: aCommand ]
]

{ #category : 'private' }
OPUndoManager >> recordInTransaction: aCommand [
	| currentTransaction |
	currentTransaction := transactionStack last.
	(currentTransaction isNotEmpty and: [
		currentTransaction commands last canCoalesceWith: aCommand ])
			ifTrue: [ currentTransaction commands last coalesceWith: aCommand ]
			ifFalse: [ currentTransaction add: aCommand ]
]

{ #category : 'executing' }
OPUndoManager >> redo [
	"Execute redo of the last undone command with exception isolation."

	| command |
	self canRedo ifFalse: [ ^ self ].
	command := redoStack removeLast.
	isExecutingUndoRedo := true.
	[
		self whileBusyDo: [
				[
					command redo.
					undoStack addLast: command.
					self enforceMaxUndoSteps ] ifCurtailed: [ undoStack removeAll ] ] ] ensure: [
			isExecutingUndoRedo := false.
			self announceChangedFor: command ]
]

{ #category : 'accessing' }
OPUndoManager >> redoStack [
	^ redoStack
]

{ #category : 'accessing' }
OPUndoManager >> transactionStack [
	^ transactionStack
]

{ #category : 'executing' }
OPUndoManager >> undo [
	"Execute undo of the last recorded command with exception isolation."

	| command |
	self canUndo ifFalse: [ ^ self ].
	command := undoStack removeLast.
	isExecutingUndoRedo := true.
	[
		self whileBusyDo: [
				[
					command undo.
					redoStack addLast: command ] ifCurtailed: [ redoStack removeAll ] ] ] ensure: [
			isExecutingUndoRedo := false.
			self announceChangedFor: command ]
]

{ #category : 'accessing' }
OPUndoManager >> undoStack [
	^ undoStack
]

{ #category : 'private' }
OPUndoManager >> whileBusyDo: aBlock [

	| previousProcess |
	previousProcess := busyProcess.
	busyProcess := Processor activeProcess.
	busyDepth := busyDepth + 1.
	^ aBlock ensure: [
			  busyDepth := busyDepth - 1.
			  busyDepth = 0 ifTrue: [ busyProcess := previousProcess ] ]
]

{ #category : 'undo/redo' }
OPUndoManager >> withoutRecordingDo: aBlock [
	"Execute aBlock while suppressing undo/redo recording without altering existing history."

	recordingSuppressionDepth := recordingSuppressionDepth + 1.
	^ aBlock ensure: [ recordingSuppressionDepth := recordingSuppressionDepth - 1 ]
]
