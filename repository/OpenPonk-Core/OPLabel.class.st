"
Diagram element representing a textual label. 
Manages font properties (size, color, family, emphasis) and handles text rendering updates.
"
Class {
	#name : 'OPLabel',
	#superclass : 'OPBoundNode',
	#instVars : [
		'text'
	],
	#category : 'OpenPonk-Core-DiagramElements',
	#package : 'OpenPonk-Core',
	#tag : 'DiagramElements'
}

{ #category : 'ston-core' }
OPLabel class >> stonAllInstVarNames [

	"Override to encode my instances using a custom set of instance variables or to define their order."

	^ super stonAllInstVarNames , #( #text )
]

{ #category : 'accessing' }
OPLabel >> canHaveController [

	^ false
]

{ #category : 'accessing' }
OPLabel >> defaultFontColor [

	^ Color black
]

{ #category : 'accessing' }
OPLabel >> defaultFontName [

	^ RSLabel defaultFont familyName
]

{ #category : 'accessing' }
OPLabel >> defaultFontSize [

	^ 10
]

{ #category : 'accessing' }
OPLabel >> defaultText [

	^ self subclassResponsibility
]

{ #category : 'emphasis' }
OPLabel >> emphasis [

	^ self stylesEmphasis
]

{ #category : 'accessing' }
OPLabel >> fontColor [

	^ self
		  stylePropertyNamed: #fontColor
		  ifAbsent: [ self defaultFontColor ]
]

{ #category : 'accessing' }
OPLabel >> fontName [

	^ self
		  stylePropertyNamed: #fontName
		  ifAbsent: [ self defaultFontName ]
]

{ #category : 'accessing' }
OPLabel >> fontSize [

	^ self
		  stylePropertyNamed: #fontSize
		  ifAbsent: [ self defaultFontSize ]
]

{ #category : 'actions' }
OPLabel >> noText [

	self text: ''
]

{ #category : 'rendering' }
OPLabel >> renderBasicShape [

	^ RSLabel new
		  text: self text;
		  yourself
]

{ #category : 'accessing' }
OPLabel >> renderedFontColor [

	^ self diagramTheme adaptFontColor: self fontColor
]

{ #category : 'actions' }
OPLabel >> resetText [

	self text: nil
]

{ #category : 'emphasis' }
OPLabel >> stylesEmphasis [

	| emphasis |
	emphasis := TextEmphasis normal.
	(self stylePropertyNamed: #fontBold ifAbsent: [ false ]) ifTrue: [ 
		emphasis add: TextEmphasis bold ].
	(self stylePropertyNamed: #fontItalic ifAbsent: [ false ]) ifTrue: [ 
		emphasis add: TextEmphasis italic ].
	(self stylePropertyNamed: #fontStrikeThrough ifAbsent: [ false ]) 
		ifTrue: [ emphasis add: TextEmphasis struckOut ].
	(self stylePropertyNamed: #fontUnderline ifAbsent: [ false ]) 
		ifTrue: [ emphasis add: TextEmphasis underlined ].
	^ emphasis
]

{ #category : 'accessing' }
OPLabel >> text [

	^ text ifNil: [ self defaultText ]
]

{ #category : 'accessing' }
OPLabel >> text: aString [

	text := aString
]

{ #category : 'rendering' }
OPLabel >> updateOwnRenderFromStyles [

	self roassalShape
		fontSize: self fontSize;
		fontName: self fontName;
		color: self renderedFontColor;
		emphasis: self stylesEmphasis.
	super updateOwnRenderFromStyles.
	roassalShape signalUpdate
]

{ #category : 'rendering' }
OPLabel >> updateRenderFromModel [

	super updateRenderFromModel.

	self roassalShape emphasis: self emphasis.

	self roassalShape text: self text.

	roassalShape signalUpdate
]
