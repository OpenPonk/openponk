# Troubleshooting

Solutions for the most common issues when working with OpenPonk.

## OpenPonk Stops Responding

If OpenPonk freezes or stops responding to clicks:

1. Press `Alt + .` (Windows/Linux) or `Cmd + .` (macOS) several times. Use the period key (`.`) on the main keyboard, **not** on the numeric keypad.
2. This interrupts a stuck operation and may open a Pharo debugger window.
3. Close the debugger window and save your work to an `.opp` file (**Project → Save Project**).

## Text or Icons Look Too Small, Too Large, or Blurry

On high-DPI screens (4K, Retina, or 125%–200% OS display scaling), open the **Display Scaling Tool**:

![Display Scaling Tool (OPZoomer) dialog](images/display-scaling.png)

- Direct link: [Open Display Scaling Tool](openponk://action/zoomer) (menu: **OpenPonk → Settings → Display zoom / scaling tool**).
- Select a target zoom percentage from the dropdown and click **Apply Zoom**.
- If you move OpenPonk to a monitor with different scaling, click **Refresh** first and then apply your preferred zoom.

## Keyboard Shortcuts Do Not Respond

Canvas shortcuts (`Delete`, `F2`, `Ctrl+H`, `+`/`-`, and arrow keys) work only when the diagram canvas has keyboard focus.

- Left-click once inside the diagram drawing area (even if mouse hover already reacts) and press the shortcut again.
- See [Keyboard and Mouse Shortcuts](shortcuts.md) for all verified bindings.

## Elements Disappeared from a Diagram

Check **Project Tree** in the top-left corner of the workbench:

- **The element is still in Project Tree:** It is only hidden on the current diagram. Open **Diagram → Show/Hide Elements** and check the element to show it again.
- **The element is missing from Project Tree too:** It was removed from the model. Press `Ctrl+Z` (`Cmd+Z` on macOS) or click the **Undo history** arrow on the top toolbar to restore it.

See [Projects, Models, and Diagrams](projects-models-diagrams.md) for the difference between **Hide** and **Remove from model**.

## Checking for a New Version

Inside any project window, click **OpenPonk → Check for new version**:

![OpenPonk menu with Check for new version highlighted](images/menu-check-version.png)

The **OpenPonk version info** dialog compares your current build with the latest official release and latest nightly build and links to the download pages. Before switching to a newer build, save all your projects as `.opp` files (see [Saving and Exporting](saving-and-exporting.md)).

## Reporting Bugs

If you find a bug or crash:

- Report core platform issues at [github.com/OpenPonk/openponk/issues](https://github.com/OpenPonk/openponk/issues).
- For notation-specific problems, open an issue in the corresponding repository under [github.com/OpenPonk](https://github.com/OpenPonk).

Include these details to help fix the issue faster:

1. Your operating system and OpenPonk build version (from **OpenPonk → Check for new version**).
2. Step-by-step instructions to reproduce the issue.
3. A screenshot or `.opp` file showing the problem, if possible.
4. Any error message or debugger stack trace if an error dialog appeared.
