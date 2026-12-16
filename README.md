# QField Menu Customizer

A QField app-wide plugin for hiding the menu entries, map buttons and editing tools you never use, including buttons other plugins add. Keep different sets of choices as profiles and switch between them.

Latest release: **[v0.3](https://github.com/TyHol/qfield-menu-customizer/releases/latest)**

## Install
<img width="150" height="150" alt="image" src="https://github.com/user-attachments/assets/4be715ac-22cc-4970-8963-828142ad264c" />


**From a link:** in QField, open **Settings → Plugins → Install plugin from URL** and paste the link below, or scan the QR code:

```
https://github.com/TyHol/qfield-menu-customizer/releases/download/v0.3/qfield-menu-customizer-v0.3.zip
```

Then enable **Menu Customizer** in Plugin Manager.


## Use

1. Tap the plugin's gear (configure) button in Plugin Manager.
2. The dialog lists everything as a tree with three branches: **App**, **This project** and **Plugins**. Tap a menu or group to see its entries, and untick what you want hidden. A group's box hides or shows all its entries at once, and the group shows how many are hidden. Menus change the next time they open. Buttons and tools change straight away.
3. **Show all** shows everything the profile and the open project hide. **Hide all** hides every entry in the tree except Main Menu's Settings.

Some entries have a note:

- *Not seen yet in this QField version*: the entry is in a menu QField only makes when you open it, such as a field's menu. It's listed so you can hide it in advance. Once you've opened that menu, the tree shows the entries it really has, including any that a new QField release added.
- *Not found in this QField version*: the plugin looked for this button and couldn't find it. One example is QFieldCloud in a build without it.
- *Not loaded now*: a hidden plugin button whose plugin isn't loaded. It's still hidden when the plugin comes back.

### The tree

**App** holds QField's own menus, buttons and tools. These choices are saved in the profile.

Menus:

- Main Menu
- Map Canvas Options (long-press the map). It includes **Identified Feature**, the sub-menu for each feature where you long-pressed. The *Identified features* entry hides all those sub-menus at once.
- Positioning Options
- Navigation Options
- Feature Menu
- Feature List Menu
- Feature Form Menu
- Show Features
- **Field Menu**, opened by the ⋮ button beside a text or attachment field in the attribute form: Copy Text, Paste Text, Scan Code, Take a photo, Take a video, Record an audio clip, Attach a file, Attach a gallery item, Draw a sketch
- **Related Feature Menu**, opened by the ⋮ button beside a related feature: Open Form, Copy Feature Attributes, Print Atlas Feature to PDF, Delete Feature

Hidden entries can leave dividers that are doubled up or sit at the top or bottom of a menu. The plugin collapses those.

Buttons and tools:

- **Map Buttons**: the search bar, the positioning button, and the measure tool's elevation profile button
- **Location Marker Buttons**, the ring of buttons that opens when you tap your location on the map: Lock the coordinate cursor to your location, Lock the map to your location, Add a bookmark at your location, Copy your location, Show position information, Tracking, and the Features here button in the middle
- **Destination Marker Buttons**, the ring that opens when you tap the navigation destination: Clear destination, Always show the precise view
- **Side Panel Buttons**, in the top row of the side panel that the menu button opens: Measure, 3D view, Print, QFieldCloud
- **Digitizing Tools**, the drawer at the top left while digitizing: COGO digitizing, Snapping, Topological editing, Freehand digitizing, Snap to common angle
- **COGO Operations**, the bar shown while COGO digitizing is on: XYZ Parameters, Distance/Angle from Point, Circles Intersection
- **Geometry Editing Tools**, the buttons shown while editing a feature's geometry: Vertex Tool, Split Tool, Reshape Tool, Erase Tool, Fill Ring Tool

**This project** holds the menus QField builds from the open project, so their entries change from project to project:

- Print, which lists the layouts
- Print Atlas Feature(s)
- Paste Into Layer, which lists the layers
- Sensors

These choices are saved for that project only, whichever profile is in use. Print layouts and sensors appear here once QField has loaded them. Layers to paste into appear once that menu has been opened.

**Plugins** holds buttons that other plugins add, grouped by where they are:

- on the map, below the search bar
- in the top row of Map Canvas Options
- in the side panel, after QField's own buttons

Each button is named by its text, or otherwise by its plugin's folder. These choices are saved in the profile. Buttons that a plugin adds later, for example when a project opens, are listed and hidden as they appear.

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

## How it works

The plugin walks QField's object tree from `iface.mainWindow()` to find every menu, then hooks each menu's `aboutToShow`. Hidden entries are shrunk to zero height and made transparent. Their `visible` and `enabled` bindings are left alone, so QField's own show/hide and permission logic keeps working.

Some menus don't exist until they're needed. A field's menu is made with its attribute form, and Map Canvas Options makes a sub-menu for each feature you long-press. The plugin watches the window's popup layer (`Overlay.overlay`). That layer gets each menu's popup just before the menu shows, so the plugin hooks the menu at that point. Until you open such a menu, the tree lists its entries from a list of QField's entries built into the plugin. Entries the plugin has seen are remembered for each QField version. All this relies on QField opening menus inside its own window, as it does now. The check script below tests that.

Buttons and tools have no text, so they're found by icon or object name. Digitizing tools are only looked for inside the digitizing drawer, and ring buttons only inside rings, because some of those icons are used elsewhere too. The others are found anywhere. A hidden button is shrunk to zero size, which takes it out of its drawer or bar. The search bar and ring buttons are faded out and disabled instead. QField sets the search bar's size, and a ring spaces its buttons by how many it has.

QField sizes the row of plugin buttons at the top of Map Canvas Options from Add Bookmark, and keeps it while the row holds any buttons. So when all the row's buttons are hidden, or Add Bookmark is, the plugin sizes the row itself. An empty row and the divider under it take no room.

Plugin buttons are found in the three places that QField's `iface.addItemTo…Toolbar()` puts them, and the plugin keeps watching those places. A button is known by its place and its icon file (plugin folder and file name). A button with no icon is known by its text.

Everything is saved in the `qfieldMenuCustomizer` settings category:

- `profileList` (JSON) and `defaultProfile`: the profiles
- `projectChoices` (JSON): each project's choices, by project file path
- `seenEntries` (JSON): entries seen in menus made when needed, and the QField version they were seen in

## Checking a new QField release

`tests/check_qfield.py` checks a QField source checkout for everything the plugin relies on:

- the menu titles and entry texts it matches
- the icons and object names it finds buttons by
- the places plugins add buttons
- how QField makes and opens its menus

Most of this list is read from `main.qml`. Point the script at the source of a new release, for example a checkout of its tag:

```
python tests/check_qfield.py path/to/QField
```

Without a path, it uses `QFIELD_SRC`, then a `QField` folder next to this repo. It lists anything missing and exits with 1. In the app, the *Not found* and *Not seen yet* notes show the same kind of problem.

## Tests

`tests/qml` runs `main.qml` outside QField. It uses stand-ins for the parts of QField the plugin touches:

- menus made at startup, and menus made when needed
- map, side panel, tool and plugin buttons
- the project, the clipboard and file access

It goes through every feature with real taps, and fails on any failed check, QML warning or JavaScript error.

```
pip install PySide6-Essentials
python tests/qml/run_tests.py
```

If PySide6 is installed outside site-packages, set `PYSIDE6_DIR` to the folder that contains it. Set `MENU_CUSTOMIZER_SHOTS` to a folder to save screenshots of the dialogs.

## Limitations

- **Settings can't be hidden** from Main Menu. Settings is the way back to Plugin Manager if you hide that entry.
- **Language changes reset menu choices.** Menu entries, including This project's, are matched by their displayed text. After switching QField's language you have to pick them again. Button, tool and plugin choices are kept.
- **Restart after disabling.** If you disable the plugin, restart QField to fully restore the menus and buttons.
- **Hidden ring buttons leave a gap.** A ring keeps the places of its hidden buttons.
- **Hiding the positioning button also hides Positioning Options**, because you open that menu by long-pressing the button.
- **Hiding every entry in a field's menu leaves its ⋮ button**, which then opens an empty menu.
- **A hidden COGO operation or geometry editing tool can still open.** COGO digitizing and geometry editing start with the one you used last, even if it's hidden. Pick another to switch.
- **Entries that plugins add to QField's menus** are listed under that menu in App, by their text, and saved in the profile. They aren't listed under Plugins.
- **This project's choices stay on this device.** They aren't included in profile exports. They're tied to the project file's path, so a project in a different folder, such as one downloaded again elsewhere, starts with no choices.
- **A plugin button you hide and show again keeps the size it had** when the plugin first found it, until QField restarts.
- **Files only in the project folder.** QField lets plugins read and write files only inside the open project's folder. To import a file from elsewhere, move it there, or open it in another app and paste its text.
- **Not covered:** the zoom buttons (QField has its own setting for these), the navigation button, the 3D view's buttons, and the digitizing toolbar along the bottom.