"
Validates modal dialog configuration, lazy content generation, and file writing during file export.
"
Class {
	#name : 'OPExportFileDialogTest',
	#superclass : 'OPAbstractUITest',
	#category : 'OpenPonk-Spec-Tests-Dialogs',
	#package : 'OpenPonk-Spec-Tests',
	#tag : 'Dialogs'
}

{ #category : 'tests' }
OPExportFileDialogTest >> testExportBlockExecutedWhenFileSelected [

	| mockPresenter executed tempFile storedAction capturedNotification expectedNotification |
	executed := false.
	storedAction := nil.
	capturedNotification := nil.
	tempFile := FileSystem memory root / 'test.txt'.

	mockPresenter := Mock new.
	(StSaveFilePresenter stub newApplication: OPApplication current) willReturn: mockPresenter.
	mockPresenter stub title: Any.
	mockPresenter stub extensions: Any named: Any.
	mockPresenter stub nameText: Any.
	(mockPresenter stub okAction: Any) will: [ :action | storedAction := action ].
	mockPresenter stub openModal will: [ storedAction value: tempFile ].

	[
		[
			OPExportFileDialog
				exportBlock: [
						executed := true.
						'sample content' ]
				defaultFileName: 'test.txt'
				extensions: #( txt )
				named: 'Text files'
				title: 'Export Text' ]
			on: ProvideAnswerNotification
			do: [ :notification |
					capturedNotification := notification messageText.
					notification resume: true ].

		expectedNotification := String streamContents: [ :stream |
				                        stream << 'Exported to '.
				                        stream << tempFile pathString.
				                        stream cr.
				                        stream cr.
				                        stream << 'Click to open location' ].
		self assert: executed description: 'Export block must be executed when file is chosen'.
		self assert: tempFile exists description: 'Export file must be created'.
		self assert: tempFile contents equals: 'sample content'.
		self assert: capturedNotification equals: expectedNotification ] ensure: [ tempFile ensureDelete ]
]

{ #category : 'tests' }
OPExportFileDialogTest >> testExportBlockNotExecutedWhenDialogCanceled [

	| mockPresenter executed |
	executed := false.

	mockPresenter := Mock new.
	(StSaveFilePresenter stub newApplication: OPApplication current) willReturn: mockPresenter.
	mockPresenter stub title: Any.
	mockPresenter stub extensions: Any named: Any.
	mockPresenter stub nameText: Any.
	mockPresenter stub okAction: Any.
	mockPresenter stub openModal.

	[
		OPExportFileDialog
			exportBlock: [
					executed := true.
					'sample content' ]
			defaultFileName: 'test.txt'
			extensions: #( txt )
			named: 'Text files'
			title: 'Export Text' ]
		on: ProvideAnswerNotification
		do: [ :notification | notification resume: true ].

	self deny: executed description: 'Export block must not be executed when dialog is dismissed without confirmation'
]

{ #category : 'tests' }
OPExportFileDialogTest >> testExportDiagramDialogLightThemeOptionAndRasterDialogInheritance [

	| originalSetting dialog rasterDialog tempFile capturedFile capturedTheme capturedZoom |
	originalSetting := OPDiagramTheme alwaysExportLightTheme.
	[
		OPDiagramTheme alwaysExportLightTheme: true.
		dialog := OPExportDiagramDialog new.
		self assert: dialog exportLightThemeCheckBox label equals: 'Export in light theme'.
		self assert: dialog shouldExportInLightTheme description: 'Checkbox must initialize from alwaysExportLightTheme = true'.
		self assert: dialog defaultLayout class identicalTo: SpBoxLayout.

		capturedFile := nil.
		capturedTheme := nil.
		tempFile := FileSystem memory root / 'diagram.svg'.
		dialog okAction: [ :file :theme |
				capturedFile := file.
				capturedTheme := theme ].
		dialog stub selectedEntry willReturn: nil.
		dialog confirmed.
		self assert: capturedFile identicalTo: nil.

		dialog stub selectedEntry willReturn: tempFile.
		OPDiagramTheme use: OPDiagramTheme dark during: [
				dialog confirmed.
				self assert: capturedFile equals: tempFile.
				self assert: capturedTheme isLight description: 'Checked light-theme option must export in light theme'.

				dialog exportLightThemeCheckBox state: false.
				dialog confirmed.
				self assert: capturedTheme isDark description: 'Unchecked light-theme option must use active dark theme' ].

		OPDiagramTheme alwaysExportLightTheme: false.
		rasterDialog := OPExportDiagramRasterDialog new.
		self
			deny: rasterDialog shouldExportInLightTheme
			description: 'Raster dialog must initialize checkbox from alwaysExportLightTheme = false'.
		capturedZoom := nil.
		capturedTheme := nil.
		rasterDialog okAction: [ :file :zoom :theme |
				capturedFile := file.
				capturedZoom := zoom.
				capturedTheme := theme ].
		rasterDialog stub selectedEntry willReturn: tempFile.
		rasterDialog zoomText text: '200'.
		OPDiagramTheme use: OPDiagramTheme dark during: [
				rasterDialog confirmed.
				self assert: capturedZoom equals: 2.0.
				self assert: capturedTheme isDark description: 'Unchecked raster dialog must pass current dark theme' ] ] ensure: [
		OPDiagramTheme alwaysExportLightTheme: originalSetting ]
]

{ #category : 'tests' }
OPExportFileDialogTest >> testExportImageDialogLayoutAndInvalidZoomFallback [

	| dialog window capturedFile capturedZoom tempFile |
	dialog := OPExportDiagramRasterDialog new.
	self assert: dialog defaultLayout class identicalTo: SpBoxLayout.

	window := dialog open.
	[
		self assert: dialog zoomText adapter isNotNil description: 'Open export image dialog must build zoomText in its layout'.
		dialog zoomText text: '12a345'.
		self assert: dialog zoomText text equals: '1234'.
		self assert: dialog zoomText adapter widget getText asString equals: '1234' ] ensure: [ window close ].

	capturedFile := nil.
	capturedZoom := nil.
	tempFile := FileSystem memory root / 'diagram.png'.
	dialog okAction: [ :file :zoom |
			capturedFile := file.
			capturedZoom := zoom ].
	dialog stub selectedEntry willReturn: tempFile.
	dialog zoomText text: 'abc'.
	self assert: dialog zoomText text equals: ''.
	dialog confirmed.
	self assert: capturedFile equals: tempFile.
	self assert: capturedZoom equals: RSCamera new scale
]

{ #category : 'tests' }
OPExportFileDialogTest >> testExportImageDialogZoomInputAndConfirmation [

	| dialog capturedFile capturedZoom tempFile |
	dialog := OPExportDiagramRasterDialog new.
	self assert: dialog zoomLabel label equals: 'Zoom: '.
	self assert: dialog zoomPercentageLabel label equals: ' %'.
	self assert: dialog zoomText text equals: '100'.

	capturedFile := nil.
	capturedZoom := nil.

	tempFile := FileSystem memory root / 'diagram.png'.
	dialog okAction: [ :file :zoom |
			capturedFile := file.
			capturedZoom := zoom ].

	dialog stub selectedEntry willReturn: nil.
	dialog confirmed.
	self assert: capturedFile identicalTo: nil.

	dialog stub selectedEntry willReturn: tempFile.
	dialog zoomText text: '150'.
	dialog confirmed.
	self assert: capturedFile equals: tempFile.
	self assert: capturedZoom equals: 1.5.

	dialog zoomText text: '0'.
	dialog confirmed.
	self assert: capturedZoom equals: RSCamera new scale
]

{ #category : 'tests' }
OPExportFileDialogTest >> testExportImageDialogZoomInputWidthAccommodatesFourDigits [

	| dialog zoomConstraint |
	dialog := OPExportDiagramRasterDialog new.
	zoomConstraint := dialog optionsLayout constraintsFor: dialog zoomText.
	self assert: zoomConstraint width >= 48 description: 'Zoom input width must fit four-digit percentages'
]
