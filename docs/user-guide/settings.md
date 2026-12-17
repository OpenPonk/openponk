# Settings and Appearance

To open all OpenPonk preferences, use **OpenPonk → Settings** inside any project window, or click [Open OpenPonk Settings](openponk://action/settings).

![OpenPonk menu with Settings highlighted](images/menu-settings.png)

You can also adjust the most common appearance options directly in the **Quick Setup** bar at the bottom of [Getting Started](getting-started.md).

## Appearance and Theme

| Setting | Default | Description |
| --- | --- | --- |
| **User interface theme** | Light / Dark | Visual theme for Pharo and OpenPonk windows. |
| **Always use light diagram canvas** | Off | Keeps diagram canvases light in Dark mode. |
| **Always export diagrams in light theme** | On | Exports PNG, SVG, and PDF in light theme. |
| **Open Project Browser on startup** | On | Opens the Project Browser automatically when OpenPonk starts with no windows open. |
| **Editor Layout Style** | Palette on left | Places **Palette** on the left or right. |

Quick theme switches inside OpenPonk:

- [Switch to Light Theme](openponk://action/theme/light) (menu: **OpenPonk → Settings → User interface theme**)
- [Switch to Dark Theme](openponk://action/theme/dark) (menu: **OpenPonk → Settings → User interface theme**)

## Display Scaling (Hi-DPI Monitors)

- **Display zoom / scaling tool:** Opens **Zoomer: Display Scaling** (`OPZoomer`) so you can adjust display scaling on 4K, Retina, or scaled monitors.
- Quick action: [Open Display Scaling Tool](openponk://action/zoomer) (menu: **OpenPonk → Settings → Display zoom / scaling tool**).

![Display Scaling Tool (OPZoomer) dialog](images/display-scaling.png)

Choose a target zoom percentage from the dropdown and click **Apply Zoom**. If you move OpenPonk to another monitor with different scaling, click **Refresh** first.

## Canvas Navigation and Snapping

| Setting | Default | Description |
| --- | --- | --- |
| **Prevent moving away from canvas content** | Off | Keeps diagram content in view (new diagrams). |
| **Shapes checked for drag snapping** | `10` | Nearby shapes checked (`0` disables snapping). |
| **Margin for drag snapping** | `5` | Alignment snap distance in pixels. |

To turn off snapping for a single drag without changing settings, hold `Alt` while dragging (see [Working with Diagrams](working-with-diagrams.md)).

## Notation-Specific Settings

- **OntoUML Element Styles:** Customize stereotype colors for OntoUML diagrams.
  - [Open OntoUML Element Styles](openponk://action/ontouml-styles) (menu: **OpenPonk → Settings → OntoUML Element Styles**).
- **OntoUML Verifications:** Enable or disable individual OntoUML model verification rules.
  - [Open OntoUML Verifications Settings](openponk://action/settings/ontoumlVerifications) (menu: **OpenPonk → Settings → OntoUML Verifications**).
- **OntoUML Anti-patterns:** Enable or disable individual OntoUML anti-pattern detection rules.
  - [Open OntoUML Anti-patterns Settings](openponk://action/settings/ontoumlAntipatterns) (menu: **OpenPonk → Settings → OntoUML Anti-patterns**).
- **BPMN Validations:** Enable or disable individual BPMN validation rules.
  - [Open BPMN Validations Settings](openponk://action/settings/bpmnValidations) (menu: **OpenPonk → Settings → BPMN Validations**).

## OpenPonk Development

- **OpenPonk Development → Enable Development Mode** (default: Off): Adds Pharo developer menus and inspector shortcuts (`Ctrl+I` / `Ctrl+Shift+I`) for inspecting internal models and controllers. Most users can keep this off.
- Quick action: [Open OpenPonk Development Settings](openponk://action/settings/op-dev) (menu: **OpenPonk → Settings → OpenPonk Development**).
