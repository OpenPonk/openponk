"
Microdown rich-text composer tailored for the in-Pharo OpenPonk user guide. Styles links with theme colors, routes openponk:// action URIs, relative Markdown links, and external URLs safely, loads relative PNG figures inside the documentation root, disables Smalltalk class-browser jumps on inline code, and preserves custom rendering inside Markdown tables.
"
Class {
	#name : 'OPGuideRichTextComposer',
	#superclass : 'MicRichTextComposer',
	#instVars : [
		'docsRoot',
		'currentDirectory',
		'actionDispatcher',
		'navigationBlock',
		'maxFigureWidth'
	],
	#category : 'OpenPonk-Spec-Guide',
	#package : 'OpenPonk-Spec',
	#tag : 'Guide'
}

{ #category : 'accessing' }
OPGuideRichTextComposer >> actionDispatcher: aDispatcher [

	actionDispatcher := aDispatcher
]

{ #category : 'private' }
OPGuideRichTextComposer >> candidateImageFilesFor: aBaseFile [

	| isDarkUi isDarkCanvas stem extension directory |
	isDarkUi := OPDiagramTheme isDarkUITheme: Smalltalk ui theme.
	isDarkUi ifFalse: [ ^ { aBaseFile } ].
	isDarkCanvas := OPDiagramTheme current isDark.
	stem := aBaseFile basenameWithoutExtension.
	extension := aBaseFile extension.
	directory := aBaseFile parent.
	isDarkCanvas ifTrue: [
			^ {
				  (directory / (self filenameWithStem: stem suffix: '-dark' extension: extension)).
				  (directory / (self filenameWithStem: stem suffix: '-dark-canvas' extension: extension)).
				  aBaseFile } ].
	^ {
		  (directory / (self filenameWithStem: stem suffix: '-dark-lightcanvas' extension: extension)).
		  (directory / (self filenameWithStem: stem suffix: '-dark' extension: extension)).
		  aBaseFile }
]

{ #category : 'private' }
OPGuideRichTextComposer >> childComposer [

	^ self class new
		  docsRoot: docsRoot;
		  currentDirectory: currentDirectory;
		  actionDispatcher: actionDispatcher;
		  navigationBlock: navigationBlock;
		  maxFigureWidth: maxFigureWidth;
		  textStyler: self textStyler;
		  yourself
]

{ #category : 'private' }
OPGuideRichTextComposer >> composeInlineElements: anElementCollection [

	canvas := MicRichTextCanvas new
		          textStyler: self textStyler;
		          yourself.
	anElementCollection do: [ :eachElement | eachElement accept: self ].
	^ canvas contents trim
]

{ #category : 'accessing' }
OPGuideRichTextComposer >> currentDirectory: aFileReferenceOrNil [

	currentDirectory := aFileReferenceOrNil
]

{ #category : 'accessing' }
OPGuideRichTextComposer >> docsRoot: aFileReferenceOrNil [

	docsRoot := aFileReferenceOrNil
]

{ #category : 'private' }
OPGuideRichTextComposer >> filenameWithStem: aStem suffix: aSuffix extension: anExtension [

	^ String streamContents: [ :stream |
			  stream nextPutAll: aStem.
			  stream nextPutAll: aSuffix.
			  anExtension ifNotEmpty: [
					  stream nextPut: $..
					  stream nextPutAll: anExtension ] ]
]

{ #category : 'private' }
OPGuideRichTextComposer >> handleLinkReference: aResourceReference [

	| uriString |
	aResourceReference isRelative ifTrue: [
			navigationBlock ifNotNil: [ :block | block value: aResourceReference relativePath ].
			^ self ].
	uriString := aResourceReference uri asString.
	(uriString beginsWith: 'openponk://') ifTrue: [
			actionDispatcher executeUriString: uriString.
			^ self ].
	actionDispatcher openExternalUrl: uriString
]

{ #category : 'initialization' }
OPGuideRichTextComposer >> initialize [

	super initialize.
	actionDispatcher := OPGuideActionDispatcher new.
	maxFigureWidth := 620.
	self textStyler: OPGuideTextStyler new
]

{ #category : 'private' }
OPGuideRichTextComposer >> inlineCodeBackgroundColor [

	^ (OPDiagramTheme isDarkUITheme: Smalltalk ui theme)
		  ifTrue: [ Color white alpha: 0.12 ]
		  ifFalse: [ Color black alpha: 0.07 ]
]

{ #category : 'private' }
OPGuideRichTextComposer >> loadRelativeImage: aRelativePath [

	| resolvedRoot baseDir canonicalFile targetFile |
	docsRoot ifNil: [ ^ nil ].
	resolvedRoot := docsRoot canonicalize.
	baseDir := (currentDirectory ifNil: [ resolvedRoot ]) canonicalize.
	canonicalFile := (baseDir resolve: aRelativePath) canonicalize.
	(resolvedRoot contains: canonicalFile) ifFalse: [ ^ nil ].
	targetFile := (self candidateImageFilesFor: canonicalFile)
		              detect: [ :eachFile | eachFile exists and: [ eachFile isFile ] ]
		              ifNone: [ ^ nil ].
	^ [ targetFile binaryReadStreamDo: [ :stream | ImageReadWriter formFromStream: stream ] ]
		  on: Error , UnrecognizedImageFormatError
		  do: [ nil ]
]

{ #category : 'accessing' }
OPGuideRichTextComposer >> maxFigureWidth [

	^ maxFigureWidth
]

{ #category : 'accessing' }
OPGuideRichTextComposer >> maxFigureWidth: anInteger [

	maxFigureWidth := anInteger
]

{ #category : 'accessing' }
OPGuideRichTextComposer >> navigationBlock: aBlockOrNil [

	navigationBlock := aBlockOrNil
]

{ #category : 'private' }
OPGuideRichTextComposer >> renderTableCell: aCell [

	^ self childComposer composeInlineElements: aCell
]

{ #category : 'private' }
OPGuideRichTextComposer >> scaledImageForDisplay: aForm [

	| limit scale targetExtent surface |
	limit := self maxFigureWidth rounded.
	aForm width <= limit ifTrue: [ ^ aForm ].
	scale := limit asFloat / aForm width.
	targetExtent := limit @ ((aForm height * scale) rounded max: 1).
	surface := AthensCairoSurface extent: targetExtent.
	surface drawDuring: [ :cairoCanvas |
			cairoCanvas pathTransform scaleBy: scale @ scale.
			cairoCanvas setPaint: (surface createFormPaint: aForm).
			cairoCanvas drawShape: aForm boundingBox ].
	^ surface copyPixelsToForm: nil
]

{ #category : 'visiting - inline elements' }
OPGuideRichTextComposer >> visitFigure: aFigure [

	| image displayImage anchor |
	aFigure reference isRelative ifFalse: [
			self visitAll: aFigure children.
			^ self ].
	image := self loadRelativeImage: aFigure reference relativePath.
	image ifNil: [
			self visitAll: aFigure children.
			^ self ].
	displayImage := self scaledImageForDisplay: image.
	anchor := self anchorFor: displayImage of: aFigure.
	canvas << (self textWithImage: displayImage usingAnchor: anchor)
]

{ #category : 'visiting - document' }
OPGuideRichTextComposer >> visitLink: aLink [

	| actionAttribute |
	actionAttribute := TextAction new
		                   actOnClickBlock: [ self handleLinkReference: aLink reference ];
		                   yourself.
	canvas includeAttribute: actionAttribute in: [
			canvas includeAttribute: TextEmphasis underlined in: [
				canvas
					includeAttribute: (TextColor color: Smalltalk ui theme urlColor)
					in: [ aLink children do: [ :each | each accept: self ] ] ] ]
]

{ #category : 'visiting - inline elements' }
OPGuideRichTextComposer >> visitMonospace: aMonospaceFormat [

	canvas includeAttribute: (TextFontReference toFont: StandardFonts codeFont) in: [
			canvas
				includeAttribute: (TextBackgroundColor color: self inlineCodeBackgroundColor)
				in: [ self visitChildrenOf: aMonospaceFormat ] ]
]
