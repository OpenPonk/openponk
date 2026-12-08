"
Lightweight non-visual palette collector used during theme changes to re-query notation controllers for freshly adapted palette entry icons without rebuilding Spec presenters or re-registering shortcuts.
"
Class {
	#name : 'OPPaletteIconCollector',
	#superclass : 'Object',
	#instVars : [
		'palette',
		'entries'
	],
	#category : 'OpenPonk-Spec-Palettes',
	#package : 'OpenPonk-Spec',
	#tag : 'Palettes'
}

{ #category : 'instance creation' }
OPPaletteIconCollector class >> collectIconsFor: aDiagramController palette: aPalette [

	| collector |
	collector := self new
		             palette: aPalette;
		             yourself.
	aDiagramController initializePalette: collector.
	^ collector iconsByLabel
]

{ #category : 'creating - entries' }
OPPaletteIconCollector >> addEntry [

	| entry |
	entry := OPPaletteIconCollectorEntry new.
	entries add: entry.
	^ entry
]

{ #category : 'creating - entries' }
OPPaletteIconCollector >> iconNamed: aSymbol [

	^ palette iconNamed: aSymbol
]

{ #category : 'creating - entries' }
OPPaletteIconCollector >> iconsByLabel [

	| result |
	result := Dictionary new.
	entries do: [ :eachEntry |
		eachEntry label ifNotNil: [ :entryLabel | eachEntry icon ifNotNil: [ :entryIcon | result at: entryLabel put: entryIcon ] ] ].
	^ result
]

{ #category : 'initialization' }
OPPaletteIconCollector >> initialize [

	super initialize.
	entries := OrderedCollection new
]

{ #category : 'creating - entries' }
OPPaletteIconCollector >> newConnectionCreationEntry: aFactoryBlock [

	^ self addEntry
]

{ #category : 'creating - entries' }
OPPaletteIconCollector >> newConnectionCreationTool: aFactoryBlock [

	^ self addEntry
]

{ #category : 'creating - entries' }
OPPaletteIconCollector >> newConnectionCreationTool: aLabel factory: aBlock icon: anIcon [

	^ self addEntry
		  label: aLabel;
		  icon: anIcon;
		  yourself
]

{ #category : 'creating - entries' }
OPPaletteIconCollector >> newCreationEntry: aFactoryBlock [

	^ self addEntry
]

{ #category : 'creating - entries' }
OPPaletteIconCollector >> newCreationTool: aFactoryBlock [

	^ self addEntry
]

{ #category : 'creating - entries' }
OPPaletteIconCollector >> newCreationTool: aLabel factory: aBlock icon: anIcon [

	^ self addEntry
		  label: aLabel;
		  icon: anIcon;
		  yourself
]

{ #category : 'creating - entries' }
OPPaletteIconCollector >> newSeparator [
	"Ignored during icon collection."

	
]

{ #category : 'initialization' }
OPPaletteIconCollector >> palette: aPalette [

	palette := aPalette
]
