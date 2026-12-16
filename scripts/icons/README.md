# OpenPonk Hi-DPI Icon Pipeline & Style Guide

Canonical guide for authoring, previewing, exporting, and wiring `1×` / `2×` Hi-DPI icons across OpenPonk repositories.

Every icon in OpenPonk is stored as a canonical vector source under `<repo>/assets/icons/<selector>.svg` and compiled into its repository's `OPIcons` subclass as embedded `1×` and `2×` Base64 PNG methods (`*Contents` and `*2xContents`), backed by `FormSet` and `ScalingCanvas` `FormMapping`.

---

## 1. Visual Style Tokens (Approved Baseline)

All icons must sit comfortably next to Pharo 14's `svgPack` icons (`#smallSave`, `#smallUndo`, `#smallRedo`, `#home`, `#package`, `#github`, `#checkBoxOff`) on both Pharo Light (`#F0F0F0`) and Pharo Dark (`#2D2D2D`).

### Geometry & Pixel Alignment
- **Standard UI icons (trees, Project Browser, Show/Hide, menus, toolbars, droplists, square palette buttons):**
  - `viewBox="0 0 16 16" width="16" height="16"` → exports `16×16` (`1×`) and `32×32` (`2×`).
  - Safe content box: `1.5..14.5` (filled badges/circles may reach `1..15`).
- **Dual palette-only wide icons (`*PaletteIcon`, `poolPalette`, `lanePalette`):**
  - `viewBox="0 0 32 16" width="32" height="16"` → exports `32×16` (`1×`) and `64×32` (`2×`).
  - Safe content box: `1.5..30.5` × `1.5..14.5`.
  - Used **only** inside `initializePalette:` (never in Project Tree, Show/Hide, or droplists).
- **Desktop / About logo (`OPCoreIcons>>#logo` / `#logoFormSet`):**
  - `width="425" height="147"` → exports `425×147` (`1×`) and `850×294` (`2×`).
- **Strokes & corners:**
  - Primary stroke: `1.5` (`1.2–1.35` for dense inner details), `stroke-linecap="round"`, `stroke-linejoin="round"`.
  - Subtle corner radii (`rx="1.1"`–`"1.75"`) on rounded boxes; sharp corners where notation semantics require them (e.g., ERD entities/relations, BPMN gateways).
  - Snap horizontal/vertical strokes to the pixel grid (`1px` centered on `.5`, `1.5px` on `.75`, `2px` on integers) for razor-sharp `1×` rasterization.
  - Transparent background only — **zero** white backgrounds or white outer halos (enforced by `build-icons.mjs export` and `OPIconsTest>>#testAllProductionIconsHaveNoWhiteMatteHalo`).

### Color Palette & Dark-Mode Rules
- **Monochrome icons** (auto-tinted in Dark themes by `OPIconThemeAdapter`):
  - Use **pure neutral charcoal `#1F1F1F`** (`R = G = B`, HSV saturation `0.00`, luminance `0.122`) or `#000000`.
  - **Important:** Do **not** use blue-tinted grays like `#1F2328` — `OPIconThemeAdapter>>#isMonochromeDarkForm:` tests HSV saturation `> 0.15`, and `#1F2328` has HSV saturation `0.225`, which disables automatic dark tinting.
- **Dark-colored icons** (brand/checkbox icons using `darkColoredIconAt:fromContents:contents2x:`):
  - Brand blue: `#0063A8` (`logo`, `openponkIcon`)
  - Neutral frame ink (automatically lifted to crisp light gray in Dark mode): `#484848` (`opCheckAllIcon`, `propertiesIcon`)
- **Flat/duotone colored icons** (mid-luminance `L ≈ 0.45–0.65`, readable verbatim on both `#F0F0F0` and `#2D2D2D`):
  - Neutral slate chrome (frames, magnifiers, trays): `#708299`
  - Primary blue accent (actions, `+`/`−`/`1:1`, checkmarks): `#3B82D6`
  - Positive green accent (checkmarks, export): `#2FA35B`
  - Warm amber/ochre (nodes, folders, warm magnifier, new star): `#D18D38` / `#C4883C` / `#DFA02C`
  - Crimson red accent (zoom out): `#D6524B`
  - Purple accent (import arrow, matches Pharo undo/redo): `#8E63B5`
