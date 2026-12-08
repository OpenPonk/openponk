"
Verifies that RSAthensMorph blitting copies Cairo pixels directly into a plain 32-bit Form without invoking SurfacePlugin callbacks that can strand higher-priority processes.
"
Class {
	#name : 'OPRSAthensMorphRenderingTest',
	#superclass : 'TestCase',
	#category : 'OpenPonk-Roassal-Tests-Extensions',
	#package : 'OpenPonk-Roassal-Tests',
	#tag : 'Extensions'
}

{ #category : 'tests' }
OPRSAthensMorphRenderingTest >> testCopyPixelsToFormHandlesZeroExtentAndNon32BitStride [

	| zeroSurface zeroForm alphaSurface alphaForm |
	zeroSurface := AthensCairoSurface extent: 0 @ 0.
	[
		zeroForm := zeroSurface copyPixelsToForm: nil.
		self assert: zeroForm class equals: Form.
		self assert: zeroForm extent equals: 0 @ 0.
		self assert: zeroForm depth equals: 32 ] ensure: [ zeroSurface finish ].

	alphaSurface := AthensCairoSurface extent: 10 @ 10 format: 2.
	[
		alphaForm := alphaSurface copyPixelsToForm: nil.
		self assert: alphaForm class equals: AthensCairoSurfaceForm ] ensure: [ alphaSurface finish ]
]

{ #category : 'tests' }
OPRSAthensMorphRenderingTest >> testCopyPixelsToFormMatchesCairoOutputAndReusesMatchingBuffer [

	| surface expectedForm actualForm reusedForm resizedForm |
	surface := AthensCairoSurface extent: 32 @ 24.
	[
		surface drawDuring: [ :athensCanvas |
				athensCanvas setPaint: Color blue.
				athensCanvas drawShape: (4 @ 4 corner: 24 @ 20) ].
		expectedForm := Form extent: 32 @ 24 depth: 32.
		(FormCanvas on: expectedForm)
			image: surface asForm
			at: 0 @ 0
			sourceRect: (0 @ 0 extent: 32 @ 24)
			rule: Form over.

		actualForm := surface copyPixelsToForm: nil.
		self assert: actualForm class equals: Form.
		self assert: actualForm extent equals: 32 @ 24.
		self assert: actualForm depth equals: 32.
		self assert: actualForm bits equals: expectedForm bits.

		reusedForm := surface copyPixelsToForm: actualForm.
		self assert: reusedForm identicalTo: actualForm.
		self assert: reusedForm bits equals: expectedForm bits.

		resizedForm := surface copyPixelsToForm: (Form extent: 16 @ 16 depth: 32).
		self deny: resizedForm extent equals: 16 @ 16.
		self assert: resizedForm extent equals: 32 @ 24.
		self assert: resizedForm bits equals: expectedForm bits ] ensure: [ surface finish ]
]

{ #category : 'tests' }
OPRSAthensMorphRenderingTest >> testDrawOnDoesNotStrandHigherPriorityProcess [

	| canvas morph destinationForm formCanvas quiescentLists highPriorityRunning highPriorityProcess workerSemaphore strandedCount |
	canvas := RSCanvas new.
	canvas add: (RSBox new
			 size: 40;
			 color: Color blue;
			 yourself).
	morph := canvas createMorph.
	morph extent: 200 @ 200.
	destinationForm := Form extent: 200 @ 200 depth: 32.
	formCanvas := FormCanvas on: destinationForm.
	quiescentLists := Processor instVarNamed: #quiescentProcessLists.
	highPriorityRunning := true.
	strandedCount := 0.
	workerSemaphore := Semaphore new.
	highPriorityProcess := [ [ highPriorityRunning ] whileTrue: [ (Delay forMilliseconds: 5) wait ] ] forkAt: Processor lowIOPriority.
	[
		[
			200 timesRepeat: [
					| wasEmpty |
					canvas invalidate.
					wasEmpty := (quiescentLists at: Processor lowIOPriority) isEmpty.
					morph drawOn: formCanvas.
					(wasEmpty and: [ (quiescentLists at: Processor lowIOPriority) isNotEmpty ]) ifTrue: [ strandedCount := strandedCount + 1 ].
					Processor yield ].
			workerSemaphore signal ] forkAt: Processor userSchedulingPriority.
		workerSemaphore wait ] ensure: [
			highPriorityRunning := false.
			highPriorityProcess terminate ].
	self assert: strandedCount equals: 0
]

{ #category : 'tests' }
OPRSAthensMorphRenderingTest >> testDrawOnReusesRenderFormResizesAndHandlesReentrancyAndFreedSurface [

	| canvas morph destinationForm formCanvas firstRenderForm secondRenderForm resizedRenderForm freedSurface untouchedForm untouchedCanvas |
	canvas := RSCanvas new.
	canvas add: (RSBox new
			 size: 20;
			 color: Color red;
			 yourself).
	morph := canvas createMorph.
	morph extent: 40 @ 30.
	destinationForm := Form extent: 60 @ 40 depth: 32.
	formCanvas := FormCanvas on: destinationForm.

	morph drawOn: formCanvas.
	firstRenderForm := morph valueOfProperty: #opRenderForm.
	self assert: firstRenderForm class equals: Form.
	self assert: firstRenderForm extent equals: 40 @ 30.

	canvas invalidate.
	morph drawOn: formCanvas.
	secondRenderForm := morph valueOfProperty: #opRenderForm.
	self assert: secondRenderForm identicalTo: firstRenderForm.

	morph extent: 60 @ 40.
	morph drawOn: formCanvas.
	resizedRenderForm := morph valueOfProperty: #opRenderForm.
	self deny: resizedRenderForm identicalTo: firstRenderForm.
	self assert: resizedRenderForm extent equals: 60 @ 40.

	freedSurface := morph surface.
	canvas newAnimation
		duration: 100 milliSeconds;
		onStepDo: [ :progress |
				freedSurface finish.
				freedSurface getHandle beNull ].
	morph drawOn: formCanvas.
	self deny: morph surface identicalTo: freedSurface.
	self deny: morph surface hasBeenFreed description: 'drawOn: should recreate a freed surface before drawing'.

	untouchedForm := Form extent: 60 @ 40 depth: 32.
	untouchedCanvas := FormCanvas on: untouchedForm.
	morph instVarNamed: #isDrawing put: true.
	[ morph drawOn: untouchedCanvas ] ensure: [ morph instVarNamed: #isDrawing put: false ].
	self
		assert: (untouchedForm bits allSatisfy: [ :pixel | pixel = 0 ])
		description: 'Re-entrant drawOn: must return immediately without drawing'
]
