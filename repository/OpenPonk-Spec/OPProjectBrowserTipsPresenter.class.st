"
Compact interactive tip bar embedded in the project browser, cycling through short usage tips with a contextual action button that adapts to the active UI theme.
"
Class {
	#name : 'OPProjectBrowserTipsPresenter',
	#superclass : 'SpPresenter',
	#instVars : [
		'tips',
		'currentIndex',
		'titleLabel',
		'tipTextLabel',
		'actionButton',
		'previousButton',
		'nextButton'
	],
	#category : 'OpenPonk-Spec-Windows',
	#package : 'OpenPonk-Spec',
	#tag : 'Windows'
}

{ #category : 'accessing' }
OPProjectBrowserTipsPresenter class >> defaultTips [

	^ {
		  self themeToggleTip.
		  (OPProjectBrowserTip
			   text: 'Adjust display scaling if text or icons look too small or blurry.'
			   actionLabel: 'Display Scaling Tool...'
			   action: [ OPZoomer open ]).
		  (OPProjectBrowserTip
			   text: 'Press F1 inside any project window to open the User Guide for that notation.'
			   actionLabel: 'Open User Guide'
			   action: [ OPUserGuidePresenter open ]).
		  (self
			   guideTipText: 'Save projects as .opp files (Ctrl+S) to share or back up work outside the app.'
			   actionLabel: 'Saving Guide'
			   topicId: 'saving-and-exporting').
		  (self
			   guideTipText: 'Press Delete to remove from the model, or Ctrl+H to hide only from the diagram.'
			   actionLabel: 'Read More'
			   topicId: 'projects-models-diagrams').
		  (self
			   guideTipText: 'Right-drag to pan, scroll to zoom, and hold Alt while dragging to bypass snapping.'
			   actionLabel: 'Shortcuts'
			   topicId: 'shortcuts').
		  (OPProjectBrowserTip
			   text: 'Customize canvas theme, drag snapping, and validation rules in OpenPonk Settings.'
			   actionLabel: 'Open Settings...'
			   action: [ OPGuideActionDispatcher new executeUriString: 'openponk://action/settings' ]) }
]

{ #category : 'accessing' }
OPProjectBrowserTipsPresenter class >> guideTipText: aTipText actionLabel: aLabelString topicId: aTopicId [

	^ OPProjectBrowserTip text: aTipText actionLabel: aLabelString action: [ OPUserGuidePresenter openTopicId: aTopicId ]
]

{ #category : 'accessing' }
OPProjectBrowserTipsPresenter class >> themeToggleTip [

	^ OPProjectBrowserTip
		  text: 'Switch OpenPonk between Light and Dark theme anytime.'
		  actionLabel: [
				  (OPDiagramTheme isDarkUITheme: OPIconThemeAdapter currentUITheme)
					  ifTrue: [ 'Switch to Light Theme' ]
					  ifFalse: [ 'Switch to Dark Theme' ] ]
		  action: [
				  OPGuideActionDispatcher switchToUIThemeClass: ((OPDiagramTheme isDarkUITheme: OPIconThemeAdapter currentUITheme)
						   ifTrue: [ PharoLightTheme ]
						   ifFalse: [ PharoDarkTheme ]) ]
]

{ #category : 'accessing - spec' }
OPProjectBrowserTipsPresenter >> actionButton [

	^ actionButton
]

{ #category : 'private' }
OPProjectBrowserTipsPresenter >> configureTipBarWidget: aWidget [

	aWidget
		borderWidth: 2;
		borderColor: self tipBarBorderColor;
		color: self tipBarBackgroundColor;
		layoutInset: 8 @ 5;
		vResizing: #rigid;
		minHeight: self class buttonHeight + 12;
		height: self class buttonHeight + 12.
	titleLabel withAdapterDo: [ :anAdapter | anAdapter widget ifNotNil: [ :labelMorph | labelMorph hResizing: #shrinkWrap ] ]
]

{ #category : 'accessing' }
OPProjectBrowserTipsPresenter >> currentIndex [

	^ currentIndex
]

{ #category : 'accessing' }
OPProjectBrowserTipsPresenter >> currentTip [

	^ tips at: currentIndex
]

{ #category : 'layout' }
OPProjectBrowserTipsPresenter >> defaultLayout [

	^ SpBoxLayout newLeftToRight
		  spacing: 6;
		  vAlignCenter;
		  add: titleLabel width: self titleLabelWidth;
		  add: tipTextLabel expand: true fill: true;
		  add: actionButton width: (self widthForButtonLabel: self currentTip actionLabel);
		  add: previousButton width: 26;
		  add: nextButton width: 26;
		  yourself
]

{ #category : 'actions' }
OPProjectBrowserTipsPresenter >> executeCurrentTipAction [

	^ self currentTip executeAction
]

{ #category : 'initialization' }
OPProjectBrowserTipsPresenter >> initializePresenters [

	super initializePresenters.
	(tips isNil or: [ tips isEmpty ]) ifTrue: [ tips := self class defaultTips ].
	currentIndex := 1.
	titleLabel := self newLabel.
	tipTextLabel := self newLabel.
	actionButton := self newButton
		                action: [ self executeCurrentTipAction ];
		                yourself.
	previousButton := self newButton
		                  icon: (self iconNamed: #back);
		                  help: 'Previous tip';
		                  action: [ self showPreviousTip ];
		                  yourself.
	nextButton := self newButton
		              icon: (self iconNamed: #forward);
		              help: 'Next tip';
		              action: [ self showNextTip ];
		              yourself.
	self updateTipDisplay.
	self whenBuiltDo: [ :anAdapter | self configureTipBarWidget: anAdapter widget ]
]

{ #category : 'accessing - spec' }
OPProjectBrowserTipsPresenter >> nextButton [

	^ nextButton
]

{ #category : 'accessing - spec' }
OPProjectBrowserTipsPresenter >> previousButton [

	^ previousButton
]

{ #category : 'updating' }
OPProjectBrowserTipsPresenter >> refreshTheme [

	previousButton icon: (self iconNamed: #back).
	nextButton icon: (self iconNamed: #forward).
	self withAdapterDo: [ :anAdapter |
			anAdapter widget ifNotNil: [ :barMorph |
					barMorph
						borderColor: self tipBarBorderColor;
						color: self tipBarBackgroundColor ] ].
	self updateTipDisplay
]

{ #category : 'accessing - model' }
OPProjectBrowserTipsPresenter >> setModelBeforeInitialization: aTipCollection [

	super setModelBeforeInitialization: aTipCollection.
	tips := aTipCollection asArray
]

{ #category : 'actions' }
OPProjectBrowserTipsPresenter >> showNextTip [

	currentIndex := currentIndex \\ tips size + 1.
	self updateTipDisplay
]

{ #category : 'actions' }
OPProjectBrowserTipsPresenter >> showPreviousTip [

	currentIndex := currentIndex > 1
		                ifTrue: [ currentIndex - 1 ]
		                ifFalse: [ tips size ].
	self updateTipDisplay
]

{ #category : 'private' }
OPProjectBrowserTipsPresenter >> tipBarBackgroundColor [

	^ Color fromHexString: ((OPDiagramTheme isDarkUITheme: OPIconThemeAdapter currentUITheme)
			   ifTrue: [ '2E2E2E' ]
			   ifFalse: [ 'C2C2C2' ])
]

{ #category : 'private' }
OPProjectBrowserTipsPresenter >> tipBarBorderColor [

	^ Color fromHexString: ((OPDiagramTheme isDarkUITheme: OPIconThemeAdapter currentUITheme)
			   ifTrue: [ '6E6E6E' ]
			   ifFalse: [ '666666' ])
]

{ #category : 'accessing - spec' }
OPProjectBrowserTipsPresenter >> tipTextLabel [

	^ tipTextLabel
]

{ #category : 'accessing' }
OPProjectBrowserTipsPresenter >> tips [

	^ tips
]

{ #category : 'accessing - spec' }
OPProjectBrowserTipsPresenter >> titleLabel [

	^ titleLabel
]

{ #category : 'private' }
OPProjectBrowserTipsPresenter >> titleLabelWidth [

	| widestCounter |
	widestCounter := 'Tip ({1}/{1}):' format: { tips size }.
	^ (StandardFonts defaultFont widthOfString: widestCounter) + 4
]

{ #category : 'updating' }
OPProjectBrowserTipsPresenter >> updateTipDisplay [

	| activeTip buttonLabel buttonWidth |
	activeTip := self currentTip.
	titleLabel label: ('Tip ({1}/{2}):' format: {
				 currentIndex.
				 tips size }).
	tipTextLabel label: activeTip text.
	buttonLabel := activeTip actionLabel.
	actionButton label: buttonLabel.
	buttonWidth := self widthForButtonLabel: buttonLabel.
	actionButton withAdapterDo: [ :anAdapter |
			anAdapter widget ifNotNil: [ :buttonMorph |
					buttonMorph
						minWidth: buttonWidth;
						width: buttonWidth;
						layoutChanged.
					buttonMorph owner ifNotNil: [ :parentMorph | parentMorph layoutChanged ] ] ]
]

{ #category : 'private' }
OPProjectBrowserTipsPresenter >> widthForButtonLabel: aLabelString [

	^ (StandardFonts defaultFont widthOfString: aLabelString) + 26
]
