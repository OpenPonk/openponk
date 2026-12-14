"
Tests transactional color modification commands for diagram shapes and verifies undo/redo reversibility.
"
Class {
	#name : 'OPDiagramFigureColorCommandTest',
	#superclass : 'TestCase',
	#instVars : [
		'project',
		'package',
		'diagram',
		'diagramController',
		'undoManager',
		'classController'
	],
	#category : 'OpenPonk-Spec-Tests-Commands-RoassalShape',
	#package : 'OpenPonk-Spec-Tests',
	#tag : 'Commands-RoassalShape'
}

{ #category : 'running' }
OPDiagramFigureColorCommandTest >> setUp [
	| projectController |
	super setUp.
	project := OPProject new.
	package := OPNote new.
	project addDiagram: OPOpenPonkDiagram new.
	diagram := project diagrams first.
	projectController := OPProjectController forProject: project.
	undoManager := projectController undoManager.
	diagramController := OPTestDiagramController new.
	projectController addDiagramController: diagramController.
	diagramController
		workbenchAnnouncer: Announcer new;
		diagramElement: diagram;
		canvasPresenter: (OPCanvasPresenter new canvas: RSCanvas new; yourself).
	classController := OPNoteController new.
	diagramController addAsTargetFor: classController.
	undoManager clear
]

{ #category : 'running' }
OPDiagramFigureColorCommandTest >> tearDown [
	classController := nil.
	undoManager := nil.
	diagramController := nil.
	diagram := nil.
	package := nil.
	project := nil.
	super tearDown
]

{ #category : 'tests' }
OPDiagramFigureColorCommandTest >> testColorCommandContextMenuActivationsAndDefaultFontColor [

	| label |
	self assert: OPDiagramFigureFillColorCommand contextMenuActivation class identicalTo: CmdContextMenuActivation.
	self assert: OPDiagramFigureStrokeColorCommand contextMenuActivation class identicalTo: CmdContextMenuActivation.
	self assert: OPDiagramFigureFontColorCommand contextMenuActivation class identicalTo: CmdContextMenuActivation.
	label := OPLabel new.
	self assert: (OPDiagramFigureFontColorCommand defaultColorOf: label) equals: label defaultFontColor
]

{ #category : 'tests' }
OPDiagramFigureColorCommandTest >> testColorCommandMenuIconFormSetProvides1xAnd2xSwatches [

	| blueCommand formSet form1x form2x expectedFillPixel expectedBorderPixel |
	blueCommand := OPDiagramFigureBlueFillColorCommand new.
	formSet := blueCommand defaultMenuIconFormSet.
	expectedFillPixel := blueCommand adaptedMenuSwatchColor pixelValueForDepth: 32.
	expectedBorderPixel := OPDiagramTheme current mutedInkColor pixelValueForDepth: 32.

	self assert: formSet class identicalTo: FormSet.
	self assert: formSet extent equals: 25 @ 20.
	self assert: formSet depth equals: 32.
	self assertCollection: (formSet forms collect: #extent) hasSameElements: {
			(25 @ 20).
			(50 @ 40) }.

	form1x := formSet asForm.
	form2x := formSet asFormAtScale: 2.
	self assert: (form1x pixelValueAt: 0 @ 0) equals: expectedBorderPixel.
	self assert: (form1x pixelValueAt: 1 @ 1) equals: expectedFillPixel.
	self assert: (form2x pixelValueAt: 0 @ 0) equals: expectedBorderPixel.
	self assert: (form2x pixelValueAt: 1 @ 1) equals: expectedBorderPixel.
	self assert: (form2x pixelValueAt: 2 @ 2) equals: expectedFillPixel
]

{ #category : 'tests' }
OPDiagramFigureColorCommandTest >> testColorCommandMenuNamesIconsAbstractChecksAndDirectExecution [

	| element shape toolContext yellowCmd blueCmd greenCmd fontCmd defaultStrokeCmd customColorCmd |
	element := classController diagramElement.
	shape := classController roassalShape.
	toolContext := OPRoassalShapeContext for: diagramController canvasPresenter of: { shape }.

	self assert: OPRoassalShapeColorCommand isAbstract description: 'Root OPRoassalShapeColorCommand must be abstract'.
	self assert: OPDiagramFigureFillColorCommand isAbstract description: 'Category OPDiagramFigureFillColorCommand must be abstract'.
	self deny: OPDiagramFigureBlueFillColorCommand isAbstract description: 'Concrete color command must not be abstract'.

	self should: [ OPRoassalShapeColorCommand color ] raise: SubclassResponsibility.
	self should: [ OPRoassalShapeColorCommand colorAttribute ] raise: SubclassResponsibility.
	self should: [ OPRoassalShapeColorCommand defaultColorOf: element ] raise: SubclassResponsibility.

	blueCmd := OPDiagramFigureBlueFillColorCommand new.
	blueCmd readParametersFromContext: toolContext.
	self assert: blueCmd defaultMenuIconFormSet class identicalTo: FormSet.
	self assert: blueCmd defaultMenuIcon extent equals: 25 @ 20.
	self assert: OPDiagramFigureTransparentFillColorCommand new defaultMenuIconFormSet identicalTo: nil.
	self assert: OPDiagramFigureTransparentFillColorCommand new defaultMenuIcon extent equals: 25 @ 20.

	yellowCmd := OPDiagramFigureYellowFillColorCommand new.
	yellowCmd readParametersFromContext: toolContext.
	self assert: yellowCmd defaultMenuItemName equals: 'Yellow (default) [selected]'.
	self assert: blueCmd defaultMenuItemName equals: 'Blue'.

	blueCmd execute.
	self assert: blueCmd defaultMenuItemName equals: 'Blue [selected]'.
	self assert: yellowCmd defaultMenuItemName equals: 'Yellow (default)'.

	defaultStrokeCmd := OPDiagramFigureDefaultStrokeColorCommand new.
	defaultStrokeCmd readParametersFromContext: toolContext.
	self assert: defaultStrokeCmd colorName equals: 'Black'.

	customColorCmd := OPDiagramFigureBlueFillColorCommand new.
	customColorCmd stub color willReturn: (Color fromHexString: '123456').
	self assert: customColorCmd colorName equals: '#123456'.

	fontCmd := OPDiagramFigureBlueFontColorCommand new.
	fontCmd readParametersFromContext: toolContext.
	fontCmd execute.
	self assert: (element localStyle at: #fontColor ifAbsent: [ nil ]) identicalTo: nil.

	greenCmd := OPDiagramFigureGreenFillColorCommand new.
	greenCmd readParametersFromContext: toolContext.
	greenCmd stub undoManager willReturn: nil.
	greenCmd execute.
	self assert: element fillColor equals: OPDiagramFigureGreenFillColorCommand color
]

{ #category : 'tests' }
OPDiagramFigureColorCommandTest >> testDefaultFillColorCommandRemovesLocalStylePropertyAndIsUndoable [

	| shape element coloredCommand defaultCommand toolContext |
	element := classController diagramElement.
	shape := classController roassalShape.
	toolContext := OPRoassalShapeContext for: diagramController canvasPresenter of: { shape }.
	coloredCommand := OPDiagramFigureMagentaFillColorCommand new.
	coloredCommand readParametersFromContext: toolContext.
	coloredCommand execute.
	self assert: (element localStyle at: #fillColor) equals: OPDiagramFigureMagentaFillColorCommand color.
	self assert: element fillColor equals: OPDiagramFigureMagentaFillColorCommand color.
	defaultCommand := OPDiagramFigureDefaultFillColorCommand new.
	defaultCommand readParametersFromContext: toolContext.
	defaultCommand execute.
	self assert: (element localStyle at: #fillColor ifAbsent: [ nil ]) identicalTo: nil.
	undoManager undo.
	self assert: (element localStyle at: #fillColor) equals: OPDiagramFigureMagentaFillColorCommand color.
	self assert: element fillColor equals: OPDiagramFigureMagentaFillColorCommand color.
	undoManager redo.
	self assert: (element localStyle at: #fillColor ifAbsent: [ nil ]) identicalTo: nil
]

{ #category : 'tests' }
OPDiagramFigureColorCommandTest >> testDefaultStrokeAndFontColorCommandsAndColorMenuGroup [

	| shape element toolContext strokeCmd defaultStrokeCmd defaultFontCmd styleCommand |
	element := classController diagramElement.
	shape := classController roassalShape.
	toolContext := OPRoassalShapeContext for: diagramController canvasPresenter of: { shape }.

	self
		assert: (OPDiagramFigureBlueStrokeColorCommand canBeExecutedInContext: toolContext)
		description: 'Stroke color command should be executable on OPNote'.
	strokeCmd := OPDiagramFigureBlueStrokeColorCommand new.
	strokeCmd readParametersFromContext: toolContext.
	strokeCmd execute.
	self assert: (element localStyle at: #strokeColor) equals: OPDiagramFigureBlueStrokeColorCommand color.
	self assert: element strokeColor equals: OPDiagramFigureBlueStrokeColorCommand color.

	defaultStrokeCmd := OPDiagramFigureDefaultStrokeColorCommand new.
	defaultStrokeCmd readParametersFromContext: toolContext.
	self assert: defaultStrokeCmd color equals: Color black.
	defaultStrokeCmd execute.
	self assert: (element localStyle at: #strokeColor ifAbsent: [ nil ]) identicalTo: nil.
	undoManager undo.
	self assert: element strokeColor equals: OPDiagramFigureBlueStrokeColorCommand color.
	undoManager redo.
	self assert: (element localStyle at: #strokeColor ifAbsent: [ nil ]) identicalTo: nil.

	self assert: OPDiagramFigureFontColorCommand colorAttribute equals: #fontColor.
	self
		deny: (OPDiagramFigureDefaultFontColorCommand canBeExecutedInContext: toolContext)
		description: 'Font color command must not be executable on element that does not support #fontColor:'.
	defaultFontCmd := OPDiagramFigureDefaultFontColorCommand new.
	defaultFontCmd readParametersFromContext: toolContext.
	self assert: defaultFontCmd color equals: Color transparent.
	styleCommand := defaultFontCmd commandFor: element.
	self assert: styleCommand property equals: #fontColor.
	self assert: styleCommand newValue identicalTo: nil.

	self assert: (OPRoassalShapeColorMenuGroup colorNameFor: Color blue) equals: 'Blue'.
	self assert: (OPRoassalShapeColorMenuGroup colorNameFor: (Color fromHexString: 'DCE5EC')) equals: 'Slate'.
	self assert: (OPRoassalShapeColorMenuGroup colorNameFor: (Color fromHexString: 'D6FCEB')) equals: 'Mint'.
	self should: [ OPRoassalShapeColorMenuGroup colorNameFor: (Color fromHexString: '123456') ] raise: Error
]

{ #category : 'tests' }
OPDiagramFigureColorCommandTest >> testMagentaFillColorCommandIsUndoable [

	| shape initialColor command toolContext targetColor |
	shape := classController roassalShape.
	initialColor := classController diagramElement fillColor.
	targetColor := OPDiagramFigureMagentaFillColorCommand color.

	command := OPDiagramFigureMagentaFillColorCommand new.
	toolContext := OPRoassalShapeContext for: diagramController canvasPresenter of: { shape }.
	command readParametersFromContext: toolContext.
	command execute.

	self assert: classController diagramElement fillColor equals: targetColor.
	self denyEmpty: (undoManager instVarNamed: #undoStack).

	undoManager undo.
	self assert: classController diagramElement fillColor equals: initialColor.

	undoManager redo.
	self assert: classController diagramElement fillColor equals: targetColor
]

{ #category : 'tests' }
OPDiagramFigureColorCommandTest >> testMenuSwatchIconAdaptsToDarkThemeWhileKeepingCanonicalMenuItemName [

	| shape toolContext fillCmd strokeCmd fontCmd lightFillColor darkFillColor lightStrokeColor darkStrokeColor lightFontColor darkFontColor |
	shape := classController roassalShape.
	toolContext := OPRoassalShapeContext for: diagramController canvasPresenter of: { shape }.
	fillCmd := OPDiagramFigureYellowFillColorCommand new.
	fillCmd readParametersFromContext: toolContext.
	strokeCmd := OPDiagramFigureBlackStrokeColorCommand new.
	strokeCmd readParametersFromContext: toolContext.
	fontCmd := OPDiagramFigureBlackFontColorCommand new.
	fontCmd readParametersFromContext: toolContext.

	OPDiagramTheme use: OPDiagramTheme light during: [
			lightFillColor := fillCmd defaultMenuIconFormSet forms first colorAt: 12 @ 10.
			lightStrokeColor := strokeCmd defaultMenuIconFormSet forms first colorAt: 12 @ 10.
			lightFontColor := fontCmd defaultMenuIconFormSet forms first colorAt: 12 @ 10.
			self assert: fillCmd defaultMenuItemName equals: 'Yellow (default) [selected]' ].

	OPDiagramTheme use: OPDiagramTheme dark during: [
			darkFillColor := fillCmd defaultMenuIconFormSet forms first colorAt: 12 @ 10.
			darkStrokeColor := strokeCmd defaultMenuIconFormSet forms first colorAt: 12 @ 10.
			darkFontColor := fontCmd defaultMenuIconFormSet forms first colorAt: 12 @ 10.
			self assert: fillCmd defaultMenuItemName equals: 'Yellow (default) [selected]'.
			self deny: darkFillColor asHexString equals: lightFillColor asHexString.
			self
				assert: darkFillColor asHexString
				equals: (OPDiagramTheme dark adaptFillColor: OPDiagramFigureYellowFillColorCommand color) asHexString.
			self deny: darkStrokeColor asHexString equals: lightStrokeColor asHexString.
			self
				assert: darkStrokeColor asHexString
				equals: (OPDiagramTheme dark adaptStrokeColor: OPDiagramFigureBlackStrokeColorCommand color) asHexString.
			self deny: darkFontColor asHexString equals: lightFontColor asHexString.
			self
				assert: darkFontColor asHexString
				equals: (OPDiagramTheme dark adaptFontColor: OPDiagramFigureBlackFontColorCommand color) asHexString ]
]

{ #category : 'tests' }
OPDiagramFigureColorCommandTest >> testToggleRoassalShapeCommands [
	| container entity1 entity2 relation ctrl1 toolContext hideDepCmd showDepCmd hideCmd |
	[
		OPPluginRegistry setDefaultForTesting.
		container := OPTestContainerModel new.
		container instVarNamed: #uuid put: UUID new.
		entity1 := OPTestEntityModel new name: 'E1'; yourself.
		entity1 instVarNamed: #uuid put: UUID new.
		entity2 := OPTestEntityModel new name: 'E2'; yourself.
		entity2 instVarNamed: #uuid put: UUID new.
		relation := OPTestRelationModel new source: entity1; target: entity2; yourself.
		relation instVarNamed: #uuid put: UUID new.
		container add: entity1; add: entity2; add: relation.
		project addModel: container.
		diagram modelElement: container.
		diagramController model: container.
		ctrl1 := diagramController showInDiagramModel: entity1.
		diagramController showInDiagramModel: entity2.
		diagramController showInDiagramModel: relation.

		toolContext := OPRoassalShapeContext
			for: diagramController canvasPresenter
			of: { ctrl1 roassalShape }.
		self
			assert: (OPHideRoassalShapeCommand canBeExecutedInContext: toolContext)
			description: 'OPHideRoassalShapeCommand should be executable on hideable entity controller'.

		hideDepCmd := OPHideDependentRoassalShapeCommand new.
		self assert: hideDepCmd defaultMenuItemName equals: 'Hide dependent'.
		hideDepCmd readParametersFromContext: toolContext.
		hideDepCmd prepareFullExecutionInContext: toolContext.
		hideDepCmd execute.
		self
			deny: (diagramController hasControllerForModel: relation)
			description: 'OPHideDependentRoassalShapeCommand should hide dependent relation'.

		showDepCmd := OPShowDependentRoassalShapeCommand new.
		self assert: showDepCmd defaultMenuItemName equals: 'Show dependent'.
		showDepCmd readParametersFromContext: toolContext.
		showDepCmd prepareFullExecutionInContext: toolContext.
		showDepCmd execute.
		self
			assert: (diagramController hasControllerForModel: relation)
			description: 'OPShowDependentRoassalShapeCommand should show dependent relation again'.

		hideCmd := OPHideRoassalShapeCommand new.
		self assert: hideCmd defaultMenuItemName equals: 'Hide'.
		hideCmd readParametersFromContext: toolContext.
		hideCmd prepareFullExecutionInContext: toolContext.
		hideCmd execute.
		self
			deny: (diagramController hasControllerForModel: entity1)
			description: 'OPHideRoassalShapeCommand should hide the selected entity'
	] ensure: [ OPPluginRegistry resetDefault ]
]