- **Notation palette conventions:**
  - Monochrome notations (`ERD`, `BPMN`, `petrinets`, `fsm-editor`, `markov-chains`, plus BORM black links and DEMO black links/actor): pure neutral `#1F1F1F`.
  - UML (`class-editor`): unified OpenPonk UML blue `#2EA3EC`.
  - BORM (`borm-editor`): mid-luminance blue/green/amber/red (`#4A90E2`, `#3EB368`, `#F0C14B`, `#D6524B`) for nodes/participants.
  - DEMO (`DEMO`): `#E04F47` / `#F26D65` transaction red, `#1F1F1F` + `#8C97A4` (`darkColoredIconAt:`) for `scopeOfInterest16Icon`, and explicit `-dark.svg` slate fills (`#525860`, `#434952`, `#565D66`) with `#F0F0F0` strokes for gray-filled shapes.
  - OntoUML (`ontouml-profile`): brand blue/orange (`#2D3B87` / `#EF551F` light, `#658AD4` / `#EF551F` explicit `-dark.svg`).
- **Optional explicit dark SVG overrides (`<selector>-dark.svg`):**
  - Use for brand icons (`OntoUMLIcons>>#ontoumlIcon`) or filled neutral-gray notation shapes (`OPDemoEditorIcons>>#compositeActor16Icon`, `#compositeTransaction16Icon`, `#facts16Icon`, `#multipleCompositeTransaction16Icon`) when hand-tuned dark colors clearly outperform `darkColoredIconAt:` in `preview.html`. (`OPCoreIcons>>#logo` and `#openponkIcon` additionally enforce `hslSaturation <= 0.68` and `lightness <= 0.90` in `OPIconsTest`.)

---

## 2. Node.js Build & Preview Pipeline

### Setup (Once)
Requires Node.js (`v18+`). Installs `@resvg/resvg-js` locally (gitignored under `scripts/icons/node_modules/`):

```bash
npm install --prefix openponk/scripts/icons
```

### Preview Icons (Mandatory Visual Review Before Compiling)
- **Standalone new-icon mode** (4 columns + optional sibling icons from the same repo):
  ```bash
  node openponk/scripts/icons/build-icons.mjs preview \
    --svg <draftSvgDir> \
    --compare-with <repo>/assets/icons \
    --out <scratchDir>/preview.html \
    --only myNewElementIcon \
    --dark-text '#FFFFFF'
  ```
- **Migration mode** (7 columns comparing exported originals against redesigned SVGs):
  ```bash
  node openponk/scripts/icons/build-icons.mjs preview \
    --orig <origDir> \
    --svg <draftSvgDir> \
    --out <scratchDir>/preview.html \
    --dark-colored logo,openponkIcon,opCheckAllIcon,propertiesIcon \
    --dark-text '#FFFFFF'
  ```
  *(In PowerShell, always quote `'#FFFFFF'` so `#` is not treated as a comment.)*

### Export Approved SVGs to Manifest JSON
Copy approved SVGs into `<repo>/assets/icons/<selector>.svg`, then run:

```bash
node openponk/scripts/icons/build-icons.mjs export \
  --svg <repo>/assets/icons \
  --out <scratchDir>/manifest.json \
  --class OPMyNotationIcons
```

Add `--only sel1,sel2`, `--dark-colored sel1,sel2`, `--png-dir <dir>`, or `--singular` (for `OPBPMNIcon`-style instance-side `*Content`/`*2xContent` registries) as needed. `export` validates exact logical dimensions (`16×16`, `32×16`, or `425×147`) and zero white-matte halo pixels on both `1×` and `2×`, then prints a ready-to-run Pharo Playground command.

---

## 3. Importing Icons into Pharo (`OPIconImporter`)

`OPIconImporter` (`OpenPonk-DevTools`, tag `Icons`) compiles the getter, `*Contents`, `*2xContents` (and optional `*DarkContents` / `*Dark2xContents`) directly into the target `OPIcons` subclass and resets its icon cache.

### From a `build-icons.mjs export` Manifest
```smalltalk
"Import all icons from manifest into a class-side OPIcons subclass"
OPIconImporter
	importManifest: '/path/to/manifest.json' asFileReference
	into: OPMyNotationIcons.

"Import a subset of selectors"
OPIconImporter
	importManifest: '/path/to/manifest.json' asFileReference
	into: OPCoreIcons
	selectors: #( opDiagramIcon opSelectIcon ).

"Instance-side singular convention (e.g. OPBPMNIcon: *Content / *2xContent)"
OPIconImporter new
	targetClass: OPBPMNIcon;
	useInstanceSideSingularConvention;
	importManifest: '/path/to/manifest.json' asFileReference.
```

