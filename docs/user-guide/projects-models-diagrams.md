# Projects, Models, and Diagrams

OpenPonk separates your underlying data from its visual layout using three levels: **Project**, **Model**, and **Diagram**.

## The Three-Level Hierarchy

- **Project:** The top-level container opened in one OpenPonk workbench window and saved into one `.opp` file. A single project can contain multiple independent models.
- **Model:** Stores the actual domain elements, their properties, and their relationships without visual positions or colors. Add another model to the current project with **Project → New model...**.
- **Diagram:** A visual view of one model. One model can have multiple diagrams, and each diagram can display all elements or only a selected subset.

Because diagrams share the same underlying model, editing an element's properties or renaming it updates that element everywhere it appears in that model.

## Using Project Tree and Diagrams Panels

- **Project Tree** (top-left): Browse all models and elements in the project. Right-click an item to **Create empty diagram**, **Rename**, or **Remove** (some notations add extra model actions here).
- **Diagrams** (bottom-left): Double-click any diagram to open its tab. Right-click a diagram to **Open diagram**, **Copy diagram...**, **Rename diagram**, or **Delete diagram**.
- **Rename the project:** Use **Project → Rename Project...**.
- **Close the project:** Use **Project → Close Project** to close the current project window without quitting OpenPonk.

## Delete (Remove from Model) vs. Hide

Deleting and hiding are two very different actions:

| Action | Shortcut / Menu | Effect |
| --- | --- | --- |
| **Remove from model** | `Delete` / right-click → **Remove from model** | Deletes from model and **every** diagram. |
| **Hide** | `Ctrl+H` / right-click → **Show/hide → Hide** | Hides on **current diagram only**; stays in model. |

**Tip:** Removing an element with `Delete` runs directly without a confirmation popup and is recorded in Undo history. Press `Ctrl+Z` (`Cmd+Z` on macOS) if you removed an element by mistake.

## Showing and Hiding Elements on a Diagram

To control which elements of a model appear on the active diagram, open **Diagram → Show/Hide Elements**:

![Diagram menu with Show/Hide Elements highlighted](images/menu-show-hide.png)

![Show and Hide Elements dialog](images/show-hide-elements.png)

The **Show / Hide Elements** window has two tabs:

- **By dependency:** Check or uncheck individual elements. When you show an element that depends on another element (for example, a relationship connecting two classes), required dependencies are included automatically.
- **By type:** Show or hide whole categories of elements at once.

## Merging Projects and Models

OpenPonk provides two merge commands under the **Project** menu:

![Project menu with Merge with project highlighted](images/menu-project-merge.png)

- **Project → Merge with project...:** Selects another `.opp` file and imports its models and diagrams into your currently open project.
- **Project → Merge all models/diagrams:** Combines multiple models or multiple diagrams of the same notation inside the current project into a single model and diagram.
  - This menu item appears only when a loaded notation supports model merging (currently **UML Class Editor** and **OntoUML UFO-A**).
  - Merging models and diagrams is **irreversible** and cannot be undone. Save a backup `.opp` file first (see [Saving and Exporting](saving-and-exporting.md)).
