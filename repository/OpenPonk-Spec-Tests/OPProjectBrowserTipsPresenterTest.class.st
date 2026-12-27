"
Tests tip cycling, theme-reactive action labels, and contextual action execution in the project browser tip bar.
"
Class {
	#name : 'OPProjectBrowserTipsPresenterTest',
	#superclass : 'OPAbstractUITest',
	#instVars : [
		'presenter',
		'window'
	],
	#category : 'OpenPonk-Spec-Tests-Windows',
	#package : 'OpenPonk-Spec-Tests',
	#tag : 'Windows'
}

{ #category : 'running' }
OPProjectBrowserTipsPresenterTest >> setUp [

	super setUp.
	presenter := OPProjectBrowserTipsPresenter newApplication: SpApplication defaultApplication
]

{ #category : 'running' }
OPProjectBrowserTipsPresenterTest >> tearDown [

	window ifNotNil: [ :activeWindow | activeWindow close ].
	presenter ifNotNil: [ :activePresenter | activePresenter withWindowDo: [ :activeWindow | activeWindow close ] ].
	super tearDown
]

{ #category : 'tests' }
OPProjectBrowserTipsPresenterTest >> testActionButtonExecutesCurrentTipAction [

	| calls customTips customPresenter |
	calls := OrderedCollection new.
	customTips := {
		              (OPProjectBrowserTip text: 'First tip.' actionLabel: 'Run First' action: [ calls add: #first ]).
		              (OPProjectBrowserTip text: 'Second tip.' actionLabel: [ 'Run Second' ] action: [ calls add: #second ]) }.
	customPresenter := OPProjectBrowserTipsPresenter newApplication: SpApplication defaultApplication model: customTips.
	self assert: customPresenter titleLabel label equals: 'Tip (1/2):'.
	self assert: customPresenter tipTextLabel label equals: 'First tip.'.
	self assert: customPresenter actionButton label equals: 'Run First'.

	customPresenter actionButton performAction.
	self assertCollection: calls hasSameElements: #( first ).

	customPresenter nextButton performAction.
	self assert: customPresenter actionButton label equals: 'Run Second'.
	customPresenter actionButton performAction.
	self assert: calls asArray equals: #( first second )
]

{ #category : 'tests' }
OPProjectBrowserTipsPresenterTest >> testDefaultTipActionsDispatchToExpectedTargets [

	| switchedThemes zoomerCalls guideOpens openedTopicIds executedUris dispatcher |
	switchedThemes := OrderedCollection new.
	zoomerCalls := 0.
	guideOpens := 0.
	openedTopicIds := OrderedCollection new.
	executedUris := OrderedCollection new.
	dispatcher := OPGuideActionDispatcher new.
	(dispatcher stub executeUriString: Any) will: [ :uri |
			executedUris add: uri.
			true ].
	(OPGuideActionDispatcher stub switchToUIThemeClass: Any) will: [ :themeClass | switchedThemes add: themeClass ].
	OPGuideActionDispatcher stub new willReturn: dispatcher.
	OPZoomer stub open will: [
			zoomerCalls := zoomerCalls + 1.
			nil ].
	OPUserGuidePresenter stub open will: [
			guideOpens := guideOpens + 1.
			nil ].
	(OPUserGuidePresenter stub openTopicId: Any) will: [ :topicId |
			openedTopicIds add: topicId.
			nil ].
	[
		OPIconThemeAdapter useUITheme: PharoLightTheme new during: [ presenter tips first executeAction ].
		OPIconThemeAdapter useUITheme: PharoDarkTheme new during: [ presenter tips first executeAction ].
		presenter tips allButFirst do: [ :eachTip | eachTip executeAction ].
		self assert: switchedThemes asArray equals: {
				PharoDarkTheme.
				PharoLightTheme }.
		self assert: zoomerCalls equals: 1.
		self assert: guideOpens equals: 1.
		self assertCollection: openedTopicIds hasSameElements: #( 'saving-and-exporting' 'projects-models-diagrams'
		   'shortcuts' ).
		self assertCollection: executedUris hasSameElements: #( 'openponk://action/settings' ) ] ensure: [
			OPGuideActionDispatcher recoverFromGHMutation.
			OPZoomer recoverFromGHMutation.
			OPUserGuidePresenter recoverFromGHMutation ]
]

{ #category : 'tests' }
OPProjectBrowserTipsPresenterTest >> testDefaultTipsCycleForwardAndBackwardWithWrapAround [

	| total firstText secondText lastText |
	total := presenter tips size.
	self assert: total >= 5 description: 'Tip bar must provide a curated set of default tips'.
	self assert: presenter currentIndex equals: 1.
	self assert: presenter titleLabel label equals: ('Tip (1/{1}):' format: { total }).
	firstText := presenter tipTextLabel label.
	self denyEmpty: firstText.

	presenter nextButton performAction.
	self assert: presenter currentIndex equals: 2.
	self assert: presenter titleLabel label equals: ('Tip (2/{1}):' format: { total }).
	secondText := presenter tipTextLabel label.
	self deny: secondText equals: firstText.

	presenter previousButton performAction.
	self assert: presenter currentIndex equals: 1.
	self assert: presenter tipTextLabel label equals: firstText.

	presenter previousButton performAction.
	self assert: presenter currentIndex equals: total.
	self assert: presenter titleLabel label equals: ('Tip ({1}/{1}):' format: { total }).
	lastText := presenter tipTextLabel label.
	self deny: lastText equals: firstText.

	presenter nextButton performAction.
	self assert: presenter currentIndex equals: 1.
	self assert: presenter tipTextLabel label equals: firstText
]

{ #category : 'tests' }
OPProjectBrowserTipsPresenterTest >> testThemeTipLabelAdaptsToActiveUITheme [

	window := presenter asWindow.
	window build.
	OPIconThemeAdapter useUITheme: PharoLightTheme new during: [
			presenter refreshTheme.
			self assert: presenter actionButton label equals: 'Switch to Dark Theme' ].
	OPIconThemeAdapter useUITheme: PharoDarkTheme new during: [
			presenter refreshTheme.
			self assert: presenter actionButton label equals: 'Switch to Light Theme' ]
]

{ #category : 'tests' }
OPProjectBrowserTipsPresenterTest >> testTipBarUsesHighContrastFrameAndAdaptsToThemeChanges [

	| barMorph darkColors lightColors |
	window := presenter open.
	barMorph := presenter adapter widget.

	self assert: barMorph borderWidth equals: 2.

	darkColors := OPIconThemeAdapter useUITheme: PharoDarkTheme new during: [
			              presenter refreshTheme.
			              {
				              barMorph borderColor.
				              barMorph color } ].
	self assert: darkColors first equals: (Color fromHexString: '6E6E6E').
	self assert: darkColors second equals: (Color fromHexString: '2E2E2E').
	self deny: darkColors second equals: PharoDarkTheme new windowColor.
	self deny: darkColors first equals: PharoDarkTheme new borderColor.

	lightColors := OPIconThemeAdapter useUITheme: PharoLightTheme new during: [
			               presenter refreshTheme.
			               {
				               barMorph borderColor.
				               barMorph color } ].
	self assert: lightColors first equals: (Color fromHexString: '666666').
	self assert: lightColors second equals: (Color fromHexString: 'C2C2C2').
	self deny: lightColors second equals: PharoLightTheme new windowColor.
	self deny: lightColors first equals: darkColors first.
	self deny: lightColors second equals: darkColors second
]
