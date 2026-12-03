"
Orders collections of elements deterministically so dependencies precede dependents using Kahn's topological sort with priority and input-order tie-breaking and a deterministic cycle guard.
"
Class {
	#name : 'OPDependencyTopologicalSorter',
	#superclass : 'Object',
	#instVars : [
		'items',
		'indexByItem',
		'priorities',
		'inDegrees',
		'dependents',
		'emitted',
		'ready'
	],
	#category : 'OpenPonk-Core-Controllers',
	#package : 'OpenPonk-Core',
	#tag : 'Controllers'
}

{ #category : 'sorting' }
OPDependencyTopologicalSorter class >> sort: aCollection byDependencies: aDependenciesBlock tieBreaker: aPriorityBlock [

	^ self new sort: aCollection byDependencies: aDependenciesBlock tieBreaker: aPriorityBlock
]

{ #category : 'sorting' }
OPDependencyTopologicalSorter >> bestReadyIndex [

	| bestIndex bestPriority |
	bestIndex := ready first.
	bestPriority := priorities at: bestIndex.
	ready do: [ :candidateIndex |
			| candidatePriority |
			candidatePriority := priorities at: candidateIndex.
			(candidatePriority < bestPriority or: [ candidatePriority = bestPriority and: [ candidateIndex < bestIndex ] ]) ifTrue: [
					bestIndex := candidateIndex.
					bestPriority := candidatePriority ] ].
	^ bestIndex
]

{ #category : 'sorting' }
OPDependencyTopologicalSorter >> bestRemainingCyclicIndex [

	| bestIndex bestDegree bestPriority |
	bestIndex := nil.
	bestDegree := nil.
	bestPriority := nil.
	1 to: items size do: [ :candidateIndex |
			(emitted at: candidateIndex) ifFalse: [
					| candidateDegree candidatePriority isBetter |
					candidateDegree := inDegrees at: candidateIndex.
					candidatePriority := priorities at: candidateIndex.
					isBetter := bestIndex isNil or: [
						            candidateDegree < bestDegree or: [ candidateDegree = bestDegree and: [ candidatePriority < bestPriority ] ] ].
					isBetter ifTrue: [
							bestIndex := candidateIndex.
							bestDegree := candidateDegree.
							bestPriority := candidatePriority ] ] ].
	^ bestIndex
]

{ #category : 'sorting' }
OPDependencyTopologicalSorter >> indexUniqueItemsFrom: aCollection [

	items := OrderedCollection new.
	indexByItem := Dictionary new.
	aCollection do: [ :eachItem |
			indexByItem at: eachItem ifAbsentPut: [
					items add: eachItem.
					items size ] ]
]

{ #category : 'sorting' }
OPDependencyTopologicalSorter >> initializeGraphWithDependencies: aDependenciesBlock tieBreaker: aPriorityBlock [

	| itemCount |
	itemCount := items size.
	priorities := items collect: aPriorityBlock as: Array.
	inDegrees := Array new: itemCount withAll: 0.
	dependents := (1 to: itemCount) collect: [ :ignored | OrderedCollection new ].
	emitted := Array new: itemCount withAll: false.
	ready := OrderedCollection new.
	1 to: itemCount do: [ :eachIndex |
			self recordDependencies: (aDependenciesBlock value: (items at: eachIndex)) forIndex: eachIndex.
			(inDegrees at: eachIndex) = 0 ifTrue: [ ready add: eachIndex ] ]
]

{ #category : 'sorting' }
OPDependencyTopologicalSorter >> recordDependencies: aDependencyCollection forIndex: anIndex [

	| seenDependencyIndices |
	seenDependencyIndices := Set new.
	aDependencyCollection do: [ :eachDependency |
			indexByItem at: eachDependency ifPresent: [ :dependencyIndex |
					(dependencyIndex ~= anIndex and: [ (seenDependencyIndices includes: dependencyIndex) not ]) ifTrue: [
							seenDependencyIndices add: dependencyIndex.
							inDegrees at: anIndex put: (inDegrees at: anIndex) + 1.
							(dependents at: dependencyIndex) add: anIndex ] ] ]
]

{ #category : 'sorting' }
OPDependencyTopologicalSorter >> releaseDependentsOf: anIndex [

	(dependents at: anIndex) do: [ :dependentIndex |
			(emitted at: dependentIndex) ifFalse: [
					| remainingDegree |
					remainingDegree := (inDegrees at: dependentIndex) - 1.
					inDegrees at: dependentIndex put: remainingDegree.
					remainingDegree = 0 ifTrue: [ ready add: dependentIndex ] ] ]
]

{ #category : 'sorting' }
OPDependencyTopologicalSorter >> selectNextIndex [

	| selectedIndex |
	ready ifNotEmpty: [
			selectedIndex := self bestReadyIndex.
			ready remove: selectedIndex.
			^ selectedIndex ].
	^ self bestRemainingCyclicIndex
]

{ #category : 'sorting' }
OPDependencyTopologicalSorter >> sort: aCollection byDependencies: aDependenciesBlock tieBreaker: aPriorityBlock [

	| result |
	self indexUniqueItemsFrom: aCollection.
	items size <= 1 ifTrue: [ ^ items asArray ].
	self initializeGraphWithDependencies: aDependenciesBlock tieBreaker: aPriorityBlock.
	result := OrderedCollection new: items size.
	[ result size < items size ] whileTrue: [
			| nextIndex |
			nextIndex := self selectNextIndex.
			emitted at: nextIndex put: true.
			result add: (items at: nextIndex).
			self releaseDependentsOf: nextIndex ].
	^ result asArray
]
