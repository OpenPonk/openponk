"
Spec presenter that provides the initial welcome screen and project browser for OpenPonk. 
Displays a list of recently opened projects and provides an interface for creating, opening, and importing project files.
"
Class {
	#name : 'OPProjectBrowser',
	#superclass : 'SpPresenter',
	#instVars : [
		'recentLabel',
		'recentList',
		'quickStartLabel',
		'projectNameInput',
		'pluginRegistry',
		'pluginsList',
		'templatesList',
		'createProjectButton',
		'openFromFileButton',
		'openRecentButton',
		'userGuideButton'
	],
	#category : 'OpenPonk-Spec-Windows',
	#package : 'OpenPonk-Spec',
	#tag : 'Windows'
}

{ #category : 'System-FileRegistry' }
OPProjectBrowser class >> fileReaderServicesForFile: fullName suffix: suffix [

	"Answers a collection of services that can handle the file and suffixes"

	<fileService>
	suffix = 'opp' ifTrue: [ ^ { self serviceOpen } ].
	^ {  }
]

{ #category : 'class initialization' }
OPProjectBrowser class >> initialize [

	self subscribeToThemeChanges
]

{ #category : 'class initialization' }
OPProjectBrowser class >> isOpenPonkDesktopLogoMorph: aMorph [

	| formExtent |
	(aMorph isKindOf: ImageMorph) ifFalse: [ ^ false ].
	(aMorph hasProperty: #isOpenPonkDesktopLogo) ifTrue: [ ^ true ].
	formExtent := aMorph formSet extent.
	(formExtent = OPCoreIcons logoFormSet extent or: [ formExtent = (425 @ 145) ]) ifFalse: [ ^ false ].
	^ (aMorph form colorAt: 0 @ 0) isTransparent
]

{ #category : 'world menu' }
OPProjectBrowser class >> menuCommandOn: aBuilder [
	<worldMenu>
	(aBuilder item: #OpenPonk)
		icon: OPCoreIcons openponkIcon;
		label: 'OpenPonk';
		order: 200;
		action: [ self open ]
]

{ #category : 'instance creation' }
OPProjectBrowser class >> open [

	<script>
	^ (self newApplication: OPApplication current) open
]

{ #category : 'class initialization' }
OPProjectBrowser class >> refreshDesktopLogo [

	| desktopLogo |
	desktopLogo := PolymorphSystemSettings desktopLogo.
	(self isOpenPonkDesktopLogoMorph: desktopLogo) ifFalse: [ ^ self ].
	desktopLogo
		setProperty: #isOpenPonkDesktopLogo toValue: true;
		formSet: OPCoreIcons logoFormSet
]

{ #category : 'class initialization' }
OPProjectBrowser class >> refreshWorldBranding [

	self refreshDesktopLogo.
	self refreshWorldMenubarIcon
]

{ #category : 'class initialization' }
OPProjectBrowser class >> refreshWorldMenubarIcon [

	| menubar |
	menubar := self currentWorld menubar.
	menubar ifNil: [ ^ self ].
	menubar submorphs
		select: [ :each | (each isKindOf: MenuItemMorph) and: [ each contents = 'OpenPonk' ] ]
		thenDo: [ :each | each icon: OPCoreIcons openponkIcon ]
]

{ #category : 'System-FileRegistry' }
OPProjectBrowser class >> serviceOpen [

	"answers a service for opening the project window from project file"

	^ SimpleServiceEntry
		  provider: self new
		  label: 'Open in OpenPonk'
		  selector: #openProjectFromFile:
		  description: 'Open OpenPonk project'
]

{ #category : 'class initialization' }
OPProjectBrowser class >> subscribeToThemeChanges [

	OPDiagramTheme announcer unsubscribe: self.
	OPDiagramTheme announcer when: OPThemeChanged send: #refreshWorldBranding to: self
]

{ #category : 'private' }
OPProjectBrowser >> centeredIcon: aForm inExtent: targetExtent [

	| sourceForm targetForm offset |
	aForm ifNil: [ ^ nil ].
	(aForm width >= targetExtent x and: [ aForm height >= targetExtent y ]) ifTrue: [ ^ aForm ].
	sourceForm := aForm asFormOfDepth: 32.
	targetForm := Form extent: (targetExtent max: sourceForm extent) depth: 32.
	offset := targetForm extent - sourceForm extent // 2.
	targetForm
		copy: (offset extent: sourceForm extent)
		from: 0 @ 0
		in: sourceForm
		rule: Form over.
	^ targetForm
]

{ #category : 'private' }
OPProjectBrowser >> configureIconizedTable: aTablePresenter iconExtent: anExtent [

	aTablePresenter
		addColumn: ((SpImageTableColumn evaluated: [ :item | self centeredIcon: item icon inExtent: anExtent ])
				 width: anExtent x;
				 beNotExpandable;
				 yourself);
		addColumn: ((SpStringTableColumn evaluated: [ :item | item name ])
				 beNotSortable;
				 yourself)
]

{ #category : 'initialization' }
OPProjectBrowser >> connectPresenters [
	super connectPresenters.
	self connectRecentProjects.
	self connectQuickStart
]

{ #category : 'initialization' }
OPProjectBrowser >> connectQuickStart [
	"Wires presenters for project creation, plugin selection, and template selection."

	| plugins iconExtent |
	projectNameInput whenTextChangedDo: [ :newValue | createProjectButton enabled: newValue isNotEmpty ].
	createProjectButton action: [ self createProject ].
	plugins := pluginRegistry plugins asOrderedCollection.
	iconExtent := self iconExtentForPlugins: plugins.
	self configureIconizedTable: pluginsList iconExtent: iconExtent.
	self configureIconizedTable: templatesList iconExtent: iconExtent.
	pluginsList
		items: plugins;
		whenSelectedItemChangedDo: [ :selectedPlugin | self updateTemplatesListFor: selectedPlugin ].
	templatesList
		whenSelectedItemChangedDo: [ :selectedTemplate | self templateSelected: selectedTemplate ];
		whenActivatedDo: [ self createProject ].
	pluginsList selectIndex: 1
]

{ #category : 'initialization' }
OPProjectBrowser >> connectRecentProjects [
	"Wires presenters for recent projects list and recent actions."
	recentList
		items: OPProjectStorage default projects;
		display: [ :eachProject | self projectLabelFor: eachProject ];
		whenSelectionChangedDo: [ :selection |
			openRecentButton enabled: selection selectedItem isNotNil ];
		whenActivatedDo: [ :selection |
			selection selectedItem ifNotNil: [ :selectedProject | self openProject: selectedProject ] ];
		contextMenu: [
			self projectMenu: self newMenu for: recentList selectedItem ].
	openRecentButton action: [
		recentList selectedItem ifNotNil: [ :selectedProject | self openProject: selectedProject ] ].
	openFromFileButton action: [ self openProjectFromFile ]
]

{ #category : 'project handling' }
OPProjectBrowser >> createProject [

	| selectedTemplate model project workbench |
	selectedTemplate := templatesList selectedItem.
	selectedTemplate ifNil: [ ^ self ].
	model := selectedTemplate createModel.
	(model respondsTo: #name:) ifTrue: [
		(selectedTemplate isExample not or: [ model name isNil ]) ifTrue: [ model name: self projectName ] ].
	project := OPProject named: self projectName.
	project addModel: model.
	workbench := self openProject: project.
	selectedTemplate isExample ifTrue: [
		(workbench respondsTo: #showAllElementsInAllDiagrams) ifTrue: [ workbench showAllElementsInAllDiagrams ] ]
]

{ #category : 'accessing - spec' }
OPProjectBrowser >> createProjectButton [
	^ createProjectButton
]

{ #category : 'private' }
OPProjectBrowser >> iconExtentForPlugins: aCollection [

	| defaultDimension maxWidth maxHeight |
	defaultDimension := (16 * self currentWorld displayScaleFactor) rounded.
	maxWidth := defaultDimension.
	maxHeight := defaultDimension.
	aCollection do: [ :eachPlugin |
			eachPlugin icon ifNotNil: [ :iconForm |
					maxWidth := maxWidth max: iconForm width.
					maxHeight := maxHeight max: iconForm height ] ].
	^ maxWidth @ maxHeight
]

{ #category : 'initialization' }
OPProjectBrowser >> initialize [
	pluginRegistry ifNil: [ pluginRegistry := OPPluginRegistry default ].
	super initialize
]

{ #category : 'initialization' }
OPProjectBrowser >> initializeLayout [

	| bottomLeftButtons leftColumn listsLayout rightColumn |
	bottomLeftButtons := SpBoxLayout newLeftToRight
		                     spacing: 5;
		                     add: #openFromFileButton;
		                     add: #userGuideButton width: 120;
		                     yourself.
	leftColumn := SpBoxLayout newTopToBottom
		              spacing: 5;
		              add: #recentLabel height: self class labelHeight;
		              add: #recentList expand: true fill: true;
		              add: #openRecentButton height: self class buttonHeight;
		              add: bottomLeftButtons height: self class buttonHeight;
		              yourself.
	listsLayout := SpPanedLayout newLeftToRight
		               positionOfSlider: 0.45;
		               add: #pluginsList;
		               add: #templatesList;
		               yourself.
	rightColumn := SpBoxLayout newTopToBottom
		               spacing: 5;
		               add: #quickStartLabel height: self class labelHeight;
		               add: listsLayout expand: true fill: true;
		               add: #projectNameInput height: self class buttonHeight;
		               add: #createProjectButton height: self class buttonHeight;
		               yourself.
	self layout: (SpPanedLayout newLeftToRight
			 positionOfSlider: 0.45;
			 add: leftColumn;
			 add: rightColumn;
			 yourself)
]

{ #category : 'initialization' }
OPProjectBrowser >> initializePresenters [

	recentLabel := self newLabel label: 'Recent Projects'.
	recentList := self newList.
	openRecentButton := self newButton
		                    label: 'Open Selected Recent';
		                    enabled: false;
		                    yourself.
	openFromFileButton := self newButton
		                      label: 'Open Project from File...';
		                      yourself.
	userGuideButton := self newButton
		                   icon: (self iconNamed: #smallHelp);
		                   label: 'User Guide';
		                   action: [ self openUserGuide ];
		                   yourself.
	quickStartLabel := self newLabel label: 'Quick Start'.
	pluginsList := self newIconizedTable.
	templatesList := self newIconizedTable.
	projectNameInput := self newTextInput text: 'New Project'.
	createProjectButton := self newButton label: 'Create Project'.
	self initializeLayout
]

{ #category : 'initialization' }
OPProjectBrowser >> initializeWindow: aWindow [

	super initializeWindow: aWindow.
	OPDiagramTheme announcer unsubscribe: self.
	OPDiagramTheme announcer weak when: OPThemeChanged send: #refreshTheme to: self.
	aWindow
		windowIcon: OPCoreIcons openponkIcon;
		title: 'OpenPonk Project Browser';
		initialExtent: 900 @ 450;
		whenClosedDo: [ OPDiagramTheme announcer unsubscribe: self ]
]

{ #category : 'private' }
OPProjectBrowser >> newIconizedTable [

	^ self newTable
		  hideColumnHeaders;
		  yourself
]

{ #category : 'accessing - spec' }
OPProjectBrowser >> openFromFileButton [
	^ openFromFileButton
]

{ #category : 'project handling' }
OPProjectBrowser >> openProject: project [
	| workbench |
	project saveInImage.
	workbench := project open.
	self withWindowDo: [ :activeWindow | activeWindow close ].
	^ workbench
]

{ #category : 'initialization' }
OPProjectBrowser >> openProjectFromFile [

	^ OPProjectController fromFileInApplication: self application do: [ :aProject | self openProject: aProject ]
]

{ #category : 'project handling' }
OPProjectBrowser >> openProjectFromFile: aFile [

	^ self openProject: (OPProjectController fromFile: aFile)
]

{ #category : 'accessing - spec' }
OPProjectBrowser >> openRecentButton [
	^ openRecentButton
]

{ #category : 'actions' }
OPProjectBrowser >> openUserGuide [

	^ OPUserGuidePresenter open
]

{ #category : 'accessing' }
OPProjectBrowser >> pluginRegistry [
	^ pluginRegistry
]

{ #category : 'accessing - spec' }
OPProjectBrowser >> pluginsList [
	"Answers the list presenter holding registered notation plugins."

	^ pluginsList
]

{ #category : 'private' }
OPProjectBrowser >> projectLabelFor: aProject [
	"Answers a formatted string label representing the project and its storage state."
	^ String streamContents: [ :labelStream |
		labelStream << aProject name asString.
		aProject storageFile
			ifNotNil: [ :file | labelStream << ' [' << file basename << ']' ]
			ifNil: [ labelStream << ' [in image - unsaved]' ] ]
]

{ #category : 'initialization' }
OPProjectBrowser >> projectMenu: aMenuPresenter for: aProject [

	aProject ifNil: [ ^ aMenuPresenter ].
	aMenuPresenter addItem: [ :item | 
		item
			name: 'Remove';
			action: [ 
				aProject removeFromImage.
				self updateRecentList ] ].
	^ aMenuPresenter
]

{ #category : 'accessing' }
OPProjectBrowser >> projectName [

	| text |
	text := projectNameInput text.
	(text beginsWith: 'Empty ') ifTrue: [ ^ text allButFirst: 6 ].
	^ text
]

{ #category : 'accessing - spec' }
OPProjectBrowser >> projectNameInput [
	^ projectNameInput
]

{ #category : 'accessing - spec' }
OPProjectBrowser >> quickStartLabel [
	^ quickStartLabel
]

{ #category : 'accessing - spec' }
OPProjectBrowser >> recentLabel [
	^ recentLabel
]

{ #category : 'accessing - spec' }
OPProjectBrowser >> recentList [
	^ recentList
]

{ #category : 'updating' }
OPProjectBrowser >> refreshTheme [

	self withWindowDo: [ :window | window windowIcon: OPCoreIcons openponkIcon ].
	userGuideButton icon: (self iconNamed: #smallHelp).
	pluginsList refresh.
	templatesList refresh
]

{ #category : 'accessing - model' }
OPProjectBrowser >> setModelBeforeInitialization: aPluginRegistry [
	super setModelBeforeInitialization: aPluginRegistry.
	pluginRegistry := aPluginRegistry
]

{ #category : 'updating' }
OPProjectBrowser >> templateSelected: aTemplate [
	aTemplate ifNil: [ ^ self ].
	projectNameInput text: aTemplate name
]

{ #category : 'accessing - spec' }
OPProjectBrowser >> templatesList [
	"Answers the list presenter holding project templates of the selected plugin."

	^ templatesList
]

{ #category : 'initialization' }
OPProjectBrowser >> updateRecentList [
	^ recentList
		items: OPProjectStorage default projects;
		updateList
]

{ #category : 'updating' }
OPProjectBrowser >> updateTemplatesListFor: aPlugin [
	| templates |
	aPlugin ifNil: [ 
		templatesList items: #(  ).
		^ self ].
	templates := aPlugin projectTemplates.
	templatesList items: templates asOrderedCollection.
	templates ifNotEmpty: [ 
		templatesList selectIndex: 1 ]
]

{ #category : 'accessing - spec' }
OPProjectBrowser >> userGuideButton [

	^ userGuideButton
]
