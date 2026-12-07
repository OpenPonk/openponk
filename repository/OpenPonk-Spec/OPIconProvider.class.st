"
Custom Spec icon provider for OpenPonk. 
Resolves icon requests by querying OpenPonk's centralized icon registries.
"
Class {
	#name : 'OPIconProvider',
	#superclass : 'SpIconProvider',
	#instVars : [
		'adaptedSystemIcons',
		'cachedThemeKey'
	],
	#category : 'OpenPonk-Spec-Application',
	#package : 'OpenPonk-Spec',
	#tag : 'Application'
}

{ #category : 'accessing' }
OPIconProvider class >> darkAdaptedSystemIconNames [

	^ #( #checkBoxOff #github #smallLeftFlush #glamorousAdd )
]

{ #category : 'private' }
OPIconProvider >> adaptedSystemIconNamed: aName [

	| adapter themeKey |
	adapter := OPIconThemeAdapter current.
	adapter isDark ifFalse: [ ^ nil ].
	(self class darkAdaptedSystemIconNames includes: aName) ifFalse: [ ^ nil ].
	themeKey := adapter themeCacheKey.
	(adaptedSystemIcons isNil or: [ cachedThemeKey ~= themeKey ]) ifTrue: [
			adaptedSystemIcons := Dictionary new.
			cachedThemeKey := themeKey ].
	^ adaptedSystemIcons at: aName ifAbsentPut: [ adapter adaptForm: (Smalltalk ui icons iconNamed: aName) ]
]

{ #category : 'accessing' }
OPIconProvider >> iconNamed: aName ifAbsent: aBlock [

	aName ifNil: [ ^ aBlock value ].
	(self adaptedSystemIconNamed: aName) ifNotNil: [ :icon | ^ icon ].
	OPIcons allSubclasses do: [ :iconsClass | iconsClass at: aName ifPresent: [ :icon | ^ icon ] ].
	^ aBlock value
]

{ #category : 'initialization' }
OPIconProvider >> reset [

	adaptedSystemIcons := nil.
	cachedThemeKey := nil
]
