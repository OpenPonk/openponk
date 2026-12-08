Extension { #name : 'RSAthensMorph' }

{ #category : '*OpenPonk-Roassal' }
RSAthensMorph >> drawOn: aCanvas [
	"Draw the whole visualization using a plain 32-bit Form copy of the Cairo surface to avoid SurfacePlugin FFICallback process-scheduling stalls."

	| renderForm |
	isDrawing ifTrue: [ ^ self ].
	isDrawing := true.
	[
		self checkSession.
		self recreateSurfaceIfNecessary: aCanvas scale.
		aCanvas fillRectangle: self bounds fillStyle: roassalCanvas color borderStyle: self borderStyle.
		roassalCanvas playAnimations.
		surface hasBeenFreed ifTrue: [ self createSurface ].
		self drawShapes.
		renderForm := self renderFormForSurface: surface.
		aCanvas
			formSet: (FormSet extent: self extent asIntegerPoint depth: 32 forms: { renderForm })
			at: self bounds origin asIntegerPoint
			sourceRect: (0 @ 0 extent: self extent asIntegerPoint)
			rule: Form blendAlphaScaled ] ensure: [ isDrawing := false ]
]

{ #category : '*OpenPonk-Roassal' }
RSAthensMorph >> renderFormForSurface: aSurface [
	"Return a plain 32-bit Form containing aSurface pixels, reusing a morph-scoped buffer to avoid per-frame Bitmap allocations and SurfacePlugin callbacks."

	| cachedForm updatedForm |
	cachedForm := self valueOfProperty: #opRenderForm.
	updatedForm := aSurface copyPixelsToForm: cachedForm.
	updatedForm == cachedForm ifFalse: [ self setProperty: #opRenderForm toValue: updatedForm ].
	^ updatedForm
]

{ #category : '*OpenPonk-Roassal' }
RSAthensMorph >> resetShapeBeingDragged [

	eventProcessor resetShapeBeingDragged
]
