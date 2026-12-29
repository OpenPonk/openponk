"
Verifies OpenPonk Spec application backend validation, startup entry point, icon resolution, and project opening convenience helpers.
"
Class {
	#name : 'OPApplicationTest',
	#superclass : 'OPAbstractUITest',
	#category : 'OpenPonk-Spec-Tests-Application',
	#package : 'OpenPonk-Spec-Tests',
	#tag : 'Application'
}

{ #category : 'helpers' }
OPApplicationTest >> averageOpaqueLuminanceOf: aForm [

	| form32 bits opaqueCount luminanceSum |
	form32 := aForm asFormOfDepth: 32.
	form32 unhibernate.
	bits := form32 bits.
	opaqueCount := 0.
	luminanceSum := 0.0.
	1 to: bits size do: [ :index |
			| pixel alpha |
			pixel := bits at: index.
			alpha := pixel bitShift: -24.
			alpha > 16 ifTrue: [
					| red green blue |
					red := ((pixel bitShift: -16) bitAnd: 255) / 255.0.
					green := ((pixel bitShift: -8) bitAnd: 255) / 255.0.
					blue := (pixel bitAnd: 255) / 255.0.
					opaqueCount := opaqueCount + 1.
					luminanceSum := luminanceSum + (Color r: red g: green b: blue) luminance ] ].
	opaqueCount = 0 ifTrue: [ ^ 0.0 ].
	^ luminanceSum / opaqueCount
]

{ #category : 'tests' }
OPApplicationTest >> testCommanderSubmenuGroupAndItemsRouteIconsThroughApplicationIconProvider [

	| customApplication command activator commandItem submenuGroup menu parentItem childItem fallbackGroup fallbackMenu |
	customApplication := OPApplication new.
	OPIconThemeAdapter useUITheme: PharoDarkTheme new during: [
			command := Mock new.
			command stub defaultMenuIconName willReturn: #github.
			command stub defaultMenuItemName willReturn: 'Upload to GitHub'.
			activator := CmdCommandActivator new
				             command: command;
				             yourself.
			activator stub canExecuteCommand willReturn: true.
			activator stub menuItemName willReturn: 'Upload to GitHub'.
			commandItem := CmdCommandMenuItem new
				               activator: activator;
				               yourself.

			submenuGroup := OPWorkbenchToolbarTestNonInlinedMenuGroup new.
			submenuGroup stub iconName willReturn: #github.
			submenuGroup addItem: commandItem.

			menu := SpMenuPresenter newApplication: customApplication.
			submenuGroup buildSpecMenuOn: menu.

			parentItem := menu menuGroups first menuItems first.
			self
				assert: (self averageOpaqueLuminanceOf: parentItem icon) > 0.65
				description: 'Submenu group iconName #github must be adapted through menu application iconProvider'.
			self assert: parentItem subMenu application identicalTo: customApplication.
			childItem := parentItem subMenu menuGroups first menuItems first.
			self
				assert: (self averageOpaqueLuminanceOf: childItem icon) > 0.65
				description: 'Command inside submenu must resolve defaultMenuIconName #github through submenu application iconProvider'.

			fallbackGroup := OPWorkbenchToolbarTestNonInlinedMenuGroup new.
			fallbackGroup stub iconName willReturn: #nonExistentGroupIconXYZ.
			fallbackGroup stub icon willReturn: OPCoreIcons openponkIcon.
			fallbackGroup addItem: commandItem.
			fallbackMenu := SpMenuPresenter newApplication: customApplication.
			fallbackGroup buildSpecMenuOn: fallbackMenu.
			self assert: fallbackMenu menuGroups first menuItems first icon identicalTo: OPCoreIcons openponkIcon ]
]

{ #category : 'tests' }
OPApplicationTest >> testCompositeIconProviderAdaptsDarkSystemIconsAndResetsCache [

	| application compositeProvider systemNames |
	application := OPApplication new.
	compositeProvider := application iconProvider.
	self assert: compositeProvider class identicalTo: SpCompositeIconProvider.
	systemNames := #( #checkBoxOff #github #smallLeftFlush #glamorousAdd ).

	OPIconThemeAdapter useUITheme: PharoLightTheme new during: [
			systemNames do: [ :iconName |
					| lightIcon |
					lightIcon := compositeProvider iconNamed: iconName ifAbsent: [ nil ].
					self assert: lightIcon isForm description: 'System icon must resolve to a Form in light mode'.
					self
						assert: (self averageOpaqueLuminanceOf: lightIcon) < 0.35
						description: 'System icon must remain unadapted dark original in light mode' ] ].

	OPIconThemeAdapter useUITheme: PharoDarkTheme new during: [
			systemNames do: [ :iconName |
					| firstDarkIcon secondDarkIcon resetDarkIcon |
					firstDarkIcon := compositeProvider iconNamed: iconName ifAbsent: [ nil ].
					secondDarkIcon := compositeProvider iconNamed: iconName ifAbsent: [ nil ].
					self assert: firstDarkIcon isForm description: 'System icon must resolve to a Form in dark mode'.
					self assert: (self averageOpaqueLuminanceOf: firstDarkIcon) > 0.65 description: (String streamContents: [ :stream |
								 stream << 'Dark system icon #'.
								 stream << iconName asString.
								 stream << ' must be clearly bright in dark mode' ]).
					self assert: secondDarkIcon identicalTo: firstDarkIcon.
					compositeProvider reset.
					resetDarkIcon := compositeProvider iconNamed: iconName ifAbsent: [ nil ].
					self deny: resetDarkIcon identicalTo: firstDarkIcon ].
			self
				assert: (compositeProvider iconNamed: #smallSave ifAbsent: [ nil ]) isForm
				description: 'Standard Pharo icons must still resolve via StPharoDefaultIconProvider' ]
]

{ #category : 'tests' }
OPApplicationTest >> testCurrentSingletonResetAndUseDuringIsolation [

	| originalCurrent customApplication recreatedApplication |
	originalCurrent := OPApplication current.
	self assert: originalCurrent class identicalTo: OPApplication.
	self assert: OPApplication current identicalTo: originalCurrent.

	customApplication := OPApplication new.
	OPApplication use: customApplication during: [
			self assert: OPApplication current identicalTo: customApplication.
			self
				should: [
						OPApplication use: OPApplication new during: [
								self deny: OPApplication current identicalTo: customApplication.
								Error signal: 'simulated error' ] ]
				raise: Error.
			self assert: OPApplication current identicalTo: customApplication.
			OPApplication resetCurrent.
			recreatedApplication := OPApplication current.
			self assert: recreatedApplication class identicalTo: OPApplication.
			self deny: recreatedApplication identicalTo: customApplication ].

	self assert: OPApplication current identicalTo: originalCurrent
]

{ #category : 'tests' }
OPApplicationTest >> testEntryPointsShareOPApplicationCurrent [

	| customApplication browserWindow project workbench stylePresenter |
	customApplication := OPApplication new.
	browserWindow := nil.
	workbench := nil.
	project := OPProject named: 'Shared App Project'.
	OPApplication use: customApplication during: [
			[
				browserWindow := OPProjectBrowser open.
				self assert: browserWindow presenter application identicalTo: customApplication.

				workbench := OPWorkbench openProject: project.
				self assert: workbench application identicalTo: customApplication.

				stylePresenter := OPNotationStylePresenter forPlugin: OPTestPlugin new.
				self assert: stylePresenter application identicalTo: customApplication ] ensure: [
					browserWindow ifNotNil: [ browserWindow close ].
					workbench ifNotNil: [ workbench withWindowDo: [ :eachWindow | eachWindow close ] ] ] ]
]

{ #category : 'tests' }
OPApplicationTest >> testIconProviderAlternateThemeLookupDoesNotEvictDarkSystemIconMappings [

	| openPonkProvider absentSentinel formMapping darkFormSet darkForm1x secondDarkFormSet |
	openPonkProvider := OPIconProvider new.
	absentSentinel := Object new.
	formMapping := ScalingCanvas classPool at: #FormMapping.
	darkFormSet := nil.
	darkForm1x := nil.

	[
		OPIconThemeAdapter useUITheme: PharoDarkTheme new during: [
				darkFormSet := openPonkProvider iconFormSetNamed: #github ifAbsent: [ absentSentinel ].
				darkForm1x := darkFormSet asForm.
				self
					assert: (formMapping includesKey: darkForm1x)
					description: 'Dark-adapted system icon must register in ScalingCanvas FormMapping' ].

		OPIconThemeAdapter useUITheme: PharoLightTheme new during: [
				self assert: (openPonkProvider iconFormSetNamed: #github ifAbsent: [ absentSentinel ]) identicalTo: absentSentinel.
				self
					assert: (formMapping includesKey: darkForm1x)
					description: 'Light process-local override lookup must not evict dark system icon FormMapping' ].

		OPIconThemeAdapter useUITheme: PharoDarkTheme new during: [
				secondDarkFormSet := openPonkProvider iconFormSetNamed: #github ifAbsent: [ absentSentinel ].
				self assert: secondDarkFormSet identicalTo: darkFormSet ].

		OPDiagramTheme announceThemeChanged.
		self
			deny: (formMapping includesKey: darkForm1x)
			description: 'OPThemeChanged must reset OPIconProvider and unregister ScalingCanvas FormMapping' ] ensure: [
		openPonkProvider reset ]
]

{ #category : 'tests' }
OPApplicationTest >> testIconProviderFormSetAdaptsDarkSystemIcons2xAndCleansUpScalingCanvasMapping [

	| openPonkProvider absentSentinel formMapping existingSystemKey existingSystemValue darkForms1x customDarkTheme customDarkForms1x |
	openPonkProvider := OPIconProvider new.
	absentSentinel := Object new.
	formMapping := ScalingCanvas classPool at: #FormMapping.
	existingSystemKey := Smalltalk ui icons iconNamed: #smallSave.
	existingSystemValue := formMapping at: existingSystemKey ifAbsent: [ nil ].
	darkForms1x := OrderedCollection new.
	customDarkForms1x := OrderedCollection new.

	[
		self assert: (openPonkProvider iconFormSetNamed: nil ifAbsent: [ absentSentinel ]) identicalTo: absentSentinel.
		self
			assert: (openPonkProvider iconFormSetNamed: #nonExistentOpenPonkIconXYZ ifAbsent: [ absentSentinel ])
			identicalTo: absentSentinel.
		self
			assert: (openPonkProvider iconFormSetNamed: #openponkIcon ifAbsent: [ absentSentinel ])
			identicalTo: (OPCoreIcons formSetAt: #openponkIcon ifAbsent: [ nil ]).

		OPIconThemeAdapter
			useUITheme: PharoLightTheme new
			during: [ self assert: (openPonkProvider iconFormSetNamed: #github ifAbsent: [ absentSentinel ]) identicalTo: absentSentinel ].

		OPIconThemeAdapter useUITheme: PharoDarkTheme new during: [
				OPIconProvider darkAdaptedSystemIconNames do: [ :iconName |
						| formSet form1x form2x |
						formSet := openPonkProvider iconFormSetNamed: iconName ifAbsent: [ absentSentinel ].
						self assert: formSet class identicalTo: FormSet.
						form1x := formSet asForm.
						form2x := formSet asFormAtScale: 2.
						darkForms1x add: form1x.
						self assert: form2x extent equals: form1x extent * 2.
						self assert: (openPonkProvider iconNamed: iconName ifAbsent: [ nil ]) identicalTo: form1x.
						self assert: (formMapping at: form1x ifAbsent: [ nil ]) identicalTo: form2x.
						self assert: (self averageOpaqueLuminanceOf: form1x) > 0.65 description: '1x dark-adapted system icon must be bright'.
						self assert: (self averageOpaqueLuminanceOf: form2x) > 0.65 description: '2x dark-adapted system icon must be bright' ] ].

		customDarkTheme := PharoDarkTheme new.
		customDarkTheme stub textColor willReturn: Color yellow.
		OPIconThemeAdapter useUITheme: customDarkTheme during: [
				OPIconProvider darkAdaptedSystemIconNames do: [ :iconName |
						| formSet form1x form2x |
						formSet := openPonkProvider iconFormSetNamed: iconName ifAbsent: [ absentSentinel ].
						form1x := formSet asForm.
						form2x := formSet asFormAtScale: 2.
						customDarkForms1x add: form1x.
						self assert: (formMapping at: form1x ifAbsent: [ nil ]) identicalTo: form2x ] ].

		OPDiagramTheme announceThemeChanged.
		darkForms1x do: [ :oldForm |
				self
					deny: (formMapping includesKey: oldForm)
					description: 'OPThemeChanged must unregister previous dark system icon forms from FormMapping' ].
		customDarkForms1x do: [ :oldForm |
				self
					deny: (formMapping includesKey: oldForm)
					description: 'OPThemeChanged must unregister previous custom dark system icon forms from FormMapping' ].

		OPIconThemeAdapter useUITheme: PharoDarkTheme new during: [
				| formSet form1x |
				formSet := openPonkProvider iconFormSetNamed: #github ifAbsent: [ absentSentinel ].
				form1x := formSet asForm.
				self assert: (formMapping includesKey: form1x) description: 'Dark #github 1x form must be registered before reset'.
				openPonkProvider reset.
				self
					deny: (formMapping includesKey: form1x)
					description: 'OPIconProvider reset must unregister tracked dark system icon forms from FormMapping' ].
		existingSystemValue ifNotNil: [
			self assert: (formMapping at: existingSystemKey ifAbsent: [ nil ]) identicalTo: existingSystemValue ] ] ensure: [
		openPonkProvider reset ]
]

{ #category : 'tests' }
OPApplicationTest >> testIconProviderResolvesStandardOpenPonkNilAndAbsentIcons [

	| compositeProvider openPonkProvider standardIcon openPonkIcon absentSentinel |
	compositeProvider := OPApplication new iconProvider.
	openPonkProvider := OPIconProvider new.
	absentSentinel := Object new.

	self assert: compositeProvider class identicalTo: SpCompositeIconProvider.
	self assert: (compositeProvider iconNamed: nil ifAbsent: [ absentSentinel ]) identicalTo: absentSentinel.
	self assert: (openPonkProvider iconNamed: nil ifAbsent: [ absentSentinel ]) identicalTo: absentSentinel.

	standardIcon := compositeProvider iconNamed: #glamorousInspect ifAbsent: [ absentSentinel ].
	self deny: standardIcon identicalTo: absentSentinel.

	openPonkIcon := compositeProvider iconNamed: #openponkIcon ifAbsent: [ absentSentinel ].
	self assert: openPonkIcon class identicalTo: Form.
	self assert: (openPonkProvider iconNamed: #openponkIcon ifAbsent: [ absentSentinel ]) class identicalTo: Form.

	self assert: (compositeProvider iconNamed: #nonExistentOpenPonkIconXYZ ifAbsent: [ absentSentinel ]) identicalTo: absentSentinel.
	self assert: (openPonkProvider iconNamed: #nonExistentOpenPonkIconXYZ ifAbsent: [ absentSentinel ]) identicalTo: absentSentinel
]

{ #category : 'tests' }
OPApplicationTest >> testOpenProjectOnModelOpensWorkbenchWithNamedProject [

	| existingWindows model workbench |
	existingWindows := (self currentWorld submorphs select: [ :each | each isSystemWindow ]) asIdentitySet.
	model := OPTestContainerModel new
		         name: 'Sample Model';
		         yourself.
	OPPluginRegistry setDefault: (OPPluginRegistry new
			 add: OPTestPlugin new;
			 yourself).
	[
		workbench := OPProject openOnModel: model.
		self assert: workbench class identicalTo: OPWorkbench.
		self assert: workbench projectController project name equals: 'Sample Model'.
		self assertCollection: workbench projectController project models hasSameElements: { model } ] ensure: [
			OPPluginRegistry resetDefault.
			self currentWorld submorphs do: [ :each |
				(each isSystemWindow and: [ (existingWindows includes: each) not ]) ifTrue: [ each delete ] ] ]
]

{ #category : 'tests' }
OPApplicationTest >> testPaletteCommanderAndTreeCommandsRouteIconsThroughApplicationIconProvider [

	| customApplication palette diagramController initializer boundaryEntry toolbar projectMenu newModelItem fallbackMenu fallbackCommand fallbackActivator fallbackGroup createCommand tree specCommand |
	customApplication := OPApplication new.
	fallbackGroup := nil.
	OPIconThemeAdapter useUITheme: PharoDarkTheme new during: [
			palette := OPPalette newApplication: customApplication.
			diagramController := OPTestDiagramController new.
			initializer := OPPaletteInitializer new
				               palette: palette;
				               diagramController: diagramController;
				               yourself.
			boundaryEntry := (initializer allCommonItemsByName at: OPBoundaryController paletteItemName) value.
			self
				assert: (self averageOpaqueLuminanceOf: boundaryEntry icon) > 0.65
				description: 'Boundary palette entry icon #checkBoxOff must be adapted through palette application iconProvider'.

			toolbar := OPWorkbenchToolbar newApplication: customApplication.
			projectMenu := toolbar projectMenu.
			newModelItem := (projectMenu menuGroups flatCollect: #menuItems) detect: [ :each | each name = 'New model...' ].
			self
				assert: (self averageOpaqueLuminanceOf: newModelItem icon) > 0.65
				description: 'CmdCommandActivator must resolve defaultMenuIconName #glamorousAdd through menu application iconProvider'.

			fallbackCommand := Mock new.
			fallbackCommand stub defaultMenuIconName willReturn: #nonExistentCommandIconXYZ.
			fallbackCommand stub defaultMenuIcon willReturn: OPCoreIcons openponkIcon.
			fallbackCommand stub defaultMenuItemName willReturn: 'Fallback Action'.
			fallbackActivator := CmdCommandActivator new
				                     command: fallbackCommand;
				                     yourself.
			fallbackActivator stub canExecuteCommand willReturn: true.
			fallbackActivator stub menuItemName willReturn: 'Fallback Action'.
			fallbackMenu := SpMenuPresenter newApplication: customApplication.
			fallbackMenu addGroup: [ :group |
					fallbackGroup := group.
					fallbackActivator buildSpecMenuOn: group ].
			self assert: fallbackGroup menuItems first icon identicalTo: OPCoreIcons openponkIcon.

			tree := OPProjectTree newApplication: customApplication.
			createCommand := OPCreateDiagramCommand new
				                 context: tree;
				                 yourself.
			specCommand := createCommand asSpecCommand.
			self assert: specCommand iconProvider identicalTo: customApplication iconProvider.
			self
				assert: (self averageOpaqueLuminanceOf: specCommand icon) > 0.65
				description: 'OPProjectTreeCommand asSpecCommand must resolve #glamorousAdd through context application iconProvider' ]
]

{ #category : 'tests' }
OPApplicationTest >> testStartOpensProjectBrowserWindow [

	| existingWindows application browserWindow |
	existingWindows := (self currentWorld submorphs select: [ :each | each isSystemWindow ]) asIdentitySet.
	application := OPApplication new.
	browserWindow := nil.
	[
		browserWindow := application start.
		self assert: browserWindow presenter class identicalTo: OPProjectBrowser.
		self assert: browserWindow presenter application identicalTo: application ] ensure: [
			browserWindow ifNotNil: [ browserWindow close ].
			self currentWorld submorphs do: [ :each |
				(each isSystemWindow and: [ (existingWindows includes: each) not ]) ifTrue: [ each delete ] ] ]
]

{ #category : 'tests' }
OPApplicationTest >> testUseBackendRejectsNonMorphicBackend [

	self should: [ OPApplication new useBackend: #Gtk with: nil ] raise: Error
]
