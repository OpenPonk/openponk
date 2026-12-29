"
Tests dynamic property form generation, layout containment, and focus handling in workbench forms.
"
Class {
	#name : 'OPPropertiesFormTest',
	#superclass : 'TestCase',
	#instVars : [
		'form'
	],
	#category : 'OpenPonk-Spec-Tests-Form',
	#package : 'OpenPonk-Spec-Tests',
	#tag : 'Form'
}

{ #category : 'running' }
OPPropertiesFormTest >> setUp [
	super setUp.
	form := OPPropertiesForm new
]

{ #category : 'running' }
OPPropertiesFormTest >> tearDown [
	form := nil.
	super tearDown
]

{ #category : 'tests' }
OPPropertiesFormTest >> testBindDroplistPropertyItemsAppliesInitialValueWithoutError [

	| dummyTarget control |
	dummyTarget := OPPropertiesFormDummyViewModel new.
	dummyTarget value: #OptionB.
	form := OPPropertiesForm new.
	form viewModel: dummyTarget.
	control := form bindDroplist: 'Choice' property: #value items: #( #OptionA #OptionB #OptionC ).
	self assert: control selectedItem equals: #OptionB
]

{ #category : 'tests' }
OPPropertiesFormTest >> testBindNumberInputIgnoresEmptyNonNumericAndOutOfRangeTextAndRestoresOnFocusLost [

	| target numberInput undoManager window |
	undoManager := OPUndoManager new.
	form undoManager: undoManager.
	target := OPPropertiesFormDummyViewModel new.
	target value: 5.
	form viewModel: target.
	numberInput := (form bindNumberInput: 'Value' property: #value)
		               minimum: 1;
		               maximum: 10;
		               yourself.
	form rebuildWidget.

	#( '' '-' 'abc' '12abc' '0' '-3' '11' '2.5' ) do: [ :invalidText |
			numberInput text: invalidText.
			self assert: target value equals: 5.
			self deny: undoManager canUndo description: 'Invalid typed number text must not record an undo command' ].

	numberInput text: '7'.
	self assert: target value equals: 7.
	self assert: undoManager canUndo description: 'Valid typed number text must record an undo command'.

	window := form open.
	[
		numberInput text: ''.
		self assert: target value equals: 7.
		numberInput adapter widget textArea announcer announce: MorphLostFocus new.
		self assert: numberInput text equals: '7'.

		target value: 0.
		numberInput minimum: 0.
		form updateBoundValues.
		numberInput text: 'abc'.
		self assert: target value equals: 0.
		numberInput internalActions entries last execute.
		self assert: numberInput text equals: '0' ] ensure: [ window close ]
]

{ #category : 'tests' }
OPPropertiesFormTest >> testBindNumberInputRegistersBinding [

	| target numberInput |
	target := OPPropertiesFormDummyViewModel new.
	target value: 42.
	form viewModel: target.
	numberInput := form bindNumberInput: 'Value' property: #value.
	self assert: form bindings size equals: 1.
	self assert: form bindings first selector equals: #value.
	self assert: numberInput number equals: 42
]

{ #category : 'tests' }
OPPropertiesFormTest >> testBindNumberInputSupportsFloatRangeAndRejectsInvalidFloatText [

	| target numberInput undoManager |
	undoManager := OPUndoManager new.
	form undoManager: undoManager.
	target := OPPropertiesFormDummyViewModel new.
	target value: 1.5.
	form viewModel: target.
	numberInput := (form bindNumberInput: 'Ratio' property: #value)
		               beFloat;
		               minimum: 0.0;
		               maximum: 10.0;
		               yourself.

	#( '' '-' 'abc' '1.5abc' '3.' '1.2.3' '1-2' '-0.5' '10.5' '16rFF' ) do: [ :invalidText |
			numberInput text: invalidText.
			self assert: target value equals: 1.5.
			self deny: undoManager canUndo description: 'Invalid float input must not record an undo command' ].

	numberInput text: '2.25'.
	self assert: target value equals: 2.25.

	undoManager undo.
	self assert: target value equals: 1.5.
	self assert: numberInput number equals: 1.5
]

{ #category : 'tests' }
OPPropertiesFormTest >> testBindNumberInputUpdatesModelAndUndoReverts [
	| target numberInput undoManager |
	undoManager := OPUndoManager new.
	form undoManager: undoManager.
	target := OPPropertiesFormDummyViewModel new.
	target value: 10.
	form viewModel: target.
	numberInput := form bindNumberInput: 'Value' property: #value.

	numberInput number: 99.
	self assert: target value equals: 99.

	undoManager undo.
	self assert: target value equals: 10.
	self assert: numberInput number equals: 10
]

{ #category : 'tests' }
OPPropertiesFormTest >> testBindingsAndLayoutHelpers [

	| model viewModel itemsList |
	self assert: OPPropertiesForm initialWidth equals: 260.
	self assert: OPPropertiesForm minWidth equals: 180.
	model := OPTestEntityModel new.
	viewModel := OPTestEntityViewModel new
		             model: model;
		             yourself.
	form instVarNamed: #viewModel put: viewModel.
	form addLabel: 'Header'.
	form addSeparator.
	itemsList := form addList: 'Items'.
	form bindTextInput: 'Name' property: #name.
	form bindText: 'ShortText' property: #name.
	form bindLongText: 'Description' property: #name.
	form bindCheckbox: 'Active' property: #isNil.
	form bindEditableDroplist: 'Kind' property: #name items: #( 'A' 'B' ).
	self assert: form defaultKeyboardFocus identicalTo: itemsList.
	form rebuildWidget
]

{ #category : 'tests' }
OPPropertiesFormTest >> testDefaultKeyboardFocusWhenEmptyDelegatesToSuper [

	self assert: form defaultKeyboardFocus identicalTo: form
]

{ #category : 'tests' }
OPPropertiesFormTest >> testDiagramOnlyViewModelsBuildEditorForms [

	| project container diagram registry note boundary noteViewModel boundaryViewModel |
	project := OPProject named: 'DiagramOnlyFormTest'.
	container := OPTestContainerModel new
		             name: 'Root';
		             yourself.
	project addModel: container.
	diagram := OPOpenPonkDiagram forModelElement: container.
	project addDiagram: diagram.
	registry := OPViewModelRegistry forProject: project.
	note := OPNote new
		        text: 'Sample note';
		        owningElement: diagram;
		        yourself.
	boundary := OPBoundary new
		            name: 'Sample boundary';
		            owningElement: diagram;
		            yourself.
	noteViewModel := registry viewModelFor: note.
	boundaryViewModel := registry viewModelFor: boundary.

	[
		form viewModel: noteViewModel.
		self denyEmpty: form layout children.
		form viewModel: boundaryViewModel.
		self denyEmpty: form layout children ] ensure: [ form viewModel: nil ]
]

{ #category : 'tests' }
OPPropertiesFormTest >> testDropListIsNotEditableAndRubTextFieldWithDropListButtonReturnsSelf [

	| textField |
	self deny: SpDropListPresenter new isEditable description: 'Standard SpDropListPresenter must not be editable'.
	textField := SpRubTextFieldMorph new.
	self assert: textField withDropListButton identicalTo: textField
]

{ #category : 'tests' }
OPPropertiesFormTest >> testEditableDropListAdapterAddToListConvertsTextToString [

	| presenter adapter |
	presenter := OPEditableDropListPresenter new.
	adapter := OPMorphicEditableDropListAdapter new.
	adapter adapt: presenter.
	adapter addToList: '2..4' asText.

	self assert: presenter selectedItem class identicalTo: ByteString.
	self assert: presenter selectedItem equals: '2..4'
]

{ #category : 'tests' }
OPPropertiesFormTest >> testEditableDropListPresenterAdapterAndMorph [

	| presenter adapter morph displayModel itemPresenter |
	self assert: OPEditableDropListPresenter adapterName identicalTo: #OPMorphicEditableDropListAdapter.
	presenter := OPEditableDropListPresenter new.
	presenter items: #( 'One' 'Two' ).
	adapter := OPMorphicEditableDropListAdapter new.
	adapter adapt: presenter.
	morph := adapter widget.

	self assert: morph class identicalTo: OPEditableDropListMorph.
	self deny: morph hasKeyboardFocus description: 'Unfocused editable drop list morph should not report keyboard focus'.
	self assert: morph listHeight > 12 description: 'Editable drop list height should include extra padding above superclass height'.

	displayModel := Mock new.
	itemPresenter := Mock new.
	displayModel stub configureDropList: morph item: itemPresenter.
	morph configureWith: displayModel item: itemPresenter.
	(displayModel should receive configureDropList: morph item: itemPresenter) once.

	morph instVarNamed: #contentMorph put: nil.
	self
		deny: morph hasKeyboardFocus
		description: 'Editable drop list morph without contentMorph must return false for keyboard focus'
]

{ #category : 'tests' }
OPPropertiesFormTest >> testExtensibleSingleOptionAppliesCustomValueToPresenter [

	| dummyTarget visitor description control |
	dummyTarget := OPPropertiesFormDummyViewModel new.
	dummyTarget value: '0..5'.
	form viewModel: dummyTarget.
	visitor := OPPropertiesFormMagritteVisitor new.
	visitor form: form.
	visitor viewModel: dummyTarget.
	description := MASingleOptionDescription new
		               beExtensible;
		               options: #( '0..1' '1..1' '0..*' '1..*' );
		               reference: MAStringDescription new;
		               accessor: #value;
		               label: 'Multiplicity';
		               yourself.
	visitor visit: description.
	control := form components detect: [ :each | (each respondsTo: #isEditable) and: [ each isEditable ] ] ifNone: [ nil ].
	self assert: control class identicalTo: OPEditableDropListPresenter.
	self assert: control selectedItem equals: '0..5'
]

{ #category : 'tests' }
OPPropertiesFormTest >> testExtensibleSingleOptionWritingCustomValueUpdatesModelAndUndoReverts [
	| dummyTarget undoManager visitor description control binding |
	undoManager := OPUndoManager new.
	form undoManager: undoManager.
	dummyTarget := OPPropertiesFormDummyViewModel new.
	dummyTarget value: '0..1'.
	form viewModel: dummyTarget.
	visitor := OPPropertiesFormMagritteVisitor new.
	visitor form: form.
	visitor viewModel: dummyTarget.
	description := MASingleOptionDescription new
		beExtensible;
		options: #( '0..1' '1..1' '0..*' '1..*' );
		reference: MAStringDescription new;
		accessor: #value;
		label: 'Multiplicity';
		yourself.
	visitor visit: description.
	control := form components detect: [ :each | (each respondsTo: #isEditable) and: [ each isEditable ] ] ifNone: [ nil ].
	binding := form bindings detect: [ :each | each presenter = control ].

	binding presenterValueChanged: '0..7'.
	self assert: dummyTarget value equals: '0..7'.

	undoManager undo.
	self assert: dummyTarget value equals: '0..1'.
	self assert: control selectedItem equals: '0..1'
]

{ #category : 'tests' }
OPPropertiesFormTest >> testExtensibleSingleOptionWritingThroughMorphicAdapterUpdatesModel [

	| dummyTarget visitor description control adapter |
	dummyTarget := OPPropertiesFormDummyViewModel new.
	dummyTarget value: '0..1'.
	form viewModel: dummyTarget.
	visitor := OPPropertiesFormMagritteVisitor new.
	visitor form: form.
	visitor viewModel: dummyTarget.
	description := MASingleOptionDescription new
		               beExtensible;
		               options: #( '0..1' '1..1' '0..*' '1..*' );
		               reference: MAStringDescription new;
		               accessor: #value;
		               label: 'Multiplicity';
		               yourself.
	visitor visit: description.
	control := form components detect: [ :each | (each respondsTo: #isEditable) and: [ each isEditable ] ].
	adapter := OPMorphicEditableDropListAdapter new.
	adapter adapt: control.

	adapter addToList: '2..4' asText.
	self assert: dummyTarget value equals: '2..4'.
	self assert: dummyTarget value class identicalTo: ByteString
]

{ #category : 'tests' }
OPPropertiesFormTest >> testFocusFirstInputSelectsAllText [
	"Verify that focusing the first input also selects its entire text content for immediate overwriting."
	| nameInput |
	nameInput := form addTextInput: 'Name'.
	nameInput text: 'Class'.

	form focusFirstInput.

	self assert: nameInput selectionInterval equals: (1 to: 5)
]

{ #category : 'tests' }
OPPropertiesFormTest >> testFocusFirstInputTakesKeyboardFocus [
	"Form must request keyboard focus when explicitly asked via #focusFirstInput"
	| spyForm |
	spyForm := OPPropertiesFormFocusSpy new.
	spyForm addTextInput: 'Name'.

	spyForm focusFirstInput.

	self
		assert: spyForm focusTaken
		description: 'focusFirstInput should request keyboard focus when an input control is present'
]

{ #category : 'tests' }
OPPropertiesFormTest >> testFocusFirstInputWhenEmptyDoesNotTakeKeyboardFocus [
	"Form must not request keyboard focus if there are no focusable controls"
	| spyForm |
	spyForm := OPPropertiesFormFocusSpy new.

	spyForm focusFirstInput.

	self
		deny: spyForm focusTaken
		description: 'focusFirstInput must not take keyboard focus when the form is empty'
]

{ #category : 'tests' }
OPPropertiesFormTest >> testFocusOrderExcludesLabels [
	"Ensure non-interactive labels are never registered in focusOrder"

	form addHeadingLabel: 'Section Title'.
	form addTextInput: 'Name'.
	form addDroplist: 'Type'.

	self assert: (form focusOrder collect: #class as: Array) equals: {
			SpTextInputFieldPresenter.
			SpDropListPresenter }
]

{ #category : 'tests' }
OPPropertiesFormTest >> testRebuildFormRebuildsOnAnnouncementAndIgnoresNilViewModel [

	| model viewModel originalInput |
	model := OPFormTestModel new.
	viewModel := OPFormTestViewModel forModel: model.
	form viewModel: viewModel.
	originalInput := form bindings first presenter.

	viewModel formEventsAnnouncer announce: OPElementFormNeedsRebuild new.
	self deny: form bindings first presenter identicalTo: originalInput.
	self assert: form bindings first presenter text equals: 'Initial'.

	form viewModel: nil.
	form rebuildForm.
	self assertEmpty: form components
]

{ #category : 'tests' }
OPPropertiesFormTest >> testRefreshThemeUpdatesDropListAndListIconsInPlaceWithoutRebuilding [

	| lightIcon darkIcon dropList itemsList dropListWidget listWidget window |
	lightIcon := (Form extent: 16 @ 16 depth: 32)
		             fillColor: Color black;
		             yourself.
	darkIcon := (Form extent: 16 @ 16 depth: 32)
		            fillColor: Color white;
		            yourself.
	form application: SpApplication defaultApplication.
	dropList := form addDroplist: 'Type'.
	dropList
		items: #( #Alpha #Beta );
		displayIcon: [ :eachItem |
				OPDiagramTheme current isDark
					ifTrue: [ darkIcon ]
					ifFalse: [ lightIcon ] ];
		selectItem: #Alpha.
	itemsList := form addList: 'Options'.
	itemsList
		items: #( #Alpha #Beta );
		displayIcon: [ :eachItem |
				OPDiagramTheme current isDark
					ifTrue: [ darkIcon ]
					ifFalse: [ lightIcon ] ].
	form rebuildWidget.

	OPDiagramTheme use: OPDiagramTheme light during: [
			window := form open.
			dropListWidget := dropList adapter widget.
			listWidget := itemsList adapter widget.
			self assert: dropListWidget currentIcon form identicalTo: lightIcon ].
	[
		OPDiagramTheme use: OPDiagramTheme dark during: [
				form refreshTheme.
				self assert: dropList adapter widget identicalTo: dropListWidget.
				self assert: itemsList adapter widget identicalTo: listWidget.
				self assert: dropListWidget currentIcon form identicalTo: darkIcon ] ] ensure: [ window ifNotNil: [ window close ] ]
]

{ #category : 'tests' }
OPPropertiesFormTest >> testTargetDoesNotStealKeyboardFocus [
	"Form must not request keyboard focus when switching targets"
	| spyForm dummyTarget |
	spyForm := OPPropertiesFormFocusSpy new.
	dummyTarget := OPPropertiesFormDummyViewModel new.

	spyForm viewModel: dummyTarget.

	self
		deny: spyForm focusTaken
		description: 'Setting viewModel: on properties form must not steal keyboard focus'
]

{ #category : 'tests' }
OPPropertiesFormTest >> testUndoManagerReassignmentUnsubscribesPreviousUndoManager [

	| firstUndoManager secondUndoManager model viewModel |
	firstUndoManager := OPUndoManager new.
	secondUndoManager := OPUndoManager new.
	model := OPFormTestModel new.
	viewModel := OPFormTestViewModel forModel: model.
	form undoManager: firstUndoManager.
	form viewModel: viewModel.

	form undoManager: secondUndoManager.

	self assert: form undoManager identicalTo: secondUndoManager.
	self
		deny: (firstUndoManager announcer subscriptions subscriptions anySatisfy: [ :subscription | subscription subscriber == form ])
		description: 'Previous undoManager announcer should no longer retain subscription to form'.
	self
		assert:
		(secondUndoManager announcer subscriptions subscriptions anySatisfy: [ :subscription | subscription subscriber == form ])
		description: 'New undoManager announcer should be subscribed to form'
]

{ #category : 'tests' }
OPPropertiesFormTest >> testVisitingExtensibleSingleOptionDescriptionCreatesEditableControl [

	| dummyTarget visitor description control |
	dummyTarget := OPPropertiesFormDummyViewModel new.
	dummyTarget value: '0..1'.
	form viewModel: dummyTarget.
	visitor := OPPropertiesFormMagritteVisitor new.
	visitor form: form.
	visitor viewModel: dummyTarget.
	description := MASingleOptionDescription new
		               beExtensible;
		               options: #( '0..1' '1..1' '0..*' '1..*' );
		               reference: MAStringDescription new;
		               accessor: #value;
		               label: 'Multiplicity';
		               yourself.
	visitor visit: description.
	control := form components detect: [ :each | (each respondsTo: #isEditable) and: [ each isEditable ] ] ifNone: [ nil ].
	self assert: control class identicalTo: OPEditableDropListPresenter.
	self assert: control isEditable description: 'Created drop list presenter must be marked editable'
]
