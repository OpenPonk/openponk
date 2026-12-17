# Saving and Exporting

OpenPonk uses **two complementary saving systems**: saving a single project to an `.opp` file, and saving the Pharo application image. Both are important because they save different things.

## Recommended Everyday Workflow

1. **While working:** Save your active project to an `.opp` file (`Ctrl+S` / `Cmd+S` or **Project → Save Project**) at key milestones so you have a portable backup.
2. **When closing OpenPonk:** Save the Pharo image (**Pharo → Save and quit**, **OpenPonk → Close OpenPonk**, or click **Save** when prompted on exit) so your settings, theme, open windows, and recent projects stay exactly as you left them.

## Saving a Project to an `.opp` File

An `.opp` (OpenPonk Project) file is a compact ZIP archive containing one project's models, diagrams, layout, and metadata. It is the standard way to store, back up, submit, version-control in Git, or share a project with teammates and across OpenPonk versions.

### How to Save an `.opp` File

![Project menu with Save Project highlighted](images/menu-save-project.png)

- Click the **Save Project** icon on the project toolbar,
- Press `Ctrl+S` (`Cmd+S` on macOS), or
- Use **Project → Save Project** (or **Project → Save Project as...** to choose a new file name or folder).

### How to Open an `.opp` File

- Open [OpenPonk Project Browser](openponk://action/new-project) and click **Open Project from File...** (area **2** in [Getting Started](getting-started.md)).
- Inside an open project window, click **Project → Open Project...**.
- Drag and drop an `.opp` file from your file manager directly onto the OpenPonk window.

## Saving the Pharo Image (Application State)

OpenPonk runs inside the Pharo environment. Saving the Pharo image stores the entire application state—your settings (such as UI theme, display scaling, and snapping options), open windows and tabs, and closed or unsaved projects listed in **Recent Projects**—into the `.image` and `.changes` files inside your OpenPonk folder.

### How to Save the Pharo Image

![Top Pharo menu bar with Pharo and Save highlighted](images/menu-pharo-save.png)

- In the top Pharo menu bar, choose **Pharo → Save** (`Ctrl+Shift+S` / `Cmd+Shift+S`), **Pharo → Save as...**, or **Pharo → Save and quit**.
- When closing the main OpenPonk window, choose **Save** if prompted (using **OpenPonk → Close OpenPonk** also saves the image and quits).

### Important Limit of Image-Only Saves

Image files are large and tied to your local OpenPonk installation. If you move to another computer, download a newer OpenPonk build, or if the image stops opening, you need `.opp` files to transfer or recover your projects. Keep important projects saved in `.opp` files in addition to saving the Pharo image.

## Comparison: `.opp` File vs. Pharo Image Save

| Feature | `.opp` Project File | Pharo Image Save |
| --- | --- | --- |
| **Saves** | One project (models, diagrams) | Settings, open windows, Recent Projects |
| **Portable** | Yes (computers & versions) | No (local OpenPonk folder only) |
| **Shortcut** | `Ctrl+S` (**Project → Save Project**) | `Ctrl+Shift+S` (**Pharo → Save**) |
| **Use for** | Backups, sharing, submissions | Keeping workspace & preferences on exit |

## Exporting Diagrams (PNG, SVG, PDF)

Open the diagram you want to export and choose **Diagram → Export diagram as...**:

![Diagram Export submenu with Export as PNG highlighted](images/menu-export.png)

![Export diagram as PNG dialog with Export in light theme and Zoom options highlighted](images/export-png-dialog.png)

- **Export as PNG...:** Raster image suitable for slides, documents, and web pages.
  - Set **Zoom %** to control image resolution (for example, `200 %` for crisp printing or high-DPI slides).
  - Toggle **Export in light theme** as needed.
- **Export as SVG...:** Scalable vector graphic that stays sharp at any zoom level. Includes **Export in light theme**.
- **Export as PDF...:** Vector PDF suitable for LaTeX documents and printing. Includes **Export in light theme**.

**Tip:** **Export in light theme** is turned on by default so diagrams stay readable on white pages even when you work in Dark mode. You can change the default in [Settings and Appearance](settings.md) ([Open OpenPonk Settings](openponk://action/settings)).
