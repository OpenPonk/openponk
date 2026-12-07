"
Minimal test subclass returning unadapted monochrome forms directly without calling icon caching helpers, used to verify OPIcons lookup-time adaptation for unmigrated subclasses.
"
Class {
	#name : 'OPStubRawIcons',
	#superclass : 'OPIcons',
	#category : 'OpenPonk-Core-Tests-Icons',
	#package : 'OpenPonk-Core-Tests',
	#tag : 'Icons'
}

{ #category : 'accessing - icons' }
OPStubRawIcons class >> stubRawBlackIcon [

	^ (Form extent: 4 @ 4 depth: 32)
		  fillColor: Color black;
		  yourself
]
