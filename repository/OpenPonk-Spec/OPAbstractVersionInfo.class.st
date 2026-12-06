"
Abstract Spec presenter managing cancellable background version-info loading with generation-based stale-response guards. Subclasses define the concrete UI presenters and implement background fetching via #loadAndDeferInfoForGeneration:.
"
Class {
	#name : 'OPAbstractVersionInfo',
	#superclass : 'SpPresenter',
	#instVars : [
		'version',
		'loadingProcess',
		'loadingGeneration',
		'isClosed'
	],
	#category : 'OpenPonk-Spec-Dialogs',
	#package : 'OpenPonk-Spec',
	#tag : 'Dialogs'
}

{ #category : 'updating' }
OPAbstractVersionInfo >> applyFailedDownloadInfoForGeneration: aGeneration [

	self subclassResponsibility
]

{ #category : 'private' }
OPAbstractVersionInfo >> cancelActiveLoadingProcess [

	loadingProcess ifNotNil: [ :activeProcess |
			loadingProcess := nil.
			(activeProcess ~~ Processor activeProcess and: [ activeProcess isTerminated not ]) ifTrue: [ activeProcess terminate ] ]
]

{ #category : 'private' }
OPAbstractVersionInfo >> cancelLoading [

	isClosed := true.
	loadingGeneration := loadingGeneration + 1.
	self cancelActiveLoadingProcess
]

{ #category : 'initialization' }
OPAbstractVersionInfo >> initializePresenters [

	isClosed := false.
	loadingGeneration := 0
]

{ #category : 'private' }
OPAbstractVersionInfo >> loadAndDeferInfoForGeneration: aGeneration [

	self subclassResponsibility
]

{ #category : 'private' }
OPAbstractVersionInfo >> newLoadingProcessForGeneration: aGeneration [

	^ [
		  [ self loadAndDeferInfoForGeneration: aGeneration ] ensure: [
				  loadingProcess == Processor activeProcess ifTrue: [ loadingProcess := nil ] ] ] newProcess
		  priority: Processor userBackgroundPriority;
		  name: 'Loading OpenPonk version info from GitHub';
		  yourself
]

{ #category : 'private' }
OPAbstractVersionInfo >> shouldAbortLoadingForGeneration: aGeneration [

	^ isClosed or: [ aGeneration ~= loadingGeneration ]
]

{ #category : 'private' }
OPAbstractVersionInfo >> startLoadingInfo [

	| currentGeneration process |
	isClosed ifTrue: [ ^ self ].
	self cancelActiveLoadingProcess.
	loadingGeneration := loadingGeneration + 1.
	currentGeneration := loadingGeneration.
	process := self newLoadingProcessForGeneration: currentGeneration.
	loadingProcess := process.
	process resume
]
