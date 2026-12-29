# Working with Diagrams

This chapter covers everyday diagram editing tools shared across all OpenPonk notations.

## Adding Elements from the Palette

The **Palette** sits on the left or right side of the canvas (you can change the side in [Settings and Appearance](settings.md)).

1. Click a **node tool** in the palette and left-click on the canvas (or inside a valid container element) to place it.
2. Click a **connection tool** in the palette, left-click the source element, and then left-click the target element.
3. Press `Esc` (or click **Select** at the top of the palette) to return to normal selection mode.

### Notes and Boundaries

Every diagram palette includes two diagram-only tools:

- **Note:** Adds a text comment box on the diagram.
- **Boundary:** Adds a visual grouping rectangle around elements.

Notes and boundaries belong only to the current diagram and do not alter your underlying domain model.

## Quick-Create Adornments

In supported notations (such as UML Class Editor, OntoUML UFO-A, ER Diagram, FSM, and Markov Chains), selecting a node displays small icon buttons (**adornments**) next to its border. Click an adornment to quickly create a related element or connection without moving back to the palette.

![Selected class showing quick-create adornments next to its right border](images/quick-create-adornments.png)

## Selecting Elements

- **Select one element:** Left-click it.
- **Select or deselect multiple elements:** Hold `Ctrl` (`Cmd` on macOS) and left-click each element.
- **Box (marquee) select:** Left-drag on empty canvas space to draw a rectangle around all elements you want to select.
- **Clear selection:** Left-click empty canvas space.

## Panning and Zooming

### Panning (Moving Around the Canvas)

- **Right-drag** anywhere on the canvas.
- Press the **Arrow keys** (hold `Shift + Arrow` to scroll 4× faster).
- Drag the canvas scrollbars.

### Zooming

- Scroll the **mouse wheel** up to zoom in or down to zoom out.
- Press `+` or `-` on the main keyboard or numeric keypad.
- Use the **Zoom bar** at the bottom of the canvas:
  - **`-`**: Zoom out.
  - **`100%`**: Reset zoom to 100%.
  - **`+`**: Zoom in.
  - **Zoom to Fit**: Scale and center the view so all diagram elements fit inside the canvas.

## Moving, Drag Snapping, and Resizing

- **Move:** Drag a selected element. When multiple elements are selected, dragging any of them moves the entire selection together.
- **Drag snapping:** While dragging, elements automatically snap to align horizontally or vertically with nearby elements.
  - Hold `Alt` while dragging to turn snapping off temporarily.
  - To change snapping tolerance or turn snapping off permanently, edit **Shapes checked for drag snapping** (`0` disables snapping) and **Margin for drag snapping** in [Settings and Appearance](settings.md).
- **Resize:** Select a resizable element and drag its border or corner handles. Hold `Shift` while dragging to preserve the element's aspect ratio.

## Routing Connections (Waypoints)

Select any connection line to reveal its routing handles:

![Selected connection showing midpoint handle, waypoint handle, and automatic border attach point](images/diagram-editing.png)

- **Add a bend point (waypoint):** Click or drag a small **midpoint handle** on a line segment.
- **Move a bend point:** Drag an existing waypoint handle to reshape the path.
- **Remove a bend point:** Either drag the waypoint nearly onto the straight line between its two neighboring points, or **right-click** the waypoint handle and click **Remove point**.
- **Straighten the entire connection:** Right-click any waypoint handle and click **Straighten line**.
- **Border attachment:** Where a line meets an element's border is calculated automatically toward the nearest waypoint (or toward the opposite element when there are no waypoints). Add or move a waypoint to change which side of an element the line attaches to.

## Coloring Elements

Right-click one or more selected elements to customize visual colors:

- **Fill color**
- **Stroke color**
- **Font color**

Choose a color from the menu or pick **Default** to restore the active theme color.

## Editing Properties and Renaming

- Select any element to view and edit its fields in the **Properties** panel on the right.
- Press `F2` (or right-click → **Rename**) to jump straight into the element's name field in **Properties** with the current text selected.

## Undo and Redo

Undo and Redo track edits across the **entire open project** (all models and diagrams):

- Click **Undo** (`Ctrl+Z` / `Cmd+Z`) or **Redo** (`Ctrl+Y` or `Ctrl+Shift+Z`; `Cmd+Y` / `Cmd+Shift+Z` on macOS) in the top toolbar.
- Click the small **down-arrow** next to **Undo** or **Redo** to open **Undo history** or **Redo history** and undo or redo several steps in one click.

## Automatic Layouts

To arrange elements automatically, open **Diagram → Layout** and choose a layout:

![Diagram Layout submenu with Hierarchical highlighted](images/menu-layout.png)

- **Hierarchical:** Layered top-to-bottom layout well suited for directed flows and inheritance trees.
- **Tree:** Standard tree layout.
- **Dominance Tree:** Dominance-based hierarchy layout.
- **Grid:** Compact grid arrangement.
- **Notation-specific layouts:** Notations such as BPMN and BORM add specialized layout commands to this menu.

Every automatic layout is a single undoable step, so press `Ctrl+Z` (`Cmd+Z`) if you prefer your previous positions.
