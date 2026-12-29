"
Primary controller managing a single diagram. 
Coordinates the layout, rendering canvas, shape addition/removal, and user interactions. 
Creates and manages specific element controllers utilizing OPControllerFactory. 
Bridges visual Roassal shapes with their logical controllers and underlying ViewModels.
"
Class {
	#name : 'OPDiagramController',
	#superclass : 'OPController',
	#instVars : [
		'announcer',
		'controllers',
		'editor',
		'plugin',
		'modelToControllerCache',
		'workbenchAnnouncer',
		'layouter',
		'controllerFactory',
		'canvasPresenter',
		'roassalShapeToControllerCache',
		'roassalShapesBeingAdded',
		'projectController',
		'appearanceCoordinator'
	],
	#category : 'OpenPonk-Core-Controllers',
	#package : 'OpenPonk-Core',
	#tag : 'Controllers'
}

{ #category : 'events' }
OPDiagramController >> addCanvasInteractionEventsFor: aCanvas [

	aCanvas when: OPRSElementsDraggedEvent send: #elementsDragged: to: self.
	aCanvas when: OPRSShapeResizedEvent send: #shapeResized: to: self.
	aCanvas when: OPRSEdgeWaypointsChangedEvent send: #edgeWaypointsChanged: to: self.
	aCanvas when: OPRSEdgeAnchorChangedEvent send: #edgeAnchorChanged: to: self
]

{ #category : 'controllers management' }
OPDiagramController >> addController: aController [
	aController diagramController: self.
	self controllers add: aController
]

{ #category : 'accessing' }
OPDiagramController >> addMouseEventsFor: aRoassalShape [
	aRoassalShape
		when: RSMouseRightClick
		do: [ :event | self roassalShapeContextClicked: event ]
		for: self.
	aRoassalShape
		when: RSMouseDoubleClick
		do: [ :event | self roassalShapeDoubleClicked: event ]
		for: self.
	aRoassalShape
		when: RSMouseEnter
		do: [ :event | self hoverRoassalShape: event shape ]
		for: self
]

{ #category : 'enumerating' }
OPDiagramController >> allModelElementsWithPossibleController [
			"Returns only elements that can have a dedicated controller."
			^ Array streamContents: [ :stream |
				stream nextPut: self model.
				self viewModel allChildrenModels do: [ :each |
					(each ~= self model and: [ self hasSupportForModel: each ])
						ifTrue: [ stream nextPut: each ] ] ]
]

{ #category : 'enumerating' }
OPDiagramController >> allModelElementsWithPossibleDiagramElement [
			"Returns all elements that have ANY diagram element (even labels without controller)."
			^ Array with: self model withAll: self viewModel allChildrenModels
]

{ #category : 'accessing' }
OPDiagramController >> announcer [

	^ announcer ifNil: [ announcer := Announcer new ]
]

{ #category : 'highlighting' }
OPDiagramController >> appearanceCoordinator [

	^ appearanceCoordinator ifNil: [ appearanceCoordinator := OPDiagramAppearanceCoordinator on: self ]
]

{ #category : 'userinterface' }
OPDiagramController >> applyDefaultLayout [

	self layouter defaultLayout
]

{ #category : 'controllers management' }
OPDiagramController >> cachedControllerForModel: aModel [

	^ modelToControllerCache at: aModel
]

{ #category : 'controllers management' }
OPDiagramController >> cachedControllerForModel: aModel ifFound: aFoundBlock [

	^ modelToControllerCache at: aModel ifPresent: aFoundBlock
]

{ #category : 'controllers management' }
OPDiagramController >> cachedControllerForModel: aModel ifFound: aFoundBlock ifNone: aNoneBlock [

	^ modelToControllerCache
		  at: aModel
		  ifPresent: aFoundBlock
		  ifAbsent: aNoneBlock
]

{ #category : 'controllers management' }
OPDiagramController >> cachedControllerForModel: aModel ifNone: aNoneBlock [

	^ modelToControllerCache at: aModel ifAbsent: aNoneBlock
]

{ #category : 'controllers management' }
OPDiagramController >> cachedControllerForRoassalShape: aRoassalShape [

	^ roassalShapeToControllerCache at: aRoassalShape
]

{ #category : 'controllers management' }
OPDiagramController >> cachedControllerForRoassalShape: aRoassalShape ifNone: aBlock [

	^ roassalShapeToControllerCache at: aRoassalShape ifAbsent: aBlock
]

{ #category : 'connecting' }
OPDiagramController >> canBeTargetFor: aController [

	^ aController class inheritsFrom: OPDiagramOnlyController
]

{ #category : 'testing' }
OPDiagramController >> canRedo [

	^ self undoManager canRedo
]

{ #category : 'testing' }
OPDiagramController >> canUndo [

	^ self undoManager canUndo
]

{ #category : 'accessing' }
OPDiagramController >> canvas [
	^ canvasPresenter canvas
]

{ #category : 'accessing' }
OPDiagramController >> canvasPresenter [

	^ canvasPresenter
]

{ #category : 'accessing' }
OPDiagramController >> canvasPresenter: aCanvasPresenter [
	canvasPresenter := aCanvasPresenter.
	(canvasPresenter respondsTo: #diagramController:) ifTrue: [
		canvasPresenter diagramController: self ].
	self addMouseEventsFor: canvasPresenter canvas.
	self addCanvasInteractionEventsFor: canvasPresenter canvas
]

{ #category : 'private' }
OPDiagramController >> commandsForDraggedLines: anEvent [
	"Answer collection of waypoint change commands for all affected edges."
	| commands |
	commands := OrderedCollection new.
	anEvent lines do: [ :eachLine |
		(eachLine model isKindOf: OPEdge) ifTrue: [
			| edgeModel oldControlPoints newControlPoints |
			edgeModel := eachLine model.
			oldControlPoints := anEvent initialLineControlPoints at: eachLine ifAbsent: [ eachLine innerControlPoints ].
			newControlPoints := eachLine innerControlPoints.
			oldControlPoints ~= newControlPoints ifTrue: [
				commands add: (OPModifyEdgeWaypointsCommand
					edge: edgeModel
					oldWaypoints: { eachLine controlPoints first } , oldControlPoints , { eachLine controlPoints last }
					newWaypoints: eachLine controlPoints copy) ] ] ].
	^ commands
]

{ #category : 'canvas-drag' }
OPDiagramController >> commandsForDraggedShapes: anEvent [
	"Answer collection of bounds change commands for all dragged nodes."
	| commands |
	commands := OrderedCollection new.
	anEvent shapes do: [ :eachShape |
		(eachShape model isKindOf: OPBoundNode) ifTrue: [
			| elementModel oldPosition newPosition |
			elementModel := eachShape model.
			oldPosition := anEvent initialPositions at: eachShape ifAbsent: [ eachShape position ].
			newPosition := eachShape position.
			oldPosition ~= newPosition ifTrue: [
				| oldBounds newBounds |
				oldBounds := OPNodeBounds withPosition: oldPosition extent: eachShape extent.
				newBounds := OPNodeBounds withPosition: newPosition extent: eachShape extent.
				commands add: ((anEvent hasInitialAnchorFor: eachShape)
					ifTrue: [
						| oldAnchorState anchorConstraint |
						oldAnchorState := anEvent initialAnchorFor: eachShape.
						anchorConstraint := eachShape propertyAt: OPRSAnchorConstraint.
						(OPChangeAnchoredBoundsCommand
							element: elementModel
							oldBounds: oldBounds
							newBounds: newBounds)
							oldBalance: oldAnchorState first
							newBalance: anchorConstraint balance
							oldDistanceToLine: oldAnchorState second
							newDistanceToLine: anchorConstraint distanceToLine;
							yourself ]
					ifFalse: [
						OPChangeBoundsCommand
							element: elementModel
							oldBounds: oldBounds
							newBounds: newBounds ]) ] ] ].
	^ commands
]

{ #category : 'accessing' }
OPDiagramController >> commonElementControllers [
	^ self controllers select: #isCommon
]

{ #category : 'accessing' }
OPDiagramController >> commonElements [
	^ self commonElementControllers collect: #model as: Array
]

{ #category : 'accessing' }
OPDiagramController >> controllerFactory [
	^ OPControllerFactory withCommonElementsFor: self
]

{ #category : 'controllers management' }
OPDiagramController >> controllerForModel: aModel [

	aModel = self model ifTrue: [ ^ self ].
	^ self cachedControllerForModel: aModel
]

{ #category : 'controllers management' }
OPDiagramController >> controllerForModel: aModel ifFound: aFoundBlock [

	aModel = self model ifTrue: [ ^ aFoundBlock value: self ].
	^ self cachedControllerForModel: aModel ifFound: aFoundBlock
]

{ #category : 'controllers management' }
OPDiagramController >> controllerForModel: aModel ifFound: aFoundBlock ifNone: aNoneBlock [

	aModel = self model ifTrue: [ ^ aFoundBlock value: self ].
	^ self
		  cachedControllerForModel: aModel
		  ifFound: aFoundBlock
		  ifNone: aNoneBlock
]

{ #category : 'controllers management' }
OPDiagramController >> controllerForModel: aModel ifNone: aFoundBlock [

	aModel = self model ifTrue: [ ^ self ].
	^ self cachedControllerForModel: aModel ifNone: aFoundBlock
]

{ #category : 'controllers management' }
OPDiagramController >> controllerForRoassalShape: aFigure [

	aFigure = self canvas ifTrue: [ ^ self ].
	^ self cachedControllerForRoassalShape: aFigure
	"^ self controllers detect: [ :ctrl | ctrl figure = aFigure ]"
]

{ #category : 'controllers management' }
OPDiagramController >> controllerForRoassalShape: aFigure ifNone: aBlock [

	aFigure = self canvas ifTrue: [ ^ self ].
	^ self cachedControllerForRoassalShape: aFigure ifNone: aBlock
	"^ self controllers detect: [ :ctrl | ctrl figure = aFigure ]"
]

{ #category : 'controllers management' }
OPDiagramController >> controllers [
	^ controllers ifNil: [ controllers := Set new ]
]

{ #category : 'showing elements' }
OPDiagramController >> creationPriorityForDiagramElement: aDiagramElement [

	aDiagramElement shouldHaveController ifFalse: [ ^ 100 ].
	^ (self viewModelRegistry viewModelFor: aDiagramElement ownModelElement) creationPriority
]

{ #category : 'selection' }
OPDiagramController >> deselectAll [
	self editor ifNotNil: [ :activeEditor |
		activeEditor palette ifNotNil: [ :activePalette |
			activePalette selectedTool ifNotNil: [ :activeTool |
				activeTool deselect ] ] ].
	self canvas ifNotNil: [ :activeCanvas |
		activeCanvas propertyAt: OPRSSelectableCanvas ifPresent: [ :interaction |
			interaction selectedShapes ifNotEmpty: [
				| shapesToUnhighlight |
				shapesToUnhighlight := interaction selectedShapes copy.
				interaction
					selectShapes: RSGroup new
					byEvent: (RSMouseClick new canvas: activeCanvas; position: 0 @ 0; yourself).
				shapesToUnhighlight detect: #isSelectable ifFound: [ :selectableShape |
					(selectableShape propertyAt: OPRSSelectable) unhighlightRecordedShapes: activeCanvas ] ] ] ].
	self announcer announce: OPAllShapesDeselected new
]

{ #category : 'selection' }
OPDiagramController >> deselectController: aController [
	"Deselect aController in the active palette tool and workbench form."
	self editor ifNotNil: [ :activeEditor |
		activeEditor palette ifNotNil: [ :activePalette |
			activePalette selectedTool ifNotNil: [ :activeTool |
				activeTool deselectController: aController ] ] ]
]

{ #category : 'accessing' }
OPDiagramController >> diagram [

	^ self diagramElement
]

{ #category : 'accessing' }
OPDiagramController >> diagramController [

	^ self
]

{ #category : 'rebuilding' }
OPDiagramController >> diagramFocused [

	self updateAfterDiagramFocused.
	self isRendered ifTrue: [ ^ self ].

	self diagramElement canvas: self canvas.
	(self sortDiagramElementsTopologically: self diagramElement ownedElements) do: [ :each | self showDiagramElement: each ].
	self diagramElement updateRenderFromSelf
]

{ #category : 'event handling' }
OPDiagramController >> edgeAnchorChanged: anEvent [

	| targetLine targetEdge command |
	self undoManager isExecutingUndoRedo ifTrue: [ ^ self ].
	targetLine := anEvent line.
	targetLine ifNil: [ ^ self ].
	targetEdge := (targetLine model isKindOf: OPEdge)
		              ifTrue: [ targetLine model ]
		              ifFalse: [
				              (self controllerForRoassalShape: targetLine ifNone: [ nil ]) ifNotNil: [ :edgeController |
					              (edgeController diagramElement isKindOf: OPEdge) ifTrue: [ edgeController diagramElement ] ] ].
	targetEdge ifNil: [ ^ self ].
	anEvent oldBalance = anEvent newBalance ifTrue: [ ^ self ].
	command := OPModifyEdgeAnchorCommand
		           edge: targetEdge
		           endpoint: anEvent endpoint
		           oldBalance: anEvent oldBalance
		           newBalance: anEvent newBalance.
	self undoManager execute: command
]

{ #category : 'event handling' }
OPDiagramController >> edgeWaypointsChanged: anEvent [

	| targetLine targetEdge command |
	self undoManager isExecutingUndoRedo ifTrue: [ ^ self ].
	targetLine := anEvent line.
	targetLine ifNil: [ ^ self ].
	targetEdge := (targetLine model isKindOf: OPEdge)
		              ifTrue: [ targetLine model ]
		              ifFalse: [
				              (self controllerForRoassalShape: targetLine ifNone: [ nil ]) ifNotNil: [ :edgeController |
					              (edgeController diagramElement isKindOf: OPEdge) ifTrue: [ edgeController diagramElement ] ] ].
	targetEdge ifNil: [ ^ self ].
	anEvent oldWaypoints = anEvent newWaypoints ifTrue: [ ^ self ].
	command := OPModifyEdgeWaypointsCommand edge: targetEdge oldWaypoints: anEvent oldWaypoints newWaypoints: anEvent newWaypoints.
	self undoManager execute: command
]

{ #category : 'ui interaction' }
OPDiagramController >> editor [

	^ editor
]

{ #category : 'ui interaction' }
OPDiagramController >> editor: anEditor [
	editor := anEditor
]

{ #category : 'ui interactions' }
OPDiagramController >> elementsDragged: anEvent [
	"Handle canvas drag event by recording moved nodes and line waypoints into an undoable transaction."

	| commands |
	self undoManager isExecutingUndoRedo ifTrue: [ ^ self ].
	commands := (self commandsForDraggedShapes: anEvent) , (self commandsForDraggedLines: anEvent).
	commands ifEmpty: [ ^ self ].
	self executeDragCommands: commands
]

{ #category : 'ui interaction' }
OPDiagramController >> ensureDeselected [

	self deselectAll
]

{ #category : 'private' }
OPDiagramController >> executeDragCommands: aCollectionOfCommands [
	"Execute drag change commands within a labeled undo transaction."

	| transactionLabel activeUndoManager |
	transactionLabel := aCollectionOfCommands size > 1
		                    ifTrue: [ 'Move Elements' ]
		                    ifFalse: [ 'Move Element' ].
	activeUndoManager := self undoManager.
	activeUndoManager
		inTransactionLabeled: transactionLabel
		do: [ aCollectionOfCommands do: [ :eachCommand | activeUndoManager execute: eachCommand ] ]
]

{ #category : 'ui interaction' }
OPDiagramController >> form [

	^ self editor form
]

{ #category : 'controllers management' }
OPDiagramController >> hasControllerForModel: aModel [

	^ aModel = self model or: [
		  self cachedControllerForModel: aModel ifNone: [ ^ false ].
		  true ]
]

{ #category : 'controllers management' }
OPDiagramController >> hasControllerForRoassalShape: aRoassalShape [

	^ aRoassalShape = self canvas or: [ 
		  self cachedControllerForRoassalShape: aRoassalShape ifNone: [ ^ false ].
		  true ]
]

{ #category : 'selection' }
OPDiagramController >> hasSelectedCanvasShapes [

	canvasPresenter ifNil: [ ^ false ].
	^ canvasPresenter canvas
		  propertyAt: OPRSSelectableCanvas
		  ifPresent: [ :interaction | interaction selectedShapes isNotEmpty ]
		  ifAbsent: [ false ]
]

{ #category : 'testing' }
OPDiagramController >> hasSupportForModel: aModel [
	^ controllerFactory hasControllerFor: aModel
]

{ #category : 'figures' }
OPDiagramController >> hideAllElements [

	[ self controllers isNotEmpty ] whileTrue: [ 
		self controllers anyOne removeControllerAndDiagramElement ].
	self canvas signalUpdate
]

{ #category : 'showing/hiding' }
OPDiagramController >> hideModelFromDiagram: aModel [
	self
		controllerForModel: aModel
		ifFound: [ :ctrl |
			ctrl removeControllerAndDiagramElement.
			self updateCanvas ]
]

{ #category : 'protocol-canvas' }
OPDiagramController >> hoverController: aController [

	self editor palette selectedTool hoveredController: aController
]

{ #category : 'protocol-canvas' }
OPDiagramController >> hoverRoassalShape: aRoassalShape [

	self hoverController: (self controllerForRoassalShape: aRoassalShape)
]

{ #category : 'ui interaction' }
OPDiagramController >> incompatiblePaletteItemNames [
	^ OPDiagramOnlyController allSubclasses
		reject: [ :eachClass | self canBeTargetFor: eachClass new ]
		thenCollect: [ :each | each paletteItemName ]
]

{ #category : 'initialization' }
OPDiagramController >> initialize [
	super initialize.
	controllerFactory := self controllerFactory.
	roassalShapesBeingAdded := Set new.
	modelToControllerCache := OPModelToControllerCache for: self.
	roassalShapeToControllerCache := OPRoassalShapeToControllerCache for: self
]

{ #category : 'ui interaction' }
OPDiagramController >> initializePalette: aPalette [
	self subclassResponsibility
]

{ #category : 'testing' }
OPDiagramController >> isVisibleInDiagram: aModel [
	^ self hasControllerForModel: aModel
]

{ #category : 'accessing' }
OPDiagramController >> layouter [
	^ layouter
		ifNil: [ layouter := self plugin layouterClass new diagramController: self ]
]

{ #category : 'accessing' }
OPDiagramController >> layouter: aLayouter [
	layouter := aLayouter
]

{ #category : 'accessing' }
OPDiagramController >> modelForRoassalShape: aRoassalShape [
	^ (self controllerForRoassalShape: aRoassalShape) model
]

{ #category : 'controllers management' }
OPDiagramController >> modelsWithController [

	^ self controllers collect: #model
]

{ #category : 'controllers management' }
OPDiagramController >> newControllerFor: aModel [

	^ controllerFactory newControllerFor: aModel
]

{ #category : 'ui interaction' }
OPDiagramController >> openInForm: aViewModel [

	self form viewModel: aViewModel
]

{ #category : 'accessing' }
OPDiagramController >> plugin [
	^ plugin ifNil: [ OPPluginRegistry default pluginForController: self ]
]

{ #category : 'accessing' }
OPDiagramController >> project [

	^ self projectController project
]

{ #category : 'accessing' }
OPDiagramController >> projectController [

	^ projectController
]

{ #category : 'accessing' }
OPDiagramController >> projectController: aProjectController [
	self unsubscribeFromUndoManager.
	projectController := aProjectController.
	projectController ifNotNil: [ self subscribeToUndoManager ]
]

{ #category : 'undo/redo' }
OPDiagramController >> redo [
	"Redo the latest undone action in the active project."

	self undoManager redo
]

{ #category : 'highlighting' }
OPDiagramController >> refreshHighlightersAfterThemeChange [

	appearanceCoordinator ifNotNil: [ :coordinator | coordinator refreshAfterThemeChange ]
]

{ #category : 'destruction' }
OPDiagramController >> removeAllControllers [

	self controllers copy do: [ :eachController | eachController ensureDeselected ].
	self diagramElement ifExists: [ :activeDiagram | activeDiagram ownedElements do: #removeRender ].
	[ self controllers isNotEmpty ] whileTrue: [ self controllers anyOne removeController ]
]

{ #category : 'destruction' }
OPDiagramController >> removeController [

	self unsubscribeFromUndoManager.
	super removeController
]

{ #category : 'controllers management' }
OPDiagramController >> removeController: aController [
	self deselectController: aController.
	self controllers remove: aController ifAbsent: [ ]
]

{ #category : 'destruction' }
OPDiagramController >> removeModelElement: aModel [

	| command activeUndoManager |
	command := OPRemoveModelElementCommand model: aModel diagramController: self.
	activeUndoManager := self undoManager.
	activeUndoManager inTransaction: [ activeUndoManager execute: command ]
]

{ #category : 'destruction' }
OPDiagramController >> removeModelOfRoassalShape: aRoassalShape [
	| controller |
	aRoassalShape ifNil: [ ^ self ].
	controller := self controllerForRoassalShape: aRoassalShape ifNone: [ ^ self ].
	self removeModelElement: controller model
]

{ #category : 'figures' }
OPDiagramController >> rendered: aController [

	roassalShapesBeingAdded remove: aController ifAbsent: [ ].
	self addMouseEventsFor: aController roassalShape.
	appearanceCoordinator ifNotNil: [ :coordinator | coordinator applyToController: aController ].
	announcer ifNotNil: [ :activeAnnouncer | activeAnnouncer announce: (OPDiagramElementRendered controller: aController) ]
]

{ #category : 'figures' }
OPDiagramController >> roassalShape [

	^ self canvas
]

{ #category : 'events' }
OPDiagramController >> roassalShapeDoubleClicked: anEvent [
	"Handle double click on shapes: select target controller and focus the first form input."

	| ctrl |
	ctrl := self controllerForRoassalShape: anEvent shape ifNone: [ ^ self ].
	self selectController: ctrl.
	self form ifNotNil: [ :form | form focusFirstInput ]
]

{ #category : 'accessing' }
OPDiagramController >> roassalShapeForModel: aModel [

	^ (self controllerForModel: aModel) roassalShape
]

{ #category : 'selection' }
OPDiagramController >> selectController: aController [
	"Select a controller in diagram palette and workbench form."
	self editor ifNotNil: [ :activeEditor |
		activeEditor palette selectSelectionTool selectedTool
			selectedControllers: { aController } ]
]

{ #category : 'selection' }
OPDiagramController >> selectControllers: aCollectionOfControllers [

	| controllersArray |
	controllersArray := aCollectionOfControllers asArray.
	self editor ifNotNil: [ :activeEditor |
		activeEditor palette selectSelectionTool selectedTool selectedControllers: controllersArray ].
	self canvas ifNotNil: [ :activeCanvas |
			activeCanvas propertyAt: OPRSSelectableCanvas ifPresent: [ :selectableCanvas |
					| renderedShapes |
					renderedShapes := (controllersArray select: #isRendered thenCollect: #roassalShape) asGroup.
					selectableCanvas selectShapes: renderedShapes byEvent: (RSMouseClick new
							 canvas: activeCanvas;
							 position: 0 @ 0;
							 yourself) ] ]
]

{ #category : 'selection' }
OPDiagramController >> selectedControllers [
	^ self editor
		ifNotNil: [ :activeEditor |
			activeEditor palette
				ifNotNil: [ :activePalette |
					activePalette selectedTool
						ifNotNil: [ :activeTool |
							(activeTool respondsTo: #selectedControllers)
								ifTrue: [ activeTool selectedControllers ]
								ifFalse: [ #( ) ] ]
						ifNil: [ #( ) ] ]
				ifNil: [ #( ) ] ]
		ifNil: [ #( ) ]
]

{ #category : 'accessing' }
OPDiagramController >> selectedElements [
	^ (self canvas propertyAt: OPRSSelectableCanvas) selectedShapes
]

{ #category : 'canvas events' }
OPDiagramController >> selectedShapes: shapes onPosition: aPoint [
	self editor ifNotNil: [ :activeEditor |
		activeEditor palette ifNotNil: [ :activePalette |
			activePalette selectedTool ifNotNil: [ :activeTool |
				| controllers |
				controllers := shapes collect: [ :eachShape | self controllerForRoassalShape: eachShape ].
				activeTool selectedControllers: controllers onPosition: aPoint.
				^ self ] ] ].
	"Headless execution fallback"
	shapes detect: #isSelectable ifFound: [ :shape |
		(shape propertyAt: OPRSSelectable) doHighlightShapes: shapes ]
]

{ #category : 'events' }
OPDiagramController >> shapeResized: anEvent [

	| shape node oldBounds newBounds command |
	self undoManager isExecutingUndoRedo ifTrue: [ ^ self ].
	shape := anEvent shape.
	(shape isNotNil and: [ shape model isKindOf: OPBoundNode ]) ifFalse: [ ^ self ].
	node := shape model.
	(anEvent oldExtent = anEvent newExtent and: [ anEvent oldPosition = anEvent newPosition ]) ifTrue: [ ^ self ].
	oldBounds := OPNodeBounds withPosition: anEvent oldPosition extent: anEvent oldExtent.
	newBounds := OPNodeBounds withPosition: anEvent newPosition extent: anEvent newExtent.
	command := OPChangeBoundsCommand element: node oldBounds: oldBounds newBounds: newBounds.
	self undoManager execute: command
]

{ #category : 'ui interaction' }
OPDiagramController >> showAllElements [

	| sortedModelElements |
	sortedModelElements := OPDependencyTopologicalSorter
		                       sort: self allModelElementsWithPossibleController
		                       byDependencies: [ :eachModelElement |
				                       eachModelElement = self model
					                       ifTrue: [ #(  ) ]
					                       ifFalse: [ (self viewModelRegistry viewModelFor: eachModelElement) dependingOnElements ] ]
		                       tieBreaker: [ :eachModelElement |
				                       eachModelElement = self model
					                       ifTrue: [ 0 ]
					                       ifFalse: [ (self viewModelRegistry viewModelFor: eachModelElement) creationPriority ] ].
	sortedModelElements do: [ :eachModelElement | self showWithoutDependentInDiagramModel: eachModelElement ]
]

{ #category : 'showing elements' }
OPDiagramController >> showDiagramElement: aDiagramElement [
	"Show diagram element and recursively traverse all owned diagram elements regardless of prior rendering state."

	aDiagramElement shouldHaveController ifTrue: [
			| controller |
			controller := self
				              controllerForModel: aDiagramElement ownModelElement
				              ifFound: [ :foundController |
						              (foundController isRendered and: [ aDiagramElement isRendered not ]) ifTrue: [
							              self error: 'Controller is already rendered by a different diagram element' ].
						              foundController ]
				              ifNone: [
						              aDiagramElement isDiagramOnly
							              ifTrue: [ controllerFactory newControllerFor: aDiagramElement ownModelElement ]
							              ifFalse: [ self newControllerFor: aDiagramElement ownModelElement ] ].
			controller diagramElement = aDiagramElement ifFalse: [ controller diagramElement: aDiagramElement ].
			controller isRendered ifFalse: [ controller showWithoutDependentInDiagram: self ] ].
	(self sortDiagramElementsTopologically: aDiagramElement ownedElements) do: [ :eachChildElement |
		self showDiagramElement: eachChildElement ]
]

{ #category : 'figures' }
OPDiagramController >> showInDiagramModel: aModel [

	self controllerForModel: aModel ifFound: [ :ctrl | ^ ctrl ].
	^ (self newControllerFor: aModel)
		  showInDiagram: self;
		  yourself
]

{ #category : 'construction' }
OPDiagramController >> showWithoutDependentInDiagram: aDiagramController [

	self = aDiagramController ifFalse: [ self error: 'Cannot show a diagram inside another diagram' ]
	
	"do nothing"
]

{ #category : 'figures' }
OPDiagramController >> showWithoutDependentInDiagramModel: aModel [

	self controllerForModel: aModel ifFound: [ :ctrl | ^ ctrl ].
	^ (self newControllerFor: aModel)
		  showWithoutDependentInDiagram: self;
		  yourself
]

{ #category : 'showing elements' }
OPDiagramController >> siblingDependenciesOf: aDiagramElement in: aSiblingSet [

	^ Array streamContents: [ :stream |
			  aDiagramElement directDependencyElements do: [ :eachDependency |
					  | cursor |
					  cursor := eachDependency.
					  [ cursor isNotNil and: [ cursor exists ] ] whileTrue: [
							  (aSiblingSet includes: cursor)
								  ifTrue: [
										  stream nextPut: cursor.
										  cursor := nil ]
								  ifFalse: [ cursor := cursor owningElement ] ] ] ]
]

{ #category : 'showing elements' }
OPDiagramController >> sortDiagramElementsTopologically: aCollection [

	| elementSet |
	aCollection size <= 1 ifTrue: [ ^ aCollection ].
	elementSet := aCollection asIdentitySet.
	^ OPDependencyTopologicalSorter
		  sort: aCollection
		  byDependencies: [ :eachElement | self siblingDependenciesOf: eachElement in: elementSet ]
		  tieBreaker: [ :eachElement | self creationPriorityForDiagramElement: eachElement ]
]

{ #category : 'undo/redo' }
OPDiagramController >> subscribeToUndoManager [
	self projectController undoManager announcer weak
		when: OPUndoRedoChanged
		send: #updateCanvas
		to: self
]

{ #category : 'undo/redo' }
OPDiagramController >> undo [
	"Undo the latest action in the active project."

	self undoManager undo
]

{ #category : 'undo/redo' }
OPDiagramController >> unsubscribeFromUndoManager [
	projectController ifNotNil: [ :activeProjectController |
		activeProjectController undoManager announcer unsubscribe: self ]
]

{ #category : 'event handling' }
OPDiagramController >> updateAfterDiagramFocused [

	| modelElementsToKeep |
	modelElementsToKeep := self
		                       allModelElementsWithPossibleDiagramElement
		                       asIdentitySet.
	self controllers
		reject: [ :each | each isDiagramOnly ]
		thenDo: [ :each |
				(modelElementsToKeep includes: each model)
					ifTrue: [ each updateAfterDiagramFocused ]
					ifFalse: [ each removeControllerAndDiagramElement ] ].
	self diagramElement allOwnedElements asIdentitySet
		reject: [ :each |
				each isDiagramOnly or: [
					modelElementsToKeep includes: each modelElement ] ]
		thenDo: [ :each |
				each remove.
				each owningElement: nil ]
]

{ #category : 'userinterface' }
OPDiagramController >> updateCanvas [

	self canvas signalUpdate
]

{ #category : 'validation' }
OPDiagramController >> validate [
	self controllers do: [ :each | each viewModel validate ]
]

{ #category : 'accessing' }
OPDiagramController >> visibleElements [
	^ self allModelElementsWithPossibleController
		select: [ :el | self isVisibleInDiagram: el ]
]

{ #category : 'accessing' }
OPDiagramController >> when: anEvent do: aBlock for: aSubscriber [

	^ self announcer when: anEvent do: aBlock for: aSubscriber
]

{ #category : 'protocol-events' }
OPDiagramController >> whenAllDeselectedDo: aBlock for: aSubscriber [

	self when: OPAllShapesDeselected do: aBlock for: aSubscriber
]

{ #category : 'accessing' }
OPDiagramController >> willRender: aController [

	(roassalShapesBeingAdded includes: aController) ifTrue: [ 
		self notify: 'Same controller is already being added' ].
	roassalShapesBeingAdded add: aController
]

{ #category : 'highlighting' }
OPDiagramController >> withoutHighlightsDo: aBlock [

	appearanceCoordinator ifNil: [ ^ aBlock value ].
	^ appearanceCoordinator suspendDuring: aBlock
]

{ #category : 'selection' }
OPDiagramController >> withoutSelectionDo: aBlock [

	| previousControllers |
	previousControllers := self selectedControllers copy.
	(previousControllers isEmpty and: [ self hasSelectedCanvasShapes not ]) ifTrue: [ ^ aBlock value ].
	self deselectAll.
	^ [ aBlock value ] ensure: [ previousControllers ifNotEmpty: [ self selectControllers: previousControllers ] ]
]

{ #category : 'accessing' }
OPDiagramController >> workbenchAnnouncer [
	^ workbenchAnnouncer
]

{ #category : 'accessing' }
OPDiagramController >> workbenchAnnouncer: anObject [
	workbenchAnnouncer := anObject
]

{ #category : 'zoom' }
OPDiagramController >> zoomToFit [

	self canvasPresenter zoomToFit
]
