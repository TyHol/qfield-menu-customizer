# QField Menu Customizer

A QField app-wide plugin for hiding menu entries you never use.

## Install

You can install it either way:

- **From a zip:** run `./package.ps1`, which builds `dist/qfield-menu-customizer-v<version>.zip`. Host the zip somewhere (for example a GitHub release). In QField, open **Plugin Manager → Install plugin from URL** and give it the zip's URL.
- **By copying files:** copy `main.qml`, `metadata.txt` and `icon.svg` into a `qfield-menu-customizer` folder inside QField's `plugins` directory. To find that directory, open *About QField* and tap the app location label at the bottom.

Then enable **Menu Customizer** in Plugin Manager.

## Use

1. Tap the plugin's gear (configure) button in Plugin Manager.
2. Untick the entries you want hidden. A change takes effect the next time that menu opens.
3. **Show all** brings everything back.

These menus are covered:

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

## How it works

The plugin walks QField's object tree from `iface.mainWindow()` to find every menu, then hooks each menu's `aboutToShow`. Hidden entries are shrunk to zero height and made transparent. Their `visible` and `enabled` bindings are left alone, so QField's own show/hide and permission logic keeps working. Your choices are saved in the `qfieldMenuCustomizer` settings category.

## Limitations

- **Settings can't be hidden** from Main Menu. Settings is the way back to Plugin Manager if you hide that entry.
- **Language changes reset choices.** Entries are matched by their displayed text, so after switching QField's language you have to pick them again.
- **Restart after disabling.** If you disable the plugin, restart QField to fully restore the menus.
- **Hiding Add Bookmark has a side effect.** In Map Canvas Options it also collapses the buttons other plugins add to the top of that menu, because QField sizes that row from the Add Bookmark entry.
- **Not covered:** the per-field menus in the attribute form, and the map toolbars and buttons.
