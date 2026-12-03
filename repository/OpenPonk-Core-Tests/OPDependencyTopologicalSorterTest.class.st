"
Unit tests verifying deterministic topological ordering, tie-breaking stability, duplicate-dependency handling, and cycle termination in dependency sorting.
"
Class {
	#name : 'OPDependencyTopologicalSorterTest',
	#superclass : 'TestCase',
	#category : 'OpenPonk-Core-Tests-Controllers',
	#package : 'OpenPonk-Core-Tests',
	#tag : 'Controllers'
}

{ #category : 'tests' }
OPDependencyTopologicalSorterTest >> testCycleBreaksDeterministicallyWithoutDroppingItems [

	| dependencies priorities result |
	dependencies := Dictionary newFrom: {
			                (#prereq -> #(  )).
			                (#cycleA -> #( #cycleB #prereq )).
			                (#cycleB -> #( #cycleA #prereq )).
			                (#after -> #( #cycleA #cycleB )) }.
	priorities := Dictionary newFrom: {
			              (#prereq -> 10).
			              (#cycleA -> 20).
			              (#cycleB -> 20).
			              (#after -> 15) }.

	result := OPDependencyTopologicalSorter
		          sort: #( #after #cycleB #cycleA #prereq )
		          byDependencies: [ :each | dependencies at: each ]
		          tieBreaker: [ :each | priorities at: each ].

	self assert: result first equals: #prereq.
	self assert: result last equals: #after.
	self assertCollection: result hasSameElements: #( #prereq #cycleA #cycleB #after ).
	self assert: result equals: #( #prereq #cycleB #cycleA #after )
]

{ #category : 'tests' }
OPDependencyTopologicalSorterTest >> testDiamondGraphDuplicateDependenciesAndExternalDependencies [

	| dependencies result |
	dependencies := Dictionary newFrom: {
			                (#root -> #( #external nil )).
			                (#left -> #( #root )).
			                (#right -> #( #root #root )).
			                (#selfLoop -> #( #root #root #selfLoop )).
			                (#leaf -> #( #left #right )) }.

	result := OPDependencyTopologicalSorter
		          sort: #( #leaf #selfLoop #right #left #root #root )
		          byDependencies: [ :each | dependencies at: each ]
		          tieBreaker: [ :each | 10 ].

	self assert: result size equals: 5.
	self assert: result first equals: #root.
	self assert: result last equals: #leaf.
	self assert: (result indexOf: #root) < (result indexOf: #left) description: 'Root must precede left branch'.
	self assert: (result indexOf: #root) < (result indexOf: #right) description: 'Root must precede right branch'.
	self assert: (result indexOf: #root) < (result indexOf: #selfLoop) description: 'Root must precede self-loop dependent'.
	self assert: (result indexOf: #left) < (result indexOf: #leaf) description: 'Left branch must precede leaf'.
	self assert: (result indexOf: #right) < (result indexOf: #leaf) description: 'Right branch must precede leaf'
]

{ #category : 'tests' }
OPDependencyTopologicalSorterTest >> testEmptyAndSingleElementCollections [

	| emptyResult singleResult |
	emptyResult := OPDependencyTopologicalSorter sort: #(  ) byDependencies: [ :each | #(  ) ] tieBreaker: [ :each | 10 ].
	singleResult := OPDependencyTopologicalSorter sort: #( #only ) byDependencies: [ :each | #( #only ) ] tieBreaker: [ :each | 10 ].

	self assertEmpty: emptyResult.
	self assert: singleResult equals: #( #only )
]

{ #category : 'tests' }
OPDependencyTopologicalSorterTest >> testMultiHopDependencyChainRegardlessOfInputOrder [

	| dependencies priorities result |
	dependencies := Dictionary newFrom: {
			                (#nodeA -> #(  )).
			                (#nodeB -> #(  )).
			                (#nodeC -> #(  )).
			                (#hostEdge -> #( #nodeA #nodeB )).
			                (#childEdge -> #( #nodeC #hostEdge )).
			                (#grandchildEdge -> #( #childEdge )) }.
	priorities := Dictionary newFrom: {
			              (#nodeA -> 10).
			              (#nodeB -> 10).
			              (#nodeC -> 10).
			              (#hostEdge -> 20).
			              (#childEdge -> 20).
			              (#grandchildEdge -> 20) }.

	result := OPDependencyTopologicalSorter
		          sort: #( #grandchildEdge #childEdge #hostEdge #nodeC #nodeB #nodeA )
		          byDependencies: [ :each | dependencies at: each ]
		          tieBreaker: [ :each | priorities at: each ].

	self assert: result equals: #( #nodeC #nodeB #nodeA #hostEdge #childEdge #grandchildEdge )
]

{ #category : 'tests' }
OPDependencyTopologicalSorterTest >> testTieBreakerOrdersByPriorityAndPreservesInputOrderOnEqualPriority [

	| priorities result |
	priorities := Dictionary newFrom: {
			              (#boundary -> 5).
			              (#noteA -> 10).
			              (#noteB -> 10).
			              (#noteC -> 10).
			              (#edge -> 20) }.

	result := OPDependencyTopologicalSorter
		          sort: #( #edge #noteB #noteA #boundary #noteC )
		          byDependencies: [ :each | #(  ) ]
		          tieBreaker: [ :each | priorities at: each ].

	self assert: result equals: #( #boundary #noteB #noteA #noteC #edge )
]
