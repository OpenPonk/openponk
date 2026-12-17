"
Unit tests for user guide Microdown rich-text composition, link routing, table cell composition, safe inline code styling, and relative image loading.
"
Class {
	#name : 'OPGuideRichTextComposerTest',
	#superclass : 'TestCase',
	#instVars : [
		'memoryRoot',
		'composer',
		'navigatedPaths',
		'dispatcher'
	],
	#category : 'OpenPonk-Spec-Tests-Guide',
	#package : 'OpenPonk-Spec-Tests',
	#tag : 'Guide'
}

{ #category : 'running' }
OPGuideRichTextComposerTest >> attributesAtSubstring: aSubstring in: aText [

	| startIndex |
	startIndex := aText asString findString: aSubstring.
	self assert: startIndex > 0 description: 'Expected substring to appear in composed rich text'.
	^ aText attributesAt: startIndex
]

{ #category : 'private' }
OPGuideRichTextComposerTest >> firstImageExtentInMarkdown: aMarkdownString [

	| composed anchors |
	composed := composer asRichText: aMarkdownString.
	anchors := composed runs values flattened select: [ :each | each isKindOf: TextAnchor ].
	self assert: anchors size equals: 1.
	^ anchors first anchoredMorph extent
]

{ #category : 'running' }
OPGuideRichTextComposerTest >> setUp [

	super setUp.
	memoryRoot := FileSystem memory root / 'user-guide'.
	(memoryRoot / 'images') ensureCreateDirectory.
	navigatedPaths := OrderedCollection new.
	dispatcher := Mock new.
	(dispatcher stub executeUriString: Any) willReturn: true.
	(dispatcher stub openExternalUrl: Any) willReturn: true.
	composer := OPGuideRichTextComposer new
		            docsRoot: memoryRoot;
		            currentDirectory: memoryRoot;
		            actionDispatcher: dispatcher;
		            navigationBlock: [ :relativePath | navigatedPaths add: relativePath ];
		            yourself
]

{ #category : 'tests' }
OPGuideRichTextComposerTest >> testComposesActionRelativeAndExternalLinksWithStylingAndSingleAction [

	| composed actionAttrs relativeAttrs externalAttrs |
	composed := composer asRichText:
		            'Open [Zoom](openponk://action/zoomer), read [Next](getting-started.md), or visit [Docs](https://openponk.org/docs/user/).'.

	actionAttrs := self attributesAtSubstring: 'Zoom' in: composed.
	self assert: (actionAttrs count: [ :each | each isKindOf: TextAction ]) equals: 1.
	self assert: (actionAttrs includes: TextEmphasis underlined) description: 'Guide links should be underlined'.
	self
		assert: (actionAttrs anySatisfy: [ :each | (each isKindOf: TextColor) and: [ each color = Smalltalk ui theme urlColor ] ])
		description: 'Guide links should use the active UI theme urlColor'.
	(actionAttrs detect: [ :each | each isKindOf: TextAction ]) actOnClickBlock value.
	dispatcher should receive executeUriString: 'openponk://action/zoomer'.

	relativeAttrs := self attributesAtSubstring: 'Next' in: composed.
	self assert: (relativeAttrs count: [ :each | each isKindOf: TextAction ]) equals: 1.
	(relativeAttrs detect: [ :each | each isKindOf: TextAction ]) actOnClickBlock value.
	self assert: navigatedPaths asArray equals: #( 'getting-started.md' ).

	externalAttrs := self attributesAtSubstring: 'Docs' in: composed.
	self assert: (externalAttrs count: [ :each | each isKindOf: TextAction ]) equals: 1.
	(externalAttrs detect: [ :each | each isKindOf: TextAction ]) actOnClickBlock value.
	dispatcher should receive openExternalUrl: 'https://openponk.org/docs/user/'
]

{ #category : 'tests' }
OPGuideRichTextComposerTest >> testInlineCodeUsesCodeFontWithoutSmalltalkBrowserLink [

	| composed codeAttrs |
	composed := composer asRichText: 'Use `Object` and `Ctrl+S` in the editor.'.
	codeAttrs := self attributesAtSubstring: 'Object' in: composed.

	self
		assert: (codeAttrs noneSatisfy: [ :each | each isKindOf: TextAction ])
		description: 'Inline code in user guide must not attach Smalltalk class-browser TextActions'.
	self
		assert: (codeAttrs anySatisfy: [ :each | each isKindOf: TextFontReference ])
		description: 'Inline code should apply a monospace font reference'.
	self
		assert: (codeAttrs anySatisfy: [ :each | each isKindOf: TextBackgroundColor ])
		description: 'Inline code should apply a subtle theme-aware background color'
]

{ #category : 'tests' }
OPGuideRichTextComposerTest >> testLightThemeCodeBackgroundAndImageEdgeCases [

	| lightComposer noRootComposer defaultDirComposer corruptFile sampleForm validFile lightText codeAttrs corruptText noRootText defaultDirText |
	sampleForm := Form extent: 4 @ 4 depth: 32.
	validFile := memoryRoot / 'images' / 'icon.png'.
	validFile binaryWriteStreamDo: [ :stream | PNGReadWriter putForm: sampleForm onStream: stream ].
	corruptFile := memoryRoot / 'images' / 'corrupt.png'.
	corruptFile writeStreamDo: [ :stream | stream nextPutAll: 'not-a-valid-png' ].

	(OPDiagramTheme stub isDarkUITheme: Any) willReturn: false.
	[
		lightComposer := OPGuideRichTextComposer new.
		lightText := lightComposer asRichText: 'Run `Ctrl+S` now.'.
		codeAttrs := self attributesAtSubstring: 'Ctrl+S' in: lightText.
		self
			assert:
			(codeAttrs anySatisfy: [ :each | (each isKindOf: TextBackgroundColor) and: [ each color = (Color black alpha: 0.07) ] ])
			description: 'Light theme inline code should use light-mode background tint' ] ensure: [ OPDiagramTheme recoverFromGHMutation ].

	corruptText := composer asRichText: '![Corrupt Alt](images/corrupt.png)'.
	self assertEmpty: (corruptText runs values flattened select: [ :each | each isKindOf: TextAnchor ]).
	self assert: (corruptText asString includesSubstring: 'Corrupt Alt') description: 'Corrupt image must fall back to alt text'.

	noRootComposer := OPGuideRichTextComposer new.
	noRootText := noRootComposer asRichText: '![No Root Alt](images/icon.png)'.
	self assertEmpty: (noRootText runs values flattened select: [ :each | each isKindOf: TextAnchor ]).
	self assert: (noRootText asString includesSubstring: 'No Root Alt') description: 'Missing docsRoot must fall back to alt text'.

	defaultDirComposer := OPGuideRichTextComposer new
		                      docsRoot: memoryRoot;
		                      yourself.
	defaultDirText := defaultDirComposer asRichText: '![Default Dir](images/icon.png)'.
	self assert: (defaultDirText runs values flattened count: [ :each | each isKindOf: TextAnchor ]) equals: 1
]

{ #category : 'tests' }
OPGuideRichTextComposerTest >> testLoadsRelativePngImageAndFallsBackOnMissingOrOutsideImage [

	| sampleForm imageFile outsideFile validText validAnchors missingText traversalText remoteText |
	sampleForm := Form extent: 6 @ 4 depth: 32.
	imageFile := memoryRoot / 'images' / 'sample.png'.
	imageFile binaryWriteStreamDo: [ :stream | PNGReadWriter putForm: sampleForm onStream: stream ].
	outsideFile := memoryRoot parent / 'outside.png'.
	outsideFile binaryWriteStreamDo: [ :stream | PNGReadWriter putForm: sampleForm onStream: stream ].

	validText := composer asRichText: '![Sample Diagram](images/sample.png)'.
	validAnchors := validText runs values flattened select: [ :each | each isKindOf: TextAnchor ].
	self assert: validAnchors size equals: 1.
	self assert: validAnchors first anchoredMorph extent equals: 6 @ 4.

	missingText := composer asRichText: '![Missing Alt](images/does-not-exist.png)'.
	self assertEmpty: (missingText runs values flattened select: [ :each | each isKindOf: TextAnchor ]).
	self assert: (missingText asString includesSubstring: 'Missing Alt') description: 'Missing image should render alt text'.

	traversalText := composer asRichText: '![Blocked Alt](../outside.png)'.
	self assertEmpty: (traversalText runs values flattened select: [ :each | each isKindOf: TextAnchor ]).
	self assert: (traversalText asString includesSubstring: 'Blocked Alt') description: 'Traversal image must fall back to alt text'.

	remoteText := composer asRichText: '![Remote Alt](https://openponk.org/img.png)'.
	self assertEmpty: (remoteText runs values flattened select: [ :each | each isKindOf: TextAnchor ]).
	self assert: (remoteText asString includesSubstring: 'Remote Alt') description: 'Remote image must fall back offline to alt text'
]

{ #category : 'tests' }
OPGuideRichTextComposerTest >> testResolvesThemeAwareImageVariantsAndScalesOversizedImages [

	self writePngFormExtent: 1000 @ 500 toRelativePath: 'images/workbench.png'.
	self writePngFormExtent: 80 @ 40 toRelativePath: 'images/workbench-dark.png'.
	self writePngFormExtent: 70 @ 35 toRelativePath: 'images/workbench-dark-lightcanvas.png'.
	self writePngFormExtent: 60 @ 30 toRelativePath: 'images/dialog.png'.
	self writePngFormExtent: 50 @ 25 toRelativePath: 'images/dialog-dark.png'.
	self writePngFormExtent: 40 @ 20 toRelativePath: 'images/canvas.png'.
	self writePngFormExtent: 30 @ 15 toRelativePath: 'images/canvas-dark-canvas.png'.

	[
		(OPDiagramTheme stub isDarkUITheme: Any) willReturn: false.
		OPDiagramTheme stub current willReturn: OPDiagramTheme light.
		self assert: (self firstImageExtentInMarkdown: '![Workbench](images/workbench.png)') equals: 620 @ 310.
		self assert: (self firstImageExtentInMarkdown: '![Dialog](images/dialog.png)') equals: 60 @ 30.
		self assert: (self firstImageExtentInMarkdown: '![Canvas](images/canvas.png)') equals: 40 @ 20.

		(OPDiagramTheme stub isDarkUITheme: Any) willReturn: true.
		OPDiagramTheme stub current willReturn: OPDiagramTheme dark.
		self assert: (self firstImageExtentInMarkdown: '![Workbench](images/workbench.png)') equals: 80 @ 40.
		self assert: (self firstImageExtentInMarkdown: '![Dialog](images/dialog.png)') equals: 50 @ 25.
		self assert: (self firstImageExtentInMarkdown: '![Canvas](images/canvas.png)') equals: 30 @ 15.

		OPDiagramTheme stub current willReturn: OPDiagramTheme light.
		self assert: (self firstImageExtentInMarkdown: '![Workbench](images/workbench.png)') equals: 70 @ 35.
		self assert: (self firstImageExtentInMarkdown: '![Dialog](images/dialog.png)') equals: 50 @ 25.
		self assert: (self firstImageExtentInMarkdown: '![Canvas](images/canvas.png)') equals: 40 @ 20 ] ensure: [
		OPDiagramTheme recoverFromGHMutation ]
]

{ #category : 'tests' }
OPGuideRichTextComposerTest >> testRespectsCustomMaxFigureWidthWithSmoothDownscaling [

	self writePngFormExtent: 1000 @ 500 toRelativePath: 'images/wide.png'.
	composer maxFigureWidth: 800.
	self assert: (self firstImageExtentInMarkdown: '![Wide](images/wide.png)') equals: 800 @ 400.

	composer maxFigureWidth: 620.
	self assert: (self firstImageExtentInMarkdown: '![Wide](images/wide.png)') equals: 620 @ 310
]

{ #category : 'tests' }
OPGuideRichTextComposerTest >> testTableCellsUseGuideComposerForLinksAndSafeInlineCode [

	| composed tableAnchor tableMorph cellText linkAttrs codeAttrs |
	composed := composer asRichText: (String lf join:
			             { '| Action | Details |'. '| --- | --- |'. '| [Scale](openponk://action/zoomer) tool | Press `Ctrl+Y` or `Ctrl+Shift+Z` (`Object`) |' }).
	tableAnchor := (composed runs values flattened select: [ :each | each isKindOf: TextAnchor ]) first.
	tableMorph := tableAnchor anchoredMorph.
	self assert: tableMorph class identicalTo: MicRichTextTable.

	cellText := (tableMorph dataSource instVarNamed: #rows) first first.
	self assert: cellText asString equals: 'Scale tool'.
	linkAttrs := self attributesAtSubstring: 'Scale' in: cellText.
	self assert: (linkAttrs count: [ :each | each isKindOf: TextAction ]) equals: 1.
	(linkAttrs detect: [ :each | each isKindOf: TextAction ]) actOnClickBlock value.
	dispatcher should receive executeUriString: 'openponk://action/zoomer'.

	self assert: (tableMorph dataSource instVarNamed: #rows) first second asString equals: 'Press Ctrl+Y or Ctrl+Shift+Z (Object)'.
	codeAttrs := self attributesAtSubstring: 'Object' in: (tableMorph dataSource instVarNamed: #rows) first second.
	self
		assert: (codeAttrs noneSatisfy: [ :each | each isKindOf: TextAction ])
		description: 'Table inline code must not attach Smalltalk browser actions'
]

{ #category : 'tests' }
OPGuideRichTextComposerTest >> testUsesBalancedBoldHeaderFontsScaledFromDefaultFont [

	| markdown composed baseSize h1Font h2Font h3Font |
	baseSize := StandardFonts defaultFont pointSize.
	markdown := String lf join: #( '# Main Title' '' '## Section' '' '### Subsection' ).
	composed := composer asRichText: markdown.

	h1Font := ((self attributesAtSubstring: 'Main Title' in: composed) detect: [ :each | each isKindOf: TextFontReference ]) font.
	h2Font := ((self attributesAtSubstring: 'Section' in: composed) detect: [ :each | each isKindOf: TextFontReference ]) font.
	h3Font := ((self attributesAtSubstring: 'Subsection' in: composed) detect: [ :each | each isKindOf: TextFontReference ]) font.

	self assert: h1Font pointSize equals: baseSize + 6.
	self assert: h2Font pointSize equals: baseSize + 3.
	self assert: h3Font pointSize equals: baseSize + 1.
	self assert: h1Font isBold description: 'H1 heading should be bold'.
	self assert: h2Font isBold description: 'H2 heading should be bold'.
	self assert: h3Font isBold description: 'H3 heading should be bold'
]

{ #category : 'private' }
OPGuideRichTextComposerTest >> writePngFormExtent: anExtent toRelativePath: aRelativePath [

	| form file |
	form := Form extent: anExtent depth: 32.
	file := memoryRoot resolve: aRelativePath.
	file parent ensureCreateDirectory.
	file binaryWriteStreamDo: [ :stream | PNGReadWriter putForm: form onStream: stream ]
]
