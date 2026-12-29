"
A dynamic form field binding that synchronizes a numerical text input presenter with an integer or float domain model property.
"
Class {
	#name : 'OPFormNumberBinding',
	#superclass : 'OPFormFieldBinding',
	#category : 'OpenPonk-Spec-Form',
	#package : 'OpenPonk-Spec',
	#tag : 'Form'
}

{ #category : 'updating' }
OPFormNumberBinding >> applyModelValueToPresenter: aValue [

	| numberValue |
	numberValue := aValue ifNil: [ 0 ].
	self parsedNumberOrNil = numberValue ifFalse: [ presenter number: numberValue ]
]

{ #category : 'connecting' }
OPFormNumberBinding >> connectPresenter [

	presenter whenNumberChangedDo: [ :newNumber |
		self parsedNumberWithinBoundsOrNil ifNotNil: [ :validNumber | self presenterValueChanged: validNumber ] ].
	presenter whenSubmitDo: [ :submittedText | self updatePresenterFromModel ].
	presenter eventHandler whenFocusLostDo: [ self updatePresenterFromModel ]
]

{ #category : 'testing' }
OPFormNumberBinding >> isWithinBounds: aNumber [

	presenter minimum ifNotNil: [ :minimumValue | aNumber < minimumValue ifTrue: [ ^ false ] ].
	presenter maximum ifNotNil: [ :maximumValue | aNumber > maximumValue ifTrue: [ ^ false ] ].
	^ true
]

{ #category : 'private' }
OPFormNumberBinding >> parsedFloatOrNil: aTrimmedString [

	| readStream parsedNumber |
	(aTrimmedString allSatisfy: [ :eachCharacter | eachCharacter isDigit or: [ '.-' includes: eachCharacter ] ]) ifFalse: [ ^ nil ].
	aTrimmedString last = $. ifTrue: [ ^ nil ].
	readStream := aTrimmedString readStream.
	parsedNumber := NumberParser parse: readStream onError: [ ^ nil ].
	readStream atEnd ifFalse: [ ^ nil ].
	^ parsedNumber asFloat
]

{ #category : 'private' }
OPFormNumberBinding >> parsedIntegerOrNil: aTrimmedString [

	| digitCharacters |
	digitCharacters := (aTrimmedString beginsWith: '-')
		                   ifTrue: [ aTrimmedString allButFirst ]
		                   ifFalse: [ aTrimmedString ].
	(digitCharacters isNotEmpty and: [ digitCharacters allSatisfy: #isDigit ]) ifFalse: [ ^ nil ].
	^ aTrimmedString asInteger
]

{ #category : 'private' }
OPFormNumberBinding >> parsedNumberOrNil [

	| trimmedText |
	trimmedText := presenter text trimBoth.
	trimmedText ifEmpty: [ ^ nil ].
	^ presenter isInteger
		  ifTrue: [ self parsedIntegerOrNil: trimmedText ]
		  ifFalse: [ self parsedFloatOrNil: trimmedText ]
]

{ #category : 'private' }
OPFormNumberBinding >> parsedNumberWithinBoundsOrNil [

	^ self parsedNumberOrNil ifNotNil: [ :parsedNumber | (self isWithinBounds: parsedNumber) ifTrue: [ parsedNumber ] ]
]
