"
Utility builder for constructing visual markers (like arrows, diamonds, or circles) to decorate the ends of Roassal lines and edges.
"
Class {
	#name : 'OPRSMarkerBuilder',
	#superclass : 'Object',
	#category : 'OpenPonk-Roassal-Markers',
	#package : 'OpenPonk-Roassal',
	#tag : 'Markers'
}

{ #category : 'shapes' }
OPRSMarkerBuilder class >> arrow [

	^ self fromShape: self arrowShape
]

{ #category : 'shapes' }
OPRSMarkerBuilder class >> arrowShape [

	^ RSPolygon new points: { 
			  (5 @ 10).
			  (0 @ 5).
			  (-5 @ 10).
			  (0 @ 0) }
]

{ #category : 'shapes' }
OPRSMarkerBuilder class >> arrowWithDot [

	^ self fromShape: self arrowWithDotShape
]

{ #category : 'shapes' }
OPRSMarkerBuilder class >> arrowWithDotShape [

	| dot arrow |
	dot := RSCircle new
		       size: 6;
		       translateTo: 0 @ 3;
		       yourself.
	arrow := self arrowShape
		         translateBy: 0 @ 6;
		         yourself.
	^ OPRSBorderColoringComposite new
		  shapes: {
				  dot.
				  arrow };
		  yourself
]

{ #category : 'shapes' }
OPRSMarkerBuilder class >> circle [

	^ self fromShape: self circleShape
]

{ #category : 'shapes' }
OPRSMarkerBuilder class >> circleShape [

	^ RSCircle new
		  size: 10;
		  yourself
]

{ #category : 'shapes' }
OPRSMarkerBuilder class >> diamond [

	^ self fromShape: self diamondShape
]

{ #category : 'shapes' }
OPRSMarkerBuilder class >> diamondShape [

	^ RSPolygon new points: { 
			  (0 @ 20).
			  (7 @ 10).
			  (0 @ 0).
			  (-7 @ 10) }
]

{ #category : 'shapes' }
OPRSMarkerBuilder class >> diamondShapeWithLetter: aCharacter [

	| label |
	label := RSLabel new
		         text: aCharacter asString;
		         color: OPRSTheme current surfaceColor;
		         fontSize: 9;
		         translateBy: -0.5 @ 10;
		         yourself.
	^ OPRSBorderColoringComposite new
		  shapes: {
				  self diamondShape.
				  label };
		  useBorderColorAsPaintFor: label;
		  yourself
]

{ #category : 'shapes' }
OPRSMarkerBuilder class >> diamondWithLetter: aCharacter [

	^ self fromShape: (self diamondShapeWithLetter: aCharacter)
]

{ #category : 'shapes' }
OPRSMarkerBuilder class >> doubleTriangle [

	^ self fromShape: self doubleTriangleShape
]

{ #category : 'shapes' }
OPRSMarkerBuilder class >> doubleTriangleShape [

	^ RSPolygon new points: { 
			  (0 @ 0).
			  (-5 @ 8).
			  (0 @ 8).
			  (-5 @ 16).
			  (5 @ 16).
			  (0 @ 8).
			  (5 @ 8) }
]

{ #category : 'shapes' }
OPRSMarkerBuilder class >> fromShape: aShape [

	| marker |
	marker := aShape asMarker.
	marker offset: aShape height / 2.
	^ marker
]

{ #category : 'shapes' }
OPRSMarkerBuilder class >> triangle [

	^ self fromShape: self triangleShape
]

{ #category : 'shapes' }
OPRSMarkerBuilder class >> triangleShape [

	^ RSPolygon new points: { 
			  (0 @ 0).
			  (-5 @ 8).
			  (5 @ 8) }
]
