"
Custom Spec icon provider for OpenPonk. 
Resolves icon requests by querying OpenPonk's centralized icon registries.
"
Class {
	#name : 'OPIconProvider',
	#superclass : 'SpIconProvider',
	#instVars : [
		'adaptedSystemIcons',
		'cachedThemeKey',
		'registeredScalingForms'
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
OPIconProvider >> adaptedSystemIconFormSetNamed: aName [

	| adapter themeKey |
	adapter := OPIconThemeAdapter current.
	adapter isDark ifFalse: [
			adaptedSystemIcons ifNotNil: [ self reset ].
			^ nil ].
	(self class darkAdaptedSystemIconNames includes: aName) ifFalse: [ ^ nil ].
	themeKey := OPIcons cacheThemeKey.
	(adaptedSystemIcons isNil or: [ cachedThemeKey ~= themeKey ]) ifTrue: [
			self unregisterScalingCanvasForms.
			adaptedSystemIcons := Dictionary new.
			cachedThemeKey := themeKey ].
	^ adaptedSystemIcons at: aName ifAbsentPut: [
			  | formSet |
			  formSet := self buildAdaptedSystemIconFormSetNamed: aName using: adapter.
			  self registerFormSetInScalingCanvas: formSet.
			  formSet ]
]

{ #category : 'private' }
OPIconProvider >> buildAdaptedSystemIconFormSetNamed: aName using: anAdapter [

	| systemIcons form1x scale2Icons form2x |
	systemIcons := Smalltalk ui icons.
	form1x := (anAdapter adaptForm: (systemIcons iconNamed: aName)) asFormOfDepth: 32.
	scale2Icons := systemIcons iconsPerScale at: 2 ifAbsent: [ nil ].
	form2x := scale2Icons ifNotNil: [ scale2Icons at: aName ifAbsent: [ nil ] ].
	^ form2x ifNil: [ FormSet form: form1x ] ifNotNil: [
			  FormSet extent: form1x extent depth: 32 forms: {
					  form1x.
					  ((anAdapter adaptForm: form2x) asFormOfDepth: 32) } ]
]

{ #category : 'accessing' }
OPIconProvider >> iconFormSetNamed: aName ifAbsent: aBlock [

	aName ifNil: [ ^ aBlock value ].
	(self adaptedSystemIconFormSetNamed: aName) ifNotNil: [ :formSet | ^ formSet ].
	OPIcons allSubclasses do: [ :iconsClass | iconsClass formSetAt: aName ifPresent: [ :formSet | ^ formSet ] ].
	^ aBlock value
]

{ #category : 'accessing' }
OPIconProvider >> iconNamed: aName ifAbsent: aBlock [

	^ (self iconFormSetNamed: aName ifAbsent: [ ^ aBlock value ]) asForm
]

{ #category : 'private' }
OPIconProvider >> registerFormSetInScalingCanvas: aFormSet [

	registeredScalingForms ifNil: [ registeredScalingForms := IdentitySet new ].
	OPIcons registerFormSet: aFormSet trackingIn: registeredScalingForms
]

{ #category : 'initialization' }
OPIconProvider >> reset [

	self unregisterScalingCanvasForms.
	adaptedSystemIcons := nil.
	cachedThemeKey := nil
]

{ #category : 'private' }
OPIconProvider >> unregisterScalingCanvasForms [

	OPIcons unregisterScalingCanvasForms: registeredScalingForms.
	registeredScalingForms := nil
]
