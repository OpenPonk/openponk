Extension { #name : 'AthensCairoSurface' }

{ #category : '*OpenPonk-Roassal' }
AthensCairoSurface >> copyPixelsToForm: aFormOrNil [
	"Copy Cairo surface ARGB32 pixels directly into a 32-bit Form via LibC memCopy:, avoiding SurfacePlugin FFICallback invocations that can strand higher-priority processes on Pharo 14."

	| surfaceWidth surfaceHeight surfaceStride dataPointer targetForm |
	self checkSession.
	self flush.
	surfaceWidth := self width.
	surfaceHeight := self height.
	(surfaceWidth <= 0 or: [ surfaceHeight <= 0 ]) ifTrue: [ ^ Form extent: (surfaceWidth max: 0) @ (surfaceHeight max: 0) depth: 32 ].
	surfaceStride := self stride.
	dataPointer := self getDataPtr.
	(surfaceStride = (surfaceWidth * 4) and: [ dataPointer isNull not ]) ifFalse: [ ^ self asForm ].
	targetForm := (aFormOrNil isNotNil and: [
		               aFormOrNil depth = 32 and: [ aFormOrNil width = surfaceWidth and: [ aFormOrNil height = surfaceHeight ] ] ])
		              ifTrue: [ aFormOrNil ]
		              ifFalse: [ Form extent: surfaceWidth @ surfaceHeight depth: 32 ].
	LibC memCopy: dataPointer to: targetForm bits size: surfaceStride * surfaceHeight.
	^ targetForm
]
