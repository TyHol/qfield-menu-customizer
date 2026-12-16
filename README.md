# QField Menu Customizer

A QField app-wide plugin for hiding menu entries you never use.

Latest release: **[v0.1](https://github.com/TyHol/qfield-menu-customizer/releases/latest)**

## Install
<img width="150" height="150" alt="QR code for the v0.1 install link" src="install_qr_qfield-menu-customizer-v0.1.png" />

**From a link:** in QField, open **Settings → Plugins → Install plugin from URL** and paste the link below, or scan the QR code:

```
https://github.com/TyHol/qfield-menu-customizer/releases/download/v0.1/qfield-menu-customizer-v0.1.zip
```

**By copying files:** download `qfield-menu-customizer-v0.1.zip` from the [release page](https://github.com/TyHol/qfield-menu-customizer/releases/latest) and unzip it into a `qfield-menu-customizer` folder inside QField's `plugins` directory. To find that directory, open *About QField* and tap the app location label at the bottom.

Then enable **Menu Customizer** in Plugin Manager.

To build the zip yourself, run `./package.ps1`. It writes `dist/qfield-menu-customizer-v<version>.zip`.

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
