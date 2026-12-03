"
Logging test command that records model-phase and diagram-phase undo invocations separately to verify composite two-phase undo ordering.
"
Class {
	#name : 'OPUndoTestTwoPhaseLoggingCommand',
	#superclass : 'OPUndoTestLoggingCommand',
	#category : 'OpenPonk-Core-Tests-UndoRedo',
	#package : 'OpenPonk-Core-Tests',
	#tag : 'UndoRedo'
}

{ #category : 'undo/redo' }
OPUndoTestTwoPhaseLoggingCommand >> undoDiagram [

	log add: 'undoDiagram:' , value asString
]

{ #category : 'undo/redo' }
OPUndoTestTwoPhaseLoggingCommand >> undoModel [

	log add: 'undoModel:' , value asString
]
