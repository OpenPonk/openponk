"
Dispatches allowlisted openponk:// action and template URIs as well as external web links triggered from the interactive user guide. Rejects unrecognized URIs without evaluating arbitrary Smalltalk code.
"
Class {
	#name : 'OPGuideActionDispatcher',
	#superclass : 'Object',
	#instVars : [
		'pluginRegistry'
	],
	#category : 'OpenPonk-Spec-Guide',
	#package : 'OpenPonk-Spec',
	#tag : 'Guide'
}

{ #category : 'instance creation' }
OPGuideActionDispatcher class >> forPluginRegistry: aPluginRegistry [

	^ self new
		  pluginRegistry: aPluginRegistry;
		  yourself
]

{ #category : 'actions' }
OPGuideActionDispatcher class >> switchToUIThemeClass: aThemeClass [

	PolymorphSystemSettings uiThemeClass = aThemeClass ifTrue: [ ^ self ].
	Cursor wait showWhile: [
			OPApplication current informUser: 'Switching theme...' during: [ :job |
					self currentWorld doOneCycleNow.
					PolymorphSystemSettings uiThemeClass: aThemeClass ] ]
]

{ #category : 'private' }
OPGuideActionDispatcher >> executeActionNamed: anActionName argument: anArgument [

	anActionName = 'settings' ifTrue: [
			self openSettingsGroup: anArgument.
			^ true ].
	anActionName = 'theme' ifTrue: [ ^ self switchToThemeNamed: anArgument ].
	anActionName = 'notation-styles' ifTrue: [ ^ self openNotationStylesForPluginNamed: anArgument ].
	^ false
]

{ #category : 'private' }
OPGuideActionDispatcher >> executeActionSegments: aSegmentCollection [

	aSegmentCollection ifEmpty: [ ^ false ].
	aSegmentCollection size = 1 ifTrue: [ ^ self executeSingleActionNamed: aSegmentCollection first ].
	aSegmentCollection size = 2 ifTrue: [ ^ self executeActionNamed: aSegmentCollection first argument: aSegmentCollection second ].
	^ false
]

{ #category : 'private' }
OPGuideActionDispatcher >> executeSingleActionNamed: anActionName [

	anActionName = 'zoomer' ifTrue: [
			OPZoomer open.
			^ true ].
	anActionName = 'settings' ifTrue: [
			self openSettingsGroup: nil.
			^ true ].
	anActionName = 'ontouml-styles' ifTrue: [ ^ self openNotationStylesForPluginNamed: 'OntoUMLPlugin' ].
	anActionName = 'new-project' ifTrue: [
			OPProjectBrowser open.
			^ true ].
	^ false
]

{ #category : 'private' }
OPGuideActionDispatcher >> executeTemplateSegments: aSegmentCollection [

	| pluginName templateName plugin template |
	aSegmentCollection size = 2 ifFalse: [ ^ false ].
	pluginName := aSegmentCollection first urlDecoded.
	templateName := aSegmentCollection second urlDecoded.
	plugin := pluginRegistry plugins detect: [ :each | each class name asString = pluginName ] ifNone: [ ^ false ].
	template := plugin projectTemplates detect: [ :each | each name = templateName ] ifNone: [ ^ false ].
	self openTemplate: template.
	^ true
]

{ #category : 'dispatching' }
OPGuideActionDispatcher >> executeUriString: aUriString [

	| trimmed segments |
	(aUriString beginsWith: 'openponk://') ifFalse: [ ^ false ].
	trimmed := aUriString allButFirst: 'openponk://' size.
	[ trimmed endsWith: '/' ] whileTrue: [ trimmed := trimmed allButLast ].
	trimmed ifEmpty: [ ^ false ].
	segments := trimmed splitOn: $/.
	segments first = 'action' ifTrue: [ ^ self executeActionSegments: segments allButFirst ].
	segments first = 'template' ifTrue: [ ^ self executeTemplateSegments: segments allButFirst ].
	^ false
]

{ #category : 'initialization' }
OPGuideActionDispatcher >> initialize [

	super initialize.
	pluginRegistry := OPPluginRegistry default
]

{ #category : 'dispatching' }
OPGuideActionDispatcher >> openExternalUrl: aUrlString [

	((aUrlString beginsWith: 'https://') or: [ aUrlString beginsWith: 'http://' ]) ifFalse: [ ^ false ].
	WebBrowser openOn: aUrlString.
	^ true
]

{ #category : 'private' }
OPGuideActionDispatcher >> openNotationStylesForPluginNamed: aPluginClassName [

	| plugin |
	plugin := pluginRegistry plugins detect: [ :each | each class name asString = aPluginClassName ] ifNone: [ ^ false ].
	OPNotationStylePresenter openForPlugin: plugin.
	^ true
]

{ #category : 'private' }
OPGuideActionDispatcher >> openSettingsGroup: aGroupNameOrNil [

	| settingsBrowser |
	settingsBrowser := StSettingsBrowser newApplication: StPharoApplication current.
	settingsBrowser open.
	settingsBrowser select: #openponk.
	aGroupNameOrNil ifNotNil: [ :groupName |
			settingsBrowser selectPath: {
					#openponk.
					groupName asSymbol } ]
]

{ #category : 'private' }
OPGuideActionDispatcher >> openTemplate: aProjectTemplate [

	| model project workbench |
	model := aProjectTemplate createModel.
	model name ifNil: [ model name: aProjectTemplate name ].
	project := OPProject named: aProjectTemplate name.
	project addModel: model.
	project saveInImage.
	workbench := project open.
	aProjectTemplate isExample ifTrue: [ workbench showAllElementsInAllDiagrams ].
	^ workbench
]

{ #category : 'accessing' }
OPGuideActionDispatcher >> pluginRegistry: aPluginRegistry [

	pluginRegistry := aPluginRegistry
]

{ #category : 'private' }
OPGuideActionDispatcher >> switchToThemeNamed: aThemeName [

	aThemeName = 'light' ifTrue: [
			self class switchToUIThemeClass: PharoLightTheme.
			^ true ].
	aThemeName = 'dark' ifTrue: [
			self class switchToUIThemeClass: PharoDarkTheme.
			^ true ].
	^ false
]
