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
		'navigationBlock'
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
OPGuideRichTextComposer >> childComposer [

	^ self class new
		  docsRoot: docsRoot;
		  currentDirectory: currentDirectory;
		  actionDispatcher: actionDispatcher;
		  navigationBlock: navigationBlock;
		  textStyler: self textStyler;
		  yourself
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
	actionDispatcher := OPGuideActionDispatcher new
]

{ #category : 'private' }
OPGuideRichTextComposer >> inlineCodeBackgroundColor [

	^ (OPDiagramTheme isDarkUITheme: Smalltalk ui theme)
		  ifTrue: [ Color white alpha: 0.12 ]
		  ifFalse: [ Color black alpha: 0.07 ]
]

{ #category : 'private' }
OPGuideRichTextComposer >> loadRelativeImage: aRelativePath [

	| resolvedRoot baseDir imageFile |
	docsRoot ifNil: [ ^ nil ].
	resolvedRoot := docsRoot canonicalize.
	baseDir := (currentDirectory ifNil: [ resolvedRoot ]) canonicalize.
	imageFile := (baseDir resolve: aRelativePath) canonicalize.
	((resolvedRoot contains: imageFile) and: [ imageFile exists and: [ imageFile isFile ] ]) ifFalse: [ ^ nil ].
	^ [ imageFile binaryReadStreamDo: [ :stream | ImageReadWriter formFromStream: stream ] ]
		  on: Error , UnrecognizedImageFormatError
		  do: [ nil ]
]

{ #category : 'accessing' }
OPGuideRichTextComposer >> navigationBlock: aBlockOrNil [

	navigationBlock := aBlockOrNil
]

{ #category : 'private' }
OPGuideRichTextComposer >> renderTableCell: aCell [

	^ aCell inject: Text new into: [ :accumulatedText :eachPart | accumulatedText , (self childComposer visit: eachPart) ]
]

{ #category : 'visiting - inline elements' }
OPGuideRichTextComposer >> visitFigure: aFigure [

	| image anchor |
	aFigure reference isRelative ifFalse: [
			self visitAll: aFigure children.
			^ self ].
	image := self loadRelativeImage: aFigure reference relativePath.
	image ifNil: [
			self visitAll: aFigure children.
			^ self ].
	anchor := self anchorFor: image of: aFigure.
	canvas << (self textWithImage: image usingAnchor: anchor)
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
