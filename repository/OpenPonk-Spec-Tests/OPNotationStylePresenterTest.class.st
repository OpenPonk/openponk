"
Verifies the lifecycle and editing behavior of the notation style presenter, ensuring rules are loaded from plugins, modified in the style registry, and restored to built-in defaults.
"
Class {
	#name : 'OPNotationStylePresenterTest',
	#superclass : 'OPAbstractUITest',
	#instVars : [
		'plugin',
		'presenter',
		'window'
	],
	#category : 'OpenPonk-Spec-Tests-Dialogs',
	#package : 'OpenPonk-Spec-Tests',
	#tag : 'Dialogs'
}

{ #category : 'running' }
OPNotationStylePresenterTest >> setUp [
	super setUp.
	OPNotationStyleRegistry resetDefault.
	plugin := OPTestPlugin new.
	presenter := OPNotationStylePresenter new.
	window := nil.
]

{ #category : 'running' }
OPNotationStylePresenterTest >> tearDown [

	window ifNotNil: [ window close ].
	window := nil.
	presenter := nil.
	plugin := nil.
	OPNotationStyleRegistry resetDefault.
	super tearDown
]

{ #category : 'tests' }
OPNotationStylePresenterTest >> testChangeColorUpdatesItemAndRegistry [
	presenter plugin: plugin.
	presenter changeColorForType: 'Kind' to: Color red.
	self assert: (presenter colorForType: 'Kind') equals: Color red.
	self
		assert: ((OPNotationStyleRegistry default rulesForPlugin: plugin)
			at: 'Kind' ifAbsent: [ Dictionary new ])
		equals: (Dictionary new at: #fillColor put: Color red; yourself)
]

{ #category : 'tests' }
OPNotationStylePresenterTest >> testColorIconForReturnsValidForm [

	| icon |
	icon := presenter colorIconFor: Color paleGreen.
	self assert: icon class identicalTo: Form.
	self assert: icon extent equals: 14 @ 14
]

{ #category : 'tests' }
OPNotationStylePresenterTest >> testDarkCanvasModeAddsLiveCanvasPreviewColumnWhileKeepingCanonicalFillColor [

	| kindItem previewIcon previewColor |
	OPDiagramTheme use: OPDiagramTheme light during: [
			presenter := OPNotationStylePresenter new.
			presenter plugin: plugin.
			self assert: presenter treeTable columns size equals: 3 ].

	OPDiagramTheme use: OPDiagramTheme dark during: [
			window := OPNotationStylePresenter openForPlugin: plugin.
			presenter := window presenter.
			self assert: presenter treeTable columns size equals: 4.
			kindItem := presenter itemForType: 'Kind'.
			self assert: kindItem color equals: Color paleGreen.
			previewIcon := presenter treeTable columns third evaluation value: kindItem.
			self assert: previewIcon class identicalTo: Form.
			previewColor := previewIcon colorAt: 7 @ 7.
			self assert: previewColor asHexString equals: (OPDiagramTheme dark adaptFillColor: Color paleGreen) asHexString ].

	OPDiagramTheme use: OPDiagramTheme light during: [
			OPDiagramTheme announceThemeChanged.
			self assert: presenter treeTable columns size equals: 3 ]
]

{ #category : 'tests' }
OPNotationStylePresenterTest >> testDefaultsFallbackRulesAndButtonsWithoutSelection [

	| freshItem nilWindow borderOnlyItem kindItem |
	freshItem := OPNotationStyleItem new.
	self deny: freshItem isOverridden description: 'Fresh style item must default isOverridden to false'.
	self assert: presenter plugin identicalTo: nil.
	self assert: (presenter itemForType: 'Missing') identicalTo: nil.

	nilWindow := SpWindowPresenter new.
	presenter initializeWindow: nilWindow.
	self assert: nilWindow title equals: 'Notation Style Settings'.

	presenter plugin: plugin.
	self assert: presenter plugin identicalTo: plugin.

	OPNotationStyleRegistry default
		atPlugin: plugin
		type: 'CustomBorderOnly'
		set: #borderColor
		to: Color black.
	presenter loadItems.
	borderOnlyItem := presenter itemForType: 'CustomBorderOnly'.
	self assert: borderOnlyItem defaultColor equals: Color white.
	self assert: borderOnlyItem color equals: Color white.
	self deny: borderOnlyItem isOverridden description: 'Rule without fillColor must not mark fillColor as overridden'.

	kindItem := presenter itemForType: 'Kind'.
	presenter changeColorForType: 'Kind' to: Color red.
	presenter treeTable selectItem: kindItem.
	(presenter instVarNamed: #resetButton) click.
	self assert: (presenter colorForType: 'Kind') equals: Color paleGreen.

	presenter treeTable unselectAll.
	(presenter instVarNamed: #changeColorButton) click.
	self assert: (presenter colorForType: 'Kind') equals: Color paleGreen
]

{ #category : 'tests' }
OPNotationStylePresenterTest >> testItemsLoadedFromPlugin [

	presenter plugin: plugin.
	self denyEmpty: presenter items.
	self assertCollection: (presenter items collect: #typeName) includesAll: #( 'Kind' )
]

{ #category : 'tests' }
OPNotationStylePresenterTest >> testKindHasDefaultFillColor [
	presenter plugin: plugin.
	self assert: (presenter colorForType: 'Kind') equals: Color paleGreen
]

{ #category : 'tests' }
OPNotationStylePresenterTest >> testResetTypeRestoresDefaultColor [
	presenter plugin: plugin.
	presenter changeColorForType: 'Kind' to: Color red.
	presenter resetType: 'Kind'.
	self assert: (presenter colorForType: 'Kind') equals: Color paleGreen
]

{ #category : 'tests' }
OPNotationStylePresenterTest >> testSettingNilPluginClearsItemsAndTreeTable [

	presenter plugin: plugin.
	self denyEmpty: presenter items.
	self denyEmpty: presenter treeTable roots.

	presenter plugin: nil.
	self assertEmpty: presenter items.
	self assertEmpty: presenter treeTable roots
]

{ #category : 'tests' }
OPNotationStylePresenterTest >> testThemeSubscriptionOnInitializeWindowIsWeak [

	| unopenedWindow subscriptions subscription |
	[
		unopenedWindow := SpWindowPresenter new.
		presenter initializeWindow: unopenedWindow.
		subscriptions := OPDiagramTheme announcer subscriptions subscriptions select: [ :each | each subscriber == presenter ].
		self assert: subscriptions size equals: 1.
		subscription := subscriptions anyOne.
		self assert: subscription class identicalTo: WeakAnnouncementSubscription.
		self assert: subscription announcementClass identicalTo: OPThemeChanged.
		self assert: subscription subscriber identicalTo: presenter.
		self assert: subscription action class identicalTo: WeakMessageSend.
		self assert: subscription action receiver identicalTo: presenter.
		self assert: subscription action selector equals: #refreshTheme ] ensure: [ OPDiagramTheme announcer unsubscribe: presenter ]
]

{ #category : 'tests' }
OPNotationStylePresenterTest >> testWindowOpeningSelectionResetAndResetAll [

	| kindItem |
	window := OPNotationStylePresenter openForPlugin: plugin.
	presenter := window presenter.
	self assert: window title equals: plugin name , ' - Notation Style Settings'.
	kindItem := presenter itemForType: 'Kind'.
	self assert: kindItem class identicalTo: OPNotationStyleItem.
	self assert: kindItem typeName equals: 'Kind'.
	self assert: kindItem property equals: #fillColor.
	self assert: kindItem defaultColor equals: Color paleGreen.
	self deny: kindItem isOverridden description: 'Kind should not be marked overridden initially'.

	presenter changeColorForType: 'Kind' to: Color red.
	self assert: kindItem isOverridden description: 'Kind should be marked overridden after custom color change'.
	self assert: kindItem color equals: Color red.

	presenter treeTable selectItem: kindItem.
	self assert: presenter selectedItem identicalTo: kindItem.
	presenter resetSelectedType.
	self deny: kindItem isOverridden description: 'Kind should no longer be marked overridden after resetSelectedType'.
	self assert: (presenter colorForType: 'Kind') equals: Color paleGreen.

	presenter changeColorForType: 'Kind' to: Color blue.
	self assert: (presenter colorForType: 'Kind') equals: Color blue.
	presenter resetAll.
	self assert: (presenter colorForType: 'Kind') equals: Color paleGreen.
	self assertEmpty: (OPNotationStyleRegistry default rulesForPlugin: plugin)
]
