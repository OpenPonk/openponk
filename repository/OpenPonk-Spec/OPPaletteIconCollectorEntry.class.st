"
Lightweight record representing a single palette entry captured by OPPaletteIconCollector while re-evaluating notation palette icons.
"
Class {
	#name : 'OPPaletteIconCollectorEntry',
	#superclass : 'Object',
	#instVars : [
		'label',
		'icon'
	],
	#category : 'OpenPonk-Spec-Palettes',
	#package : 'OpenPonk-Spec',
	#tag : 'Palettes'
}

{ #category : 'accessing' }
OPPaletteIconCollectorEntry >> icon [

	^ icon
]

{ #category : 'accessing' }
OPPaletteIconCollectorEntry >> icon: anIcon [

	icon := anIcon
]

{ #category : 'accessing' }
OPPaletteIconCollectorEntry >> label [

	^ label
]

{ #category : 'accessing' }
OPPaletteIconCollectorEntry >> label: aString [

	label := aString
]

{ #category : 'accessing' }
OPPaletteIconCollectorEntry >> shortcut: aShortcut [
	"Ignored during icon collection."

	
]

{ #category : 'accessing' }
OPPaletteIconCollectorEntry >> whenCreated: aBlock [
	"Ignored during icon collection."

	
]
