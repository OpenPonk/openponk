"
Announcement signaling that the active UI or diagram theme has changed and subscribed views, icons, and canvases should refresh their appearance.
"
Class {
	#name : 'OPThemeChanged',
	#superclass : 'Announcement',
	#instVars : [
		'theme'
	],
	#category : 'OpenPonk-Core-Announcements',
	#package : 'OpenPonk-Core',
	#tag : 'Announcements'
}

{ #category : 'instance creation' }
OPThemeChanged class >> theme: aDiagramTheme [

	^ self new
		  theme: aDiagramTheme;
		  yourself
]

{ #category : 'accessing' }
OPThemeChanged >> theme [

	^ theme
]

{ #category : 'accessing' }
OPThemeChanged >> theme: aDiagramTheme [

	theme := aDiagramTheme
]
