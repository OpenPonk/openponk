# Getting Started

OpenPonk ([openponk.org](https://openponk.org)) is an open-source modeling platform developed at FIT CTU for creating and working with conceptual and software engineering diagrams.

If you are reading this guide inside OpenPonk, you can use the **Quick Setup** bar at the bottom of this page to switch UI themes, adjust light canvas or export defaults (in Dark mode), and open the display scaling tool. For all preferences, see [Settings and Appearance](settings.md).

## Opening the Project Browser

The **OpenPonk Project Browser** is the main starting window for creating and opening projects. It opens automatically when you start OpenPonk with no windows open (you can turn this off with the **Open Project Browser on startup** checkbox or in [Settings and Appearance](settings.md)).

- In the top Pharo menu bar, click **OpenPonk**.
- Inside an open project window, click **OpenPonk → New project**.
- Inside this guide: [Open OpenPonk Project Browser](openponk://action/new-project).

![OpenPonk button in the top Pharo menu bar](images/menu-world-openponk.png)

![OpenPonk Project Browser areas labeled 1 to 6](images/project-browser.png)

- **1. Recent Projects:** Projects saved inside the Pharo image; select one and click **Open Selected Recent**.
- **2. Open Project from File...:** Load an existing `.opp` project file from disk.
- **3. Quick Start:** Pick a modeling notation on the left and an empty template or built-in example on the right.
- **4. Project Name & Create Project:** Name the new project and click **Create Project** (or press `Enter`).
- **5. Startup, Settings & User Guide:** Toggle **Open Project Browser on startup**, or open **Settings...** and **User Guide** from the top bar.
- **6. Interactive Tips:** Browse short tips with quick action buttons below the top bar.

## Creating a New Project

1. Open [OpenPonk Project Browser](openponk://action/new-project).
2. Under **Quick Start** (**3**), select a notation in the left list (for example, **UML Class Editor**, **BPMN**, **ER Diagram**, or **OntoUML UFO-A**).
3. Select an empty template in the right list (for example, **Empty UML Class Diagram**).
4. Type a name in the project name field (**4**).
5. Click **Create Project** (or press `Enter` in the project name field).

## Opening a Built-In Example

Every notation includes ready-made example projects under **Quick Start**. Select a notation, pick an example from the template list, and click **Create Project**.

You can also open a few common examples directly from this guide:

- [Open UML Rich Class Example](openponk://template/OPUmlClassEditorPlugin/Rich%20Class) (or select **UML Class Editor → Rich Class** in **Quick Start**).
- [Open BPMN Order Fulfillment Example](openponk://template/OPBPMNPlugin/Order%20Fulfillment) (or select **BPMN → Order Fulfillment** in **Quick Start**).
- [Open ER Diagram Order Management Example](openponk://template/OPErdPlugin/Order%20Management%20ERD) (or select **ER Diagram → Order Management ERD** in **Quick Start**).

## Opening an Existing Project

- **From Recent Projects (1):** In [OpenPonk Project Browser](openponk://action/new-project), select a project stored in the image and click **Open Selected Recent**.
- **From an `.opp` file (2):** Click **Open Project from File...** in [OpenPonk Project Browser](openponk://action/new-project), or use **Project → Open Project...** inside an open project window.
- **Drag and drop:** Drag an `.opp` file from your file manager directly onto the OpenPonk window.

See [Saving and Exporting](saving-and-exporting.md) to learn how `.opp` project files and Pharo image saves work together.

## Main Workbench Areas

When a project is open, the workbench window is divided into six areas:

![OpenPonk Workbench areas labeled 1 to 6](images/workbench-overview.png)

| Area | What It Does |
| --- | --- |
| **1. Top Toolbar** | Save, Undo/Redo with history arrows, **OpenPonk** / **Project** / **Model** / **Diagram** menus, and **`?`** (`F1`). |
| **2. Project Tree** | Shows all models and model elements in the project (top-left). |
| **3. Diagrams** | Lists all diagrams grouped by model; double-click to open (bottom-left). |
| **4. Palette** | Holds **Select** (`Esc`), notation tools, **Note**, and **Boundary**. |
| **5. Canvas & Zoom Bar** | Drawing area with `-`, `100%`, `+`, and **Zoom to Fit** along the bottom. |
| **6. Properties** | Form for viewing and editing the selected element's properties (right). |

## Opening This User Guide Anytime

- Press `F1` inside any project window (jumps straight to the active notation chapter when available).
- Click the **`?`** button at the right end of the project toolbar.
- Use **OpenPonk → User Guide** inside a project window, **Help → OpenPonk User Guide** in the top Pharo bar, or **User Guide** in **OpenPonk Project Browser**.
- Read the online version in your web browser at [openponk.org/docs/user](https://openponk.org/docs/user/).

## Next Steps

- Learn the project structure and **Delete vs. Hide** in [Projects, Models, and Diagrams](projects-models-diagrams.md).
- Learn drawing, snapping, routing, and layouts in [Working with Diagrams](working-with-diagrams.md).
- Learn `.opp` project saving, Pharo image saving, and PNG/SVG/PDF export in [Saving and Exporting](saving-and-exporting.md).
- Keep [Keyboard and Mouse Shortcuts](shortcuts.md) handy while modeling.
