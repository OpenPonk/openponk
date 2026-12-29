# Keyboard and Mouse Shortcuts

**Platform note:** On Windows and Linux, use `Ctrl`. On macOS, use `Cmd` in place of `Ctrl`.

**Canvas focus note:** Canvas shortcuts (`Delete`, `F2`, `Ctrl+H`, `+`/`-`, and arrow keys) require focus inside the diagram canvas. If a canvas shortcut does not react, left-click once on the canvas area.

## Project and Window Shortcuts

| Shortcut | Action | Menu / Button |
| --- | --- | --- |
| `Ctrl+S` | Save Project (`.opp` file) | **Project → Save Project** |
| `Ctrl+Z` | Undo last action | **Undo** |
| `Ctrl+Y` / `Ctrl+Shift+Z` | Redo action | **Redo** |
| `F1` | Open User Guide (active notation) | **OpenPonk → User Guide** / **`?`** |
| `Esc` | Switch back to **Select** tool | **Select** in palette |

## Diagram Canvas and Element Shortcuts

| Shortcut | Action | Notes |
| --- | --- | --- |
| `Delete` | Remove from model | All diagrams (undoable) |
| `Ctrl+H` | Hide element(s) | Current diagram only |
| `F2` | Rename element | Focuses name in **Properties** |
| `Arrow keys` | Pan the canvas | Smooth scroll |
| `Shift + Arrow` | Pan faster | 4× faster scroll |
| `+` / `-` | Zoom in / out | Main keyboard or numpad |

## Mouse Actions and Modifiers

| Mouse Action | Result |
| --- | --- |
| `Left-click` | Select element (or click empty canvas to deselect) |
| `Ctrl + Left-click` | Add or remove element from current selection |
| `Left-drag` (empty canvas) | Box-select (marquee) multiple elements |
| `Left-drag` (on element) | Move selected element(s) with drag snapping |
| `Alt + Left-drag` | Move element(s) without drag snapping |
| `Shift + Left-drag` (resize handle) | Resize element while preserving aspect ratio |
| `Right-drag` | Pan (drag) the diagram canvas |
| `Mouse wheel` | Zoom in or zoom out |
| `Right-click` (element) | Context menu (Rename, Hide, Remove, Colors) |
| `Right-click` (waypoint) | Waypoint menu (**Remove point**, **Straighten line**) |

## Pharo Environment Shortcuts

| Shortcut | Action |
| --- | --- |
| `Ctrl+Shift+S` | Save Pharo image (**Pharo → Save**) |
| `Alt + .` / `Cmd + .` | Interrupt frozen operation (main keyboard `.`, not numpad) |

## Development Mode Shortcuts

These shortcuts work only when **Enable Development Mode** is turned on in [Settings and Appearance](settings.md):

| Shortcut | Action |
| --- | --- |
| `Ctrl+I` | Inspect selected element's Pharo model |
| `Ctrl+Shift+I` | Inspect selected element's controller |