### Manual Fallback Without Node.js (Inkscape / Figma PNG Pair)
If Node.js is unavailable, export `16×16` (`1×`) and `32×32` (`2×`) transparent PNGs directly from your vector editor and import them in a Pharo Playground:

```smalltalk
"Standard monochrome or colored icon"
OPIconImporter
	importIcon: #myElementIcon
	from1xFile: '/path/to/myElementIcon-1x.png' asFileReference
	file2x: '/path/to/myElementIcon-2x.png' asFileReference
	into: OPMyNotationIcons.

"Dark-colored brand/frame icon"
OPIconImporter
	importDarkColoredIcon: #myBrandIcon
	from1xFile: '/path/to/myBrandIcon-1x.png' asFileReference
	file2x: '/path/to/myBrandIcon-2x.png' asFileReference
	into: OPMyNotationIcons.

"Explicit dark override (4 PNGs)"
OPIconImporter
	importIcon: #myBrandIcon
	from1xFile: '/path/to/light-1x.png' asFileReference
	file2x: '/path/to/light-2x.png' asFileReference
	dark1xFile: '/path/to/dark-1x.png' asFileReference
	dark2xFile: '/path/to/dark-2x.png' asFileReference
	into: OPMyNotationIcons.
```

---

## 4. Wiring Recipes

### a) New Diagram Element (ViewModel + Optional Wide Palette Variant)
1. Author `<repo>/assets/icons/myElementIcon.svg` (`16×16`), preview, export, and import into `OPMyNotationIcons`.
2. Return the `16×16` `Form` from the ViewModel (used by Project Tree, Show/Hide, and Spec 2 lists; `ScalingCanvas` automatically uses the registered `2×` `Form` at scale 2):
   ```smalltalk
   OPMyElementViewModel >> icon
   	^ OPMyNotationIcons myElementIcon
   ```
3. In `OPMyDiagramController>>#initializePalette:`, pass `icon: OPMyNotationIcons myElementIcon` — or, only when the notation uses wide `32×16` palette icons (e.g., ERD shapes, BPMN Pool/Lane), author a separate `myElementPaletteIcon.svg` (`32×16`) and wire it **exclusively** inside `initializePalette:`.

### b) New Feature / Menu / Toolbar Command
- **Commander context-menu commands (`CmdCommand` subclasses):** Return a real 2-scale `FormSet` so `MenuItemMorph>>#iconFormSet:` renders natively at any integer scale:
  ```smalltalk
  OPMyRoassalShapeCommand >> defaultMenuIconFormSet
  	^ OPCoreIcons
  		  formSetAt: #opShowLabelsIcon
  		  ifAbsent: [ FormSet form: OPCoreIcons opShowLabelsIcon ]
  ```
- **Spec 2 toolbars / buttons / menus (`SpToolbarButtonPresenter`, `SpButtonPresenter`, `SpMenuItemPresenter`):** Always pass the `1×` `Form` (`OPCoreIcons myActionIcon` or `self application iconNamed: #myActionIcon`). Never pass a `FormSet` to Spec 2 presenters; `OPIcons` and `OPIconProvider` register the `1× -> 2×` mapping in `ScalingCanvas` automatically.

### c) New Notation Plugin
1. Create an `OPIcons` subclass (`OPMyNotationIcons`, tag `Icons`), store canonical SVGs in `<repo>/assets/icons/*.svg`, and import via `OPIconImporter`.
2. Return the plugin's `16×16` icon from `OPMyNotationPlugin>>#icon`:
   ```smalltalk
   OPMyNotationPlugin >> icon
   	^ OPMyNotationIcons myNotationIcon
   ```
3. Add a notation-local icon test verifying every selector in `OPMyNotationIcons` provides a `FormSet` with `{ 16@16 . 32@32 }` (or `{ 32@16 . 64@32 }` for palette-only wide variants), registers in `ScalingCanvas` `FormMapping`, has zero white-matte halos, and (for monochrome icons) achieves Dark luminance `> 0.65` at both `1×` and `2×`. In full-ecosystem runs (`OpenPonkPlugins`), `OPIconsTest` (`OpenPonk-Core-Tests`) also automatically enforces these `1×`/`2×` `FormSet`, `FormMapping`, size-normalization, halo, and dark-readability invariants across every loaded production `OPIcons` subclass (including instance-side `OPBPMNIcon`).
