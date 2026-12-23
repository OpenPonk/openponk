"
Announcement emitted when a diagram controller finishes rendering an element shape onto the canvas.
"
Class {
	#name : 'OPDiagramElementRendered',
	#superclass : 'OPEvent',
	#instVars : [
		'controller'
	],
	#category : 'OpenPonk-Core-Announcements',
	#package : 'OpenPonk-Core',
	#tag : 'Announcements'
}

{ #category : 'instance creation' }
OPDiagramElementRendered class >> controller: aController [

	^ self new
		  controller: aController;
		  yourself
]

{ #category : 'accessing' }
OPDiagramElementRendered >> controller [

	^ controller
]

{ #category : 'accessing' }
OPDiagramElementRendered >> controller: aController [

	controller := aController
]
