"
Reversible command recording and applying changes to an endpoint anchor balance on an edge attached to another edge. Updates persisted balance state and synchronizes rendered Roassal anchors and active control point handles across undo and redo.
"
Class {
	#name : 'OPModifyEdgeAnchorCommand',
	#superclass : 'OPCommand',
	#instVars : [
		'edge',
		'endpoint',
		'oldBalance',
		'newBalance'
	],
	#category : 'OpenPonk-Core-UndoRedo',
	#package : 'OpenPonk-Core',
	#tag : 'UndoRedo'
}

{ #category : 'instance creation' }
OPModifyEdgeAnchorCommand class >> edge: anEdge endpoint: anEndpointSymbol oldBalance: anOldBalance newBalance: aNewBalance [

	^ self new
		  edge: anEdge
		  endpoint: anEndpointSymbol
		  oldBalance: anOldBalance
		  newBalance: aNewBalance;
		  yourself
]

{ #category : 'testing' }
OPModifyEdgeAnchorCommand >> affectsModel [
	"Edge anchor balance changes only alter diagram visual attachment, not the domain model."

	^ false
]

{ #category : 'executing' }
OPModifyEdgeAnchorCommand >> applyBalance: aBalance [

	| targetLine controlPointsInteraction |
	endpoint = #source
		ifTrue: [ edge sourceAnchorBalance: aBalance ]
		ifFalse: [ edge targetAnchorBalance: aBalance ].
	edge isRendered ifFalse: [ ^ self ].
	targetLine := edge roassalShape.
	controlPointsInteraction := targetLine propertyAt: OPRSDraggableControlPoints ifAbsent: [ nil ].
	controlPointsInteraction
		ifNotNil: [ controlPointsInteraction updateDuring: [ edge updateRenderFromSelf ] ]
		ifNil: [ edge updateRenderFromSelf ]
]

{ #category : 'accessing' }
OPModifyEdgeAnchorCommand >> edge: anEdge endpoint: anEndpointSymbol oldBalance: anOldBalance newBalance: aNewBalance [

	self assert: (#( #source #target ) includes: anEndpointSymbol) description: 'Edge anchor endpoint must be #source or #target'.
	edge := anEdge.
	endpoint := anEndpointSymbol.
	oldBalance := anOldBalance.
	newBalance := aNewBalance
]

{ #category : 'executing' }
OPModifyEdgeAnchorCommand >> execute [

	self applyBalance: newBalance
]

{ #category : 'executing' }
OPModifyEdgeAnchorCommand >> undo [

	self applyBalance: oldBalance
]
