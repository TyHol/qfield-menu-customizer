# QField Menu Customizer

A QField app-wide plugin for hiding the menu entries and editing tools you never use. Keep different sets of choices as profiles and switch between them.

Latest release: **[v0.2](https://github.com/TyHol/qfield-menu-customizer/releases/latest)**

## Install
<img width="150" height="150" alt="QR code for the v0.2 install link" src="install_qr_qfield-menu-customizer-v0.2.png" />

**From a link:** in QField, open **Settings → Plugins → Install plugin from URL** and paste the link below, or scan the QR code:

```
https://github.com/TyHol/qfield-menu-customizer/releases/download/v0.2/qfield-menu-customizer-v0.2.zip
```

**By copying files:** download `qfield-menu-customizer-v0.2.zip` from the [release page](https://github.com/TyHol/qfield-menu-customizer/releases/latest) and unzip it into a `qfield-menu-customizer` folder inside QField's `plugins` directory. To find that directory, open *About QField* and tap the app location label at the bottom.

Then enable **Menu Customizer** in Plugin Manager.

To build the zip yourself, run `./package.ps1`. It writes `dist/qfield-menu-customizer-v<version>.zip`.

## Use

1. Tap the plugin's gear (configure) button in Plugin Manager.
2. Untick the entries you want hidden. Menus change the next time they open, and tools change straight away.
3. **Show all** ticks every entry in the profile. **Hide all** unticks every entry except Main Menu's Settings.

### Profiles

A profile is one set of choices. Pick a profile from the drop-down at the top of the dialog: it's put in use and the ticks below edit it. QField starts with the **default** profile, marked *(default)* in the drop-down. Another profile you pick stays in use until QField restarts.

The **⋮** menu next to the drop-down has:

- **New profile…**: starts with every entry shown.
- **Duplicate…**: a copy of the current profile.
- **Rename…**
- **Set as default**: QField starts with this profile from now on.
- **Delete…**: the last profile can't be deleted. Deleting the default makes the first remaining profile the default.
- **Export…**: the current profile or all of them. **Copy to clipboard** always works. **Save file in project folder** and, on Android and iOS, **Send file…** need a project open.
- **Import…**: paste exported text, or open an exported file from the open project's folder. Text Export copied is filled in for you. Imported profiles are added: one whose name is taken gets a number, as in *Survey (2)*.

When you upgrade from 0.1, your choices so far become *Profile 1*.

### What's covered

These menus:

- Main Menu
- Map Canvas Options (long-press the map)
- Positioning Options
- Navigation Options
- Feature Menu
- Feature List Menu
- Feature Form Menu
- Show Features
- Paste Into Layer
- Print
- Sensors

When hidden entries leave dividers that are doubled up or sit at the top or bottom of a menu, the plugin collapses them.

These tools:

- **Digitizing Tools**, the drawer at the top left while digitizing: COGO digitizing, Snapping, Topological editing, Freehand digitizing, Snap to common angle
- **COGO Operations**, the bar shown while COGO digitizing is on: XYZ Parameters, Distance/Angle from Point, Circles Intersection
- **Geometry Editing Tools**, the buttons shown while editing a feature's geometry: Vertex Tool, Split Tool, Reshape Tool, Erase Tool, Fill Ring Tool

## How it works

The plugin walks QField's object tree from `iface.mainWindow()` to find every menu, then hooks each menu's `aboutToShow`. Hidden entries are shrunk to zero height and made transparent. Their `visible` and `enabled` bindings are left alone, so QField's own show/hide and permission logic keeps working.

Tool buttons have no text, so they're found by icon: digitizing tools only inside the digitizing drawer (some of those icons are used elsewhere too), COGO operations and geometry editing tools anywhere. A hidden tool is shrunk to zero size, which takes it out of its drawer or bar.

Profiles are saved in the `qfieldMenuCustomizer` settings category, under `profileList` (JSON) and `defaultProfile`.

## Tests

`tests/qml` runs `main.qml` outside QField, with stand-ins for the parts of QField it uses (menus, tool buttons, project, clipboard and file access). It goes through every feature with real taps, and fails on any failed check, QML warning or JavaScript error.

```
pip install PySide6-Essentials
python tests/qml/run_tests.py
```

If PySide6 is installed outside site-packages, set `PYSIDE6_DIR` to the folder that contains it. Set `MENU_CUSTOMIZER_SHOTS` to a folder to save screenshots of the dialogs.

## Limitations

- **Settings can't be hidden** from Main Menu. Settings is the way back to Plugin Manager if you hide that entry.
- **Language changes reset menu choices.** Menu entries are matched by their displayed text, so after switching QField's language you have to pick them again. Tool choices are kept.
- **Restart after disabling.** If you disable the plugin, restart QField to fully restore the menus and tools.
- **Hiding Add Bookmark has a side effect.** In Map Canvas Options it also collapses the buttons other plugins add to the top of that menu, because QField sizes that row from the Add Bookmark entry.
- **A hidden COGO operation or geometry editing tool can still open.** COGO digitizing and geometry editing start with the one you used last, even if it's hidden. Pick another to switch.
- **Files only in the project folder.** QField lets plugins read and write files only inside the open project's folder. To import a file from elsewhere, move it there, or open it in another app and paste its text.
- **Not covered:** the per-field menus in the attribute form, and the other map buttons.
