"
Immutable tip descriptor displayed by the project browser tips bar, pairing plain-English guidance text with a live contextual action label and executable action block.
"
Class {
	#name : 'OPProjectBrowserTip',
	#superclass : 'Object',
	#instVars : [
		'text',
		'actionLabelBlock',
		'actionBlock'
	],
	#category : 'OpenPonk-Spec-Windows',
	#package : 'OpenPonk-Spec',
	#tag : 'Windows'
}

{ #category : 'instance creation' }
OPProjectBrowserTip class >> text: aString actionLabel: aLabelOrBlock action: aBlock [

	^ self new
		  text: aString;
		  actionLabelBlock: aLabelOrBlock;
		  actionBlock: aBlock;
		  yourself
]

{ #category : 'accessing' }
OPProjectBrowserTip >> actionBlock: aBlock [

	actionBlock := aBlock
]

{ #category : 'accessing' }
OPProjectBrowserTip >> actionLabel [

	^ actionLabelBlock value
]

{ #category : 'accessing' }
OPProjectBrowserTip >> actionLabelBlock: aLabelOrBlock [

	actionLabelBlock := aLabelOrBlock
]

{ #category : 'accessing' }
OPProjectBrowserTip >> executeAction [

	^ actionBlock value
]

{ #category : 'accessing' }
OPProjectBrowserTip >> text [

	^ text
]

{ #category : 'accessing' }
OPProjectBrowserTip >> text: aString [

	text := aString
]
