"
Unit tests for allowlisted openponk:// action and template URI dispatching and external URL handling.
"
Class {
	#name : 'OPGuideActionDispatcherTest',
	#superclass : 'TestCase',
	#instVars : [
		'registry',
		'dispatcher'
	],
	#category : 'OpenPonk-Spec-Tests-Guide',
	#package : 'OpenPonk-Spec-Tests',
	#tag : 'Guide'
}

{ #category : 'running' }
OPGuideActionDispatcherTest >> setUp [

	super setUp.
	registry := OPPluginRegistry new.
	registry add: OPTestPlugin new.
	dispatcher := OPGuideActionDispatcher forPluginRegistry: registry
]

{ #category : 'tests' }
OPGuideActionDispatcherTest >> testExecutesNotationStylesWhenPluginLoadedAndRejectsMissingPlugin [

	(OPNotationStylePresenter stub openForPlugin: Any) willReturn: nil.
	[
		self
			assert: (dispatcher executeUriString: 'openponk://action/notation-styles/OPTestPlugin')
			description: 'Loaded plugin style editor action should be handled'.
		OPNotationStylePresenter should receive openForPlugin: registry plugins first.
		self
			deny: (dispatcher executeUriString: 'openponk://action/ontouml-styles')
			description: 'OntoUML style editor action must return false when OntoUMLPlugin is not in registry' ] ensure: [
		OPNotationStylePresenter recoverFromGHMutation ]
]

{ #category : 'tests' }
OPGuideActionDispatcherTest >> testExecutesSettingsAndSettingsGroupActions [

	| mockBrowser |
	mockBrowser := Mock new.
	mockBrowser stub open willReturn: mockBrowser.
	mockBrowser stub select: Any.
	mockBrowser stub selectPath: Any.
	(StSettingsBrowser stub newApplication: Any) willReturn: mockBrowser.
	[
		self assert: (dispatcher executeUriString: 'openponk://action/settings') description: 'Root settings action should be handled'.
		mockBrowser should receive select: #openponk.

		self
			assert: (dispatcher executeUriString: 'openponk://action/settings/bpmnValidations')
			description: 'Subgroup settings action should be handled'.
		mockBrowser should receive selectPath: #( openponk bpmnValidations ) ] ensure: [ StSettingsBrowser recoverFromGHMutation ]
]

{ #category : 'tests' }
OPGuideActionDispatcherTest >> testExecutesTemplateActionWithUrlDecodedNameAndShowsExampleElements [

	| exampleTemplate plugin mockWorkbench openedProjects |
	plugin := registry plugins first.
	exampleTemplate := OPProjectTemplate
		                   named: 'Sample Demo Model'
		                   icon: plugin icon
		                   modelFactory: [ OPTestContainerModel new ]
		                   isExample: true.
	plugin stub exampleProjectTemplates willReturn: { exampleTemplate }.
	mockWorkbench := Mock new.
	mockWorkbench stub showAllElementsInAllDiagrams willReturn: nil.
	openedProjects := OrderedCollection new.
	(OPWorkbench stub openProject: Any) will: [ :project |
			openedProjects add: project.
			mockWorkbench ].
	[
		self
			assert: (dispatcher executeUriString: 'openponk://template/OPTestPlugin/Sample%20Demo%20Model')
			description: 'Matching template URI should open example project'.
		self assert: openedProjects size equals: 1.
		self assert: openedProjects first name equals: 'Sample Demo Model'.
		self denyEmpty: openedProjects first models.
		mockWorkbench should receive showAllElementsInAllDiagrams.

		self
			deny: (dispatcher executeUriString: 'openponk://template/OPTestPlugin/Unknown%20Template')
			description: 'Unknown template must return false'.
		self
			deny: (dispatcher executeUriString: 'openponk://template/MissingPlugin/Sample%20Demo%20Model')
			description: 'Missing plugin must return false' ] ensure: [
			OPWorkbench recoverFromGHMutation.
			openedProjects do: [ :eachProject | OPProjectStorage default ensureRemove: eachProject ] ]
]

{ #category : 'tests' }
OPGuideActionDispatcherTest >> testExecutesThemeSwitchActions [

	| observedJobTitles |
	observedJobTitles := OrderedCollection new.
	(PolymorphSystemSettings stub uiThemeClass: Any) will: [ :themeClass |
		Job current ifNotNil: [ :activeJob | observedJobTitles add: activeJob title ] ].
	[
		PolymorphSystemSettings stub uiThemeClass willReturn: PharoDarkTheme.
		self assert: (dispatcher executeUriString: 'openponk://action/theme/light') description: 'Light theme action should be handled'.
		PolymorphSystemSettings should receive uiThemeClass: PharoLightTheme.

		PolymorphSystemSettings stub uiThemeClass willReturn: PharoLightTheme.
		self assert: (dispatcher executeUriString: 'openponk://action/theme/dark') description: 'Dark theme action should be handled'.
		PolymorphSystemSettings should receive uiThemeClass: PharoDarkTheme.

		self assert: observedJobTitles asArray equals: #( 'Switching theme...' 'Switching theme...' ).

		observedJobTitles removeAll.
		self
			assert: (dispatcher executeUriString: 'openponk://action/theme/light')
			description: 'Already-active light theme should still be recognized'.
		self assertEmpty: observedJobTitles ] ensure: [ PolymorphSystemSettings recoverFromGHMutation ]
]

{ #category : 'tests' }
OPGuideActionDispatcherTest >> testExecutesZoomerAndNewProjectActions [

	OPZoomer stub open willReturn: nil.
	OPProjectBrowser stub open willReturn: nil.
	[
		self assert: (dispatcher executeUriString: 'openponk://action/zoomer') description: 'Zoomer action URI should be handled'.
		self
			assert: (dispatcher executeUriString: 'openponk://action/new-project')
			description: 'New project action URI should be handled'.
		OPZoomer should receive open.
		OPProjectBrowser should receive open ] ensure: [
			OPZoomer recoverFromGHMutation.
			OPProjectBrowser recoverFromGHMutation ]
]

{ #category : 'tests' }
OPGuideActionDispatcherTest >> testHandlesTrailingSlashAndRejectsMalformedArity [

	OPZoomer stub open willReturn: nil.
	[
		self
			assert: (dispatcher executeUriString: 'openponk://action/zoomer/')
			description: 'Trailing slash on valid action URI should be stripped and dispatched'.
		OPZoomer should receive open.
		self deny: (dispatcher executeUriString: 'openponk://action') description: 'Empty action path must be rejected'.
		self
			deny: (dispatcher executeUriString: 'openponk://action/settings/group/extra')
			description: 'Overlong action path must be rejected'.
		self
			deny: (dispatcher executeUriString: 'openponk://template/OPTestPlugin')
			description: 'Template URI without template name must be rejected' ] ensure: [ OPZoomer recoverFromGHMutation ]
]

{ #category : 'tests' }
OPGuideActionDispatcherTest >> testOpenTemplateAssignsTemplateNameWhenModelNameIsNil [

	| emptyTemplate plugin mockWorkbench openedProjects unnamedModel assignedName |
	plugin := registry plugins first.
	unnamedModel := OPTestContainerModel new.
	assignedName := nil.
	unnamedModel stub name willReturn: nil.
	(unnamedModel stub name: Any) will: [ :newName | assignedName := newName ].
	emptyTemplate := OPProjectTemplate
		                 named: 'Empty Test Diagram'
		                 icon: plugin icon
		                 modelFactory: [ unnamedModel ]
		                 isExample: false.
	plugin stub defaultProjectTemplates willReturn: { emptyTemplate }.
	mockWorkbench := Mock new.
	openedProjects := OrderedCollection new.
	(OPWorkbench stub openProject: Any) will: [ :project |
			openedProjects add: project.
			mockWorkbench ].
	[
		self
			assert: (dispatcher executeUriString: 'openponk://template/OPTestPlugin/Empty%20Test%20Diagram')
			description: 'Empty template URI should open project'.
		self assert: openedProjects size equals: 1.
		self assert: assignedName equals: 'Empty Test Diagram' ] ensure: [
			OPWorkbench recoverFromGHMutation.
			openedProjects do: [ :eachProject | OPProjectStorage default ensureRemove: eachProject ] ]
]

{ #category : 'tests' }
OPGuideActionDispatcherTest >> testRejectsUnknownOrUnsafeUrisAndOpensExternalWebUrls [

	(WebBrowser stub openOn: Any) willReturn: nil.
	[
		self deny: (dispatcher executeUriString: 'openponk://eval/1+1') description: 'Arbitrary eval scheme must be rejected'.
		self deny: (dispatcher executeUriString: 'openponk://action/unknown') description: 'Unknown action must be rejected'.
		self deny: (dispatcher executeUriString: 'openponk://action/theme/invalid') description: 'Unknown theme must be rejected'.
		self deny: (dispatcher executeUriString: 'openponk://') description: 'Empty action URI must be rejected'.
		self
			deny: (dispatcher executeUriString: 'javascript:alert(1)')
			description: 'Non-openponk URI must be rejected by executeUriString:'.

		self assert: (dispatcher openExternalUrl: 'https://openponk.org/docs/user/') description: 'HTTPS external URL should be opened'.
		WebBrowser should receive openOn: 'https://openponk.org/docs/user/'.
		self deny: (dispatcher openExternalUrl: 'file:///etc/passwd') description: 'Non-HTTP external URL must be rejected' ] ensure: [
		WebBrowser recoverFromGHMutation ]
]
