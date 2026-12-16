import QtQuick
import QtQuick.Controls
import org.qfield

// Test driver: plays QField (main window, menus, map and side panel buttons,
// digitizing drawer, COGO operations bar, geometry editors toolbar, the places
// plugins put buttons, a feature form, project, clipboard), loads ../../main.qml
// and runs it through every feature. Run via run_tests.py.
// Each function in `steps` runs after the previous one, 450 ms apart, so
// popups can open and close in between.
ApplicationWindow {
    id: root
    width: 420; height: 820
    visible: true

    property var toasts: []
    function displayToast(msg) { toasts.push(String(msg)) }

    property alias ifaceObj: ifaceStub
    property alias projectObj: projectStub
    property alias platformObj: platformStub

    readonly property string themed: "qrc:/themes/qfield/nodpi/"

    QtObject {
        id: ifaceStub
        signal loadProjectEnded()
        function mainWindow() { return root }
    }
    QtObject {
        id: projectStub
        property string fileName: ""
        property string homePath: ""
    }
    QtObject {
        id: platformStub
        property int capabilities: 64
        property string clip: ""
        property var sent: []
        function copyTextToClipboard(t) { clip = t }
        function getTextFromClipboard() { return clip }
        function sendDatasetTo(p) { sent.push(p) }
    }

    Menu {
        id: mainMenu
        title: "Main Menu"
        MenuItem { text: "Measure Tool" }
        MenuItem { text: "Print to PDF" }
        MenuSeparator {}
        MenuItem { id: settingsItem; text: "Settings"; icon.source: iconDir + "/ic_tune_white_24dp.svg" }
        MenuItem { text: "Plugin Manager" }
        MenuSeparator {}
        MenuItem { text: "About QField" }
        MenuItem { id: cloudItem; text: "Cloud Sync"; visible: false; height: visible ? 48 : 0 }   // hidden by QField itself
    }
    Menu {
        id: canvasMenu
        objectName: "canvasMenu"
        title: "Map Canvas Options"
        // QField's row for plugin buttons, with one from a plugin loaded before this one.
        // Sized as QField does: Add Bookmark's height while it has any buttons, and
        // the divider under it shown while it has any.
        Row {
            id: canvasPluginRow
            objectName: "canvasMenuActionsToolbar"
            height: children.length > 0 ? addBookmarkItem.height : 0
            QfToolButton { id: canvasPluginBtn; text: ""; width: 40; height: 40; iconSource: "file:///plugins/snap-tools/icon.svg" }
        }
        MenuSeparator { id: canvasRowDivider; height: canvasPluginRow.children.length > 0 ? undefined : 0 }
        MenuItem { id: addBookmarkItem; text: "Add Bookmark"; height: 48 }
        MenuItem { text: "Set as Destination" }
        // One sub-menu per feature under the long-press, titled with its name
        Menu {
            id: featureSubMenu
            title: "Trees: 12"
            property int fid: 12
            MenuItem { text: "Layer: Trees"; enabled: false }
            MenuItem { text: "Feature: 12"; enabled: false }
            MenuSeparator {}
            MenuItem { text: "Open Feature Form" }
            MenuItem { text: "Copy Feature" }
        }
    }

    // Menus built from the project
    Menu {
        id: printMenu
        title: "Print"
        MenuItem { text: "Select layout below"; enabled: false }
        MenuItem { text: "A4 Landscape" }
        MenuItem { text: "A3 Portrait" }
    }
    // Filled when it opens, as QField does with the layers to paste into
    Menu {
        id: pasteMenu
        title: "Paste Into Layer"
        onAboutToShow: {
            pasteLayers.clear()
            pasteLayers.append({ "layerName": "Trees" })
            pasteLayers.append({ "layerName": "Roads" })
        }
        Repeater {
            model: ListModel { id: pasteLayers }
            delegate: MenuItem { required property string layerName; text: layerName }
        }
    }

    // QField's digitizing settings drawer (a QfToolButtonDrawer: has name and collapsed)
    Item {
        id: drawer
        property string name: "digitizingDrawer"
        property bool collapsed: false
        Column {
            QfToolButton { id: cogoBtn; width: 40; height: 40; iconSource: root.themed + "ic_cogo_white_24dp.svg" }
            QfToolButton { id: snapBtn; width: 40; height: 40; iconSource: root.themed + "ic_snapping_white_24dp.svg" }
            QfToolButton { id: freehandBtn; visible: false; width: visible ? 40 : 0; height: visible ? 40 : 0; iconSource: root.themed + "ic_freehand_white_24dp.svg" }
            QfToolButton { id: angleBtn; width: 40; height: 40; iconSource: root.themed + "ic_common_angle_white_24dp.svg" }
        }
    }
    // The layer legend's snapping button: same icon, outside the drawer, never touched
    QfToolButton { id: legendSnapBtn; width: 40; height: 40; iconSource: root.themed + "ic_snapping_white_24dp.svg" }
    // QField's COGO operations bar: a Container filled by a Repeater
    Container {
        id: cogoBar
        y: 700
        width: 300; height: 48
        contentItem: ListView { model: cogoBar.contentModel; orientation: ListView.Horizontal; spacing: 4 }
        Repeater {
            model: ["ic_cogo_xy_white_24dp", "ic_cogo_angle_distance_white_24dp", "ic_cogo_intersection_circles_white_24dp"]
            delegate: QfToolButton { width: 40; height: 40; iconSource: root.themed + modelData + ".svg" }
        }
    }
    function cogoOp(i) { return cogoBar.itemAt(i) }
    // QField's geometry editors toolbar: a Row filled by a Repeater, buttons at their default 48 px.
    // Fill Ring is hidden by QField itself (not a polygon).
    Row {
        id: geomRow
        y: 760
        Repeater {
            id: geomRepeater
            model: ["ic_vertex_tool_white_24dp", "ic_split_tool_white_24dp", "ic_reshape_tool_white_24dp", "ic_erase_tool_white_24dp", "ic_ring_tool_white_24dp"]
            delegate: QfToolButton { visible: index !== 4; iconSource: root.themed + modelData + ".svg" }
        }
    }
    function geomTool(i) { return geomRepeater.itemAt(i) }

    // The map's search bar (its size follows its own state), positioning button
    // (its icon follows the GNSS state) and the measure tool's elevation profile button
    Item { id: locator; objectName: "locatorItem"; x: 360; y: 0; width: 48; height: 48 }
    QfToolButton { id: gnssBtn; x: 360; y: 60; property bool followActive: false; iconSource: root.themed + "ic_location_disabled_white_24dp.svg" }
    // The COGO point parameter's button shares an icon with the positioning button: never touched
    QfToolButton { id: cogoPointBtn; x: 360; y: 120; iconSource: root.themed + "ic_location_valid_white_24dp.svg" }
    QfToolButton { id: elevationBtn; x: 360; y: 180; iconSource: root.themed + "ic_elevation_white_24dp.svg" }
    // QField's ring menus (QfToolButtonPie): menus that lay their buttons out in a
    // circle. The location marker's has a middle button loaded into a round background.
    Menu {
        id: locationPie
        readonly property int numberOfButtons: count
        property int bandWidth: 48
        contentItem: Item {
            PathView {
                interactive: false
                model: locationPie.contentModel
                path: Path { startX: 0; startY: 50; PathLine { x: 150; y: 50 } }
            }
            Item {
                id: pieMiddle
                width: 52; height: 52
                Loader { sourceComponent: Component { QfToolButton { width: 40; height: 40; iconSource: root.themed + "ic_geometry_mixed_24dp.svg" } } }
            }
        }
        QfToolButton { id: pieLockBtn; width: 40; height: 40; iconSource: root.themed + "ic_location_cursor_lock_white_24dp.svg" }
        QfToolButton { id: pieCopyBtn; width: 40; height: 40; iconSource: root.themed + "ic_copy_black_24dp.svg" }
        QfToolButton { id: pieWalkBtn; width: 40; height: 40; iconSource: root.themed + "directions_walk_24dp.svg" }
    }
    Menu {
        id: destinationPie
        readonly property int numberOfButtons: count
        property int bandWidth: 48
        contentItem: Item {}
        QfToolButton { id: pieClearBtn; width: 40; height: 40; iconSource: root.themed + "ic_delete_forever_white_24dp.svg" }
        QfToolButton { id: pieRadarBtn; width: 40; height: 40; iconSource: root.themed + "ic_radar_grey_24dp.svg" }
    }
    // Same icon as a ring button, outside a ring: never touched
    QfToolButton { id: otherCopyBtn; x: 300; y: 300; width: 40; height: 40; iconSource: root.themed + "ic_copy_black_24dp.svg" }
    // Where plugins put map buttons: empty until a plugin adds one
    Column { id: pluginsToolbar; objectName: "pluginsToolbar"; x: 360; y: 240; spacing: 4 }
    // The side panel's top row with QField's own buttons. No Cloud button, so it shows as not found.
    Row {
        id: sidePanelRow
        objectName: "dashboardActionsToolbar"
        x: 200; y: 0
        QfToolButton { id: measureBtn; objectName: "MeasurementButton"; iconSource: root.themed + "ic_measurement_black_24dp.svg" }
        QfToolButton { objectName: "View3DButton"; iconSource: root.themed + "ic_3d_white_24dp.svg" }
        QfToolButton { objectName: "PrintItemButton"; iconSource: root.themed + "ic_print_black_24dp.svg" }
    }

    // As a plugin does: makes its button, then iface.addItemToPluginsToolbar() parents it
    property var pluginButtons: []
    Component { id: pluginButtonComponent; QfToolButton { text: ""; width: 40; height: 40 } }
    function addPluginButton(icon) {
        const b = pluginButtonComponent.createObject(null, { "iconSource": icon })
        pluginButtons.push(b)
        b.parent = pluginsToolbar
        return b
    }

    // An attribute form: QField makes one for each feature it opens, long after
    // startup. Field and related feature menus are properties of its widgets.
    Component {
        id: formComponent
        Column {
            property alias textField: textField
            property alias relationEditor: relationEditor
            Item {
                id: textField
                width: 200; height: 48
                property Menu menu: Menu { title: "Item Menu" }
                Component.onCompleted: {
                    menu.addItem(copyText)
                    menu.addItem(pasteText)
                    menu.addItem(nfcItem)
                    menu.addItem(separator)
                    menu.addItem(scanCode)
                }
                Item {
                    visible: false
                    MenuItem { id: copyText; text: "Copy Text" }
                    MenuItem { id: pasteText; text: "Paste Text" }
                    MenuItem { id: nfcItem; text: "Read NFC Tag" }      // one this plugin doesn't know, as from a newer QField
                    MenuSeparator { id: separator }
                    MenuItem { id: scanCode; text: "Scan Code" }
                }
            }
            Item {
                id: relationEditor
                width: 200; height: 48
                property Menu childMenu: Menu {
                    title: "Child Menu"
                    MenuItem { text: "Open Form" }
                    MenuItem { text: "Copy Feature Attributes" }
                    MenuItem { text: "Delete Feature" }
                }
            }
        }
    }
    Loader { id: formLoader; active: false; sourceComponent: formComponent; y: 400 }

    Loader { id: loader; active: false; source: mainQmlUrl }
    readonly property var plugin: loader.item

    // ── helpers ──────────────────────────────────────────────────────────
    property int failures: 0
    property int checks: 0
    function check(cond, msg) {
        checks++
        if (!cond) { failures++; console.log("FAIL " + msg) } else console.log("ok   " + msg)
    }
    function eq(a, b, msg) { check(JSON.stringify(a) === JSON.stringify(b), msg + "  (got " + JSON.stringify(a) + ", want " + JSON.stringify(b) + ")") }

    function find(o, test, seen) {
        seen = seen || new Set()
        if (!o || typeof o !== "object" || seen.has(o)) return null
        seen.add(o)
        try { if (test(o)) return o } catch (e) {}
        const lists = [o.contentItem ? [o.contentItem] : [], o.children || [], o.data || [], o.contentData || [],
                       o.background ? [o.background] : [], o.footer ? [o.footer] : [], o.header ? [o.header] : []]
        for (const l of lists) for (let i = 0; i < l.length; i++) { const r = find(l[i], test, seen); if (r) return r }
        return null
    }
    function byName(name) { return find(plugin, o => o.objectName === name) }
    function popupTitled(t) { return find(plugin, o => o.title === t && typeof o.open === "function" && typeof o.accept === "function") }
    function buttonIn(popup, text) {
        return find(popup, o => o.text === text && typeof o.clicked === "function" && o.visible !== false)
    }
    function menuItem(text) { return find(plugin, o => o.text === text && typeof o.triggered === "function") }
    function rowsModel() { return find(plugin, o => typeof o.append === "function" && typeof o.get === "function" && typeof o.count === "number") }
    function tap(item) {
        const p = item.mapToItem(null, item.width / 2, item.height / 2)
        finger.tap(Math.round(p.x), Math.round(p.y))
    }
    // The tree row at an index, scrolled into view as a user would
    function rowAt(index) {
        const list = byName("entriesList")
        list.forceLayout()
        list.positionViewAtIndex(index, ListView.Contain)
        return list.itemAtIndex(index)
    }
    // An entry's row, with the branch and groups above it opened
    function delegateFor(key) {
        const i = plugin.revealEntry(key)
        return i === -1 ? null : rowAt(i)
    }
    function groupRow(id) {
        const i = plugin.rowIndex(id)
        return i === -1 ? null : rowAt(i)
    }
    function checkBoxIn(row) { return find(row, o => o.objectName === "rowCheck") }
    function collapsedIn(menu) {
        const out = []
        for (let i = 0; i < menu.count; i++) {
            const it = menu.itemAt(i)
            if (it.text && it.visible && it.height === 0) out.push(it.text)
        }
        return out
    }
    // ── tests ────────────────────────────────────────────────────────────
    property var steps: [
        function () {
            eq(plugin.profileNames, ["Profile 1"], "0.1 choices become Profile 1")
            eq(plugin.hiddenKeysOf("Profile 1"), ["Main Menu::Plugin Manager"], "0.1 hidden entries carried over")
            eq(plugin.defaultProfile, "Profile 1", "Profile 1 is the default")
            eq(plugin.currentProfile, "Profile 1", "starts with the default")
            eq(plugin.toolButtons.length, 25, "finds tools, map, side panel and ring buttons and a plugin's button; not the legend, COGO point or other copy buttons")
            check(plugin.hookedMenus.indexOf(locationPie) === -1 && plugin.hookedMenus.indexOf(destinationPie) === -1, "ring menus aren't handled as menus of entries")
            check(plugin.toolButtons.some(t => t.item === pieMiddle), "the ring's middle button is handled with its background")
            eq([geomTool(0).width, geomTool(1).width, geomTool(4).width], [48, 48, 48], "geometry tools untouched at start")
            eq([cogoBtn.width, snapBtn.width, angleBtn.width, cogoOp(1).width], [40, 40, 40, 40], "tools shown at start")
            check(fileBackend.setting("qfieldMenuCustomizer/profileList").indexOf("Plugin Manager") !== -1, "profiles saved after migration")
            mainMenu.open()
        },
        function () {
            eq(collapsedIn(mainMenu), ["Plugin Manager"], "hidden entry collapsed in Main Menu")
            mainMenu.close()
            plugin.configure()
        },
        function () {
            const combo = byName("profileCombo")
            eq(combo.displayText, "Profile 1 (default)", "drop-down shows the default profile")
            eq(combo.currentIndex, 0, "drop-down index")
            const rows = rowsModel()
            eq([rows.get(0).rowId, rows.get(1).rowId, rows.get(2).rowId], ["app", "app/Main Menu", "app/Map Canvas Options"], "App branch first, Main Menu and Map Canvas Options at the top")
            check(plugin.rowIndex("entry:Main Menu::About QField") === -1, "menus start closed")
            check(plugin.rowIndex("project") !== -1 && plugin.rowIndex("plugins") !== -1, "This project and Plugins branches")
            check(plugin.rowIndex("app/Print") === -1 && plugin.rowIndex("project/Print") === -1, "project menus not under App, and not listed with no project open")
            eq(plugin.groupState("app/Main Menu"), Qt.PartiallyChecked, "Main Menu partly ticked")
            eq(groupRow("app/Main Menu").checked, true, "a partly ticked group counts as shown")
            finger.shot("1-tree")
            tap(groupRow("app/Main Menu"))                     // a real tap opens it
        },
        function () {
            check(plugin.rowIndex("entry:Main Menu::About QField") !== -1, "tapping a menu opens it")
            eq(delegateFor("Main Menu::Plugin Manager").checked, false, "Plugin Manager unticked")
            eq(delegateFor("Main Menu::About QField").checked, true, "About QField ticked")
            const settingsRow = delegateFor("Main Menu::Settings")
            eq([settingsRow.text, settingsRow.checked, checkBoxIn(settingsRow).enabled], ["Settings (always shown)", true, false], "Settings locked and ticked")
            finger.shot("1b-main-menu")
            tap(delegateFor("Main Menu::About QField"))          // a real tap
        },
        function () {
            check(plugin.hidden["Main Menu::About QField"] === true, "tap hides About QField")
            eq(delegateFor("Main Menu::About QField").checked, false, "About QField unticked after tap")
            tap(groupRow("app/Main Menu"))
        },
        function () {
            check(plugin.rowIndex("entry:Main Menu::About QField") === -1, "tapping again closes it")
            tap(byName("showAllButton"))
        },
        function () {
            eq(Object.keys(plugin.hidden), [], "Show all clears the profile")
            eq(plugin.groupState("app"), Qt.Checked, "everything ticked after Show all")
            eq(delegateFor("Main Menu::About QField").checked, true, "including the tapped entry")
            tap(byName("hideAllButton"))
        },
        function () {
            eq(delegateFor("Main Menu::Settings").checked, true, "Hide all leaves Settings")
            check(!plugin.hidden["Main Menu::Settings"], "Settings not in hidden list")
            eq([plugin.groupState("app"), plugin.groupState("plugins")], [Qt.Unchecked, Qt.Unchecked], "Hide all unticks App and Plugins")
            check(plugin.hidden["Map Canvas Options::Add Bookmark"] && plugin.hidden["Item Menu::Scan Code"] && plugin.hidden["@identifiedFeature::@layer"] && plugin.hidden["Map Canvas Options::@identifiedFeatures"], "Hide all covers live menus, field menus and feature sub-menus")
            eq(plugin.hiddenKeysOf("Profile 1").length, 57, "Hide all saved to the profile (8 menu entries, 19 from menus made on the fly, 29 tools and buttons, 1 plugin button)")
            eq([pieCopyBtn.opacity, pieCopyBtn.enabled, pieCopyBtn.width, pieClearBtn.opacity, pieMiddle.opacity, pieMiddle.enabled], [0, false, 40, 0, 0, false], "ring buttons faded and untouchable, keeping their places")
            eq([otherCopyBtn.opacity, otherCopyBtn.enabled], [1, true], "same icon outside a ring untouched")
            eq([geomTool(0).width, geomTool(3).width], [0, 0], "Hide all hides geometry tools")
            eq([cogoBtn.width, snapBtn.width, angleBtn.width, cogoOp(0).width], [0, 0, 0, 0], "Hide all hides tools at once")
            eq([gnssBtn.width, elevationBtn.width, measureBtn.width, canvasPluginBtn.width], [0, 0, 0, 0], "and map, side panel and plugin buttons")
            eq([locator.opacity, locator.enabled, locator.width], [0, false, 48], "search bar faded and untouchable, its size left alone")
            eq([legendSnapBtn.width, cogoPointBtn.width], [40, 48], "buttons sharing an icon untouched")
            finger.shot("2-hide-all")
            tap(delegateFor("Main Menu::About QField"))          // tap after Hide all: binding must still work
        },
        function () {
            check(!plugin.hidden["Main Menu::About QField"], "tap after Hide all shows About QField again")
            eq(plugin.groupState("app/Main Menu"), Qt.PartiallyChecked, "Main Menu partly ticked again")
            byName("profileMenuButton").clicked()
        },
        function () {
            finger.shot("3-profile-menu")
            menuItem("New profile…").triggered()
        },
        function () {
            const dlg = popupTitled("New profile")
            check(dlg && dlg.visible, "New profile dialog open")
            eq(byName("nameField").text, "Profile 2", "suggested name")
            check(buttonIn(dlg, "OK").enabled, "OK enabled for a free name")
            byName("nameField").text = "Profile 1"
            check(!buttonIn(dlg, "OK").enabled, "OK disabled for a taken name")
            byName("nameField").text = "   "
            check(!buttonIn(dlg, "OK").enabled, "OK disabled for a blank name")
            byName("nameField").text = "Profile 2"
            finger.shot("4-new-profile")
            tap(buttonIn(dlg, "OK"))
        },
        function () {
            eq(plugin.profileNames, ["Profile 1", "Profile 2"], "Profile 2 added")
            eq(plugin.currentProfile, "Profile 2", "switched to the new profile")
            eq(Object.keys(plugin.hidden), [], "new profile shows everything")
            const combo = byName("profileCombo")
            eq(combo.currentIndex, 1, "drop-down follows the new profile")
            eq(combo.displayText, "Profile 2", "drop-down text")
            eq(plugin.groupState("app"), Qt.Checked, "all ticked in new profile")
            eq([cogoBtn.width, snapBtn.width, cogoOp(0).width, gnssBtn.width], [40, 40, 40, 48], "new profile shows buttons")
            eq([locator.opacity, locator.enabled, canvasPluginBtn.opacity], [1, true, 1], "and the search bar and plugin button")
            eq([pieCopyBtn.opacity, pieCopyBtn.enabled, pieClearBtn.enabled, pieMiddle.opacity, pieMiddle.enabled], [1, true, true, 1, true], "and the ring buttons")
            tap(delegateFor("Map Canvas Options::Add Bookmark"))
        },
        function () {
            eq(plugin.hiddenKeysOf("Profile 2"), ["Map Canvas Options::Add Bookmark"], "edit goes to Profile 2")
            tap(delegateFor("@tool::ic_cogo_angle_distance_white_24dp"))
        },
        function () {
            eq(cogoOp(1).width, 0, "tap hides Distance/Angle from Point at once")
            finger.shot("2b-tools")
            eq([cogoOp(0).width, cogoOp(2).width], [40, 40], "other COGO operations stay")
            check(cogoBar.contentItem.contentWidth < 100, "COGO bar closes the gap (" + cogoBar.contentItem.contentWidth + ")")
            plugin.setEntryHidden("@tool::ic_cogo_angle_distance_white_24dp", false)
            eq(cogoOp(1).width, 40, "shown again")
            const rowBefore = geomRow.width
            plugin.setEntryHidden("@tool::ic_split_tool_white_24dp", true)
            eq([geomTool(0).width, geomTool(1).width, geomTool(2).width], [48, 0, 48], "Split Tool hidden, others stay")
            geomRow.forceLayout()
            eq(rowBefore - geomRow.width, 48, "geometry toolbar closes the gap")
            plugin.setEntryHidden("@tool::ic_ring_tool_white_24dp", true)
            plugin.setEntryHidden("@tool::ic_ring_tool_white_24dp", false)
            eq(geomTool(4).width, 0, "tool QField hides stays out after unhiding")
            geomTool(4).visible = true
            eq(geomTool(4).width, 48, "and appears at full size when QField shows it")
            geomTool(4).visible = false
            plugin.setEntryHidden("@tool::ic_split_tool_white_24dp", false)
            plugin.setEntryHidden("@tool::ic_cogo_angle_distance_white_24dp", true)
            tap(checkBoxIn(groupRow("tools/Digitizing Tools")))  // a group's box: hides all of it
        },
        function () {
            eq([cogoBtn.width, snapBtn.width, angleBtn.width], [0, 0, 0], "group box hides the whole group")
            eq(plugin.groupState("tools/Digitizing Tools"), Qt.Unchecked, "group unticked")
            tap(checkBoxIn(groupRow("tools/Digitizing Tools")))
        },
        function () {
            eq([cogoBtn.width, snapBtn.width, angleBtn.width], [40, 40, 40], "tapping it again shows them")
            eq(plugin.groupState("tools/COGO Operations"), Qt.PartiallyChecked, "a group with one hidden tool is partly ticked")
            check(plugin.hiddenKeysOf("Profile 1").indexOf("Map Canvas Options::Add Bookmark") !== -1, "Profile 1 unchanged")
            tap(byName("profileCombo"))                           // real drop-down use
        },
        function () {
            const combo = byName("profileCombo")
            const item = find(combo.popup.contentItem, o => o.text === "Profile 1 (default)" && typeof o.clicked === "function")
            check(item !== null, "drop-down lists Profile 1 (default)")
            tap(item)
        },
        function () {
            eq(plugin.currentProfile, "Profile 1", "drop-down switches profile")
            eq(delegateFor("Main Menu::Plugin Manager").checked, false, "boxes follow the switched profile")
            eq(delegateFor("Main Menu::About QField").checked, true, "boxes follow the switched profile (2)")
            eq([cogoBtn.width, cogoOp(1).width, freehandBtn.width], [0, 0, 0], "tools follow the switched profile")
            freehandBtn.visible = true
            eq(freehandBtn.width, 0, "hidden tool stays hidden when QField shows it")
            freehandBtn.visible = false
            canvasMenu.open()
        },
        function () {
            eq(collapsedIn(canvasMenu), ["Add Bookmark", "Set as Destination", "Trees: 12"], "Profile 1 (after Hide all) applied to Map Canvas Options, feature sub-menus too")
            eq([canvasPluginRow.height, canvasRowDivider.height], [0, 0], "plugin row with all its buttons hidden takes no room, nor its divider")
            canvasMenu.close()
            plugin.switchProfile("Profile 2")
        },
        function () {
            canvasMenu.open()
        },
        function () {
            eq(collapsedIn(canvasMenu), ["Add Bookmark"], "Profile 2 hides only Add Bookmark")
            eq(canvasPluginBtn.width, 40, "plugin button back at full size in the open menu")
            check(canvasPluginRow.height === 48 && canvasRowDivider.height > 0, "hiding Add Bookmark leaves the plugin row and its divider (" + canvasPluginRow.height + ", " + canvasRowDivider.height + ")")
            canvasMenu.close()
            mainMenu.open()
        },
        function () {
            eq(collapsedIn(mainMenu), [], "Profile 2 restores Main Menu entries")
            eq(cloudItem.height, 0, "entry QField hides stays hidden after restore")
            mainMenu.close()
            menuItem("Rename…").triggered()
        },
        function () {
            const dlg = popupTitled("Rename profile")
            eq(byName("nameField").text, "Profile 2", "rename starts with the current name")
            check(buttonIn(dlg, "OK").enabled, "own name allowed when renaming")
            byName("nameField").text = "Café ✓ survey"
            dlg.accept()
        },
        function () {
            eq(plugin.profileNames, ["Profile 1", "Café ✓ survey"], "renamed")
            eq(plugin.currentProfile, "Café ✓ survey", "current follows rename")
            eq(byName("profileCombo").displayText, "Café ✓ survey", "drop-down shows new name")
            check(menuItem("Set as default").enabled, "Set as default available")
            menuItem("Set as default").triggered()
        },
        function () {
            eq(plugin.defaultProfile, "Café ✓ survey", "default changed")
            eq(byName("profileCombo").displayText, "Café ✓ survey (default)", "drop-down marks default")
            check(!menuItem("Set as default").enabled, "Set as default greyed for the default")
            menuItem("Duplicate…").triggered()
        },
        function () {
            eq(byName("nameField").text, "Café ✓ survey (2)", "duplicate name suggestion")
            popupTitled("Duplicate profile").accept()
        },
        function () {
            eq(plugin.currentProfile, "Café ✓ survey (2)", "switched to duplicate")
            eq(plugin.hiddenKeysOf("Café ✓ survey (2)"), ["Map Canvas Options::Add Bookmark", "@tool::ic_cogo_angle_distance_white_24dp"], "duplicate copies entries")
            menuItem("Delete…").triggered()
        },
        function () {
            finger.shot("5-delete")
            popupTitled("Delete profile").accept()
        },
        function () {
            eq(plugin.profileNames, ["Profile 1", "Café ✓ survey"], "duplicate deleted")
            eq(plugin.currentProfile, "Café ✓ survey", "back to the default after deleting current")
            eq(byName("profileCombo").currentIndex, 1, "drop-down follows")
            plugin.deleteProfile("Café ✓ survey")                // the default
        },
        function () {
            eq(plugin.profileNames, ["Profile 1"], "default deleted")
            eq(plugin.defaultProfile, "Profile 1", "first remaining becomes default")
            eq(plugin.currentProfile, "Profile 1", "current moves to new default")
            check(!menuItem("Delete…").enabled, "can't delete the last profile")
            plugin.deleteProfile("Profile 1")
            eq(plugin.profileNames, ["Profile 1"], "last profile kept")
            plugin.addProfile("Walk", ["Main Menu::Measure Tool"])
            menuItem("Export…").triggered()
        },
        function () {
            const dlg = popupTitled("Export profiles")
            check(dlg && dlg.visible, "export dialog open")
            check(!buttonIn(dlg, "Save file in project folder").enabled, "no project: save disabled")
            finger.shot("6-export-noproject")
            tap(buttonIn(dlg, "Copy to clipboard"))
        },
        function () {
            const data = JSON.parse(platformStub.clip)
            eq(data.format, "qfield-menu-customizer-profiles", "export format tag")
            eq(data.profiles.map(p => p.name), ["Profile 1"], "this profile only by default")
            check(toasts.length > 0 && toasts[toasts.length - 1].indexOf("copied") !== -1, "toast after copy")
            const dlg = popupTitled("Export profiles")
            tap(find(dlg, o => typeof o.text === "string" && o.text.indexOf("All profiles") === 0))
        },
        function () {
            const dlg = popupTitled("Export profiles")
            tap(buttonIn(dlg, "Copy to clipboard"))
        },
        function () {
            eq(JSON.parse(platformStub.clip).profiles.map(p => p.name), ["Profile 1", "Walk"], "all profiles exported")
            projectStub.homePath = projectDir
            projectStub.fileName = projectDir + "/project.qgz"
            const dlg = popupTitled("Export profiles")
            check(buttonIn(dlg, "Save file in project folder").enabled, "project open: save enabled")
            tap(buttonIn(dlg, "Send file…"))
        },
        function () {
            const path = projectDir + "/menu-customizer-profiles.json"
            eq(platformStub.sent, [path], "file handed to share sheet")
            eq(JSON.parse(fileBackend.readText(path)).profiles.length, 2, "file written with both profiles")
            finger.shot("7-export-saved")
            popupTitled("Export profiles").close()
            // a file with non-ASCII names, in and outside the project folder
            const text = JSON.stringify({ format: "qfield-menu-customizer-profiles", version: 1,
                profiles: [{ name: "Walk", hidden: ["Main Menu::Print to PDF"] }, { name: "Café ✓", hidden: ["x", 5, "x"] }] })
            fileBackend.writeText(projectDir + "/in.json", text)
            fileBackend.writeText(outsideDir + "/out.json", text)
            platformStub.clip = "not json"
            menuItem("Import…").triggered()
        },
        function () {
            const dlg = popupTitled("Import profiles")
            eq(byName("importText").text, "", "clipboard junk not pre-filled")
            check(!buttonIn(dlg, "Import").enabled, "Import disabled when empty")
            byName("importText").text = "{oops"
            check(!buttonIn(dlg, "Import").enabled, "Import disabled for bad text")
            plugin.readImportFile(plugin.folderUrl(outsideDir + "/out.json"))
            check(dlg.fileError.indexOf("project's folder") !== -1, "file outside project refused")
            finger.shot("8-import-error")
            plugin.readImportFile(plugin.folderUrl(projectDir + "/in.json"))
            eq(dlg.fileError, "", "file in project read")
            check(byName("importText").text.indexOf("Café ✓") !== -1, "UTF-8 file text decoded")
            check(buttonIn(dlg, "Import").enabled, "Import enabled")
            finger.shot("9-import-ready")
            tap(buttonIn(dlg, "Import"))
        },
        function () {
            eq(plugin.profileNames, ["Profile 1", "Walk", "Walk (2)", "Café ✓"], "imported with taken name numbered")
            eq(plugin.hiddenKeysOf("Café ✓"), ["x"], "imported keys cleaned")
            eq(plugin.currentProfile, "Profile 1", "import doesn't switch profile")
            check(toasts[toasts.length - 1].indexOf("Walk (2)") !== -1, "toast names imports")
            // clipboard pre-fill path
            platformStub.clip = JSON.stringify({ name: "Solo", hidden: [] })
            menuItem("Import…").triggered()
        },
        function () {
            const dlg = popupTitled("Import profiles")
            check(byName("importText").text.indexOf("Solo") !== -1, "valid clipboard pre-filled (single profile form)")
            dlg.reject()
            // ── This project ──
            plugin.switchProfile("Café ✓")
            pasteMenu.open()                                    // QField fills it as it opens
        },
        function () {
            pasteMenu.close()
            pasteLayers.clear()                                 // gone until it opens again
            plugin.buildTree()                                  // as when the dialog opens
        },
        function () {
            check(plugin.rowIndex("project/Print") !== -1, "This project lists the project's Print menu")
            check(plugin.rowIndex("app/Print") === -1, "and App doesn't")
            check(delegateFor("Paste Into Layer::Roads") !== null, "layers seen when Paste Into Layer opened stay listed")
            eq(delegateFor("Print::A3 Portrait").checked, true, "layout shown")
            finger.shot("11-project")
            tap(delegateFor("Print::A3 Portrait"))
        },
        function () {
            eq(plugin.projectChoices[projectDir + "/project.qgz"].hidden, ["Print::A3 Portrait"], "saved for the project")
            eq(plugin.hiddenKeysOf("Café ✓"), ["x"], "not in the profile")
            printMenu.open()
        },
        function () {
            eq(collapsedIn(printMenu), ["A3 Portrait"], "hidden in the project's Print menu")
            printMenu.close()
            projectStub.fileName = projectDir + "/other.qgz"    // another project
        },
        function () {
            check(!plugin.hidden["Print::A3 Portrait"], "another project shows it")
            printMenu.open()
        },
        function () {
            eq(collapsedIn(printMenu), [], "other project's Print menu shows everything")
            printMenu.close()
            projectStub.fileName = projectDir + "/project.qgz"
            plugin.switchProfile("Walk")
            check(plugin.hidden["Print::A3 Portrait"] === true, "back in the project it's hidden, whatever the profile")
            // Versions before 0.3 kept project menu entries in profiles
            plugin.addProfile("Legacy", ["Print::A4 Landscape"])
            plugin.switchProfile("Legacy")
            check(plugin.hidden["Print::A4 Landscape"] === true, "an old profile's project entry still hides")
            plugin.setEntryHidden("Print::A4 Landscape", false)
            eq(plugin.hiddenKeysOf("Legacy"), [], "showing it takes it out of the profile")
            check(!plugin.hidden["Print::A4 Landscape"], "and it shows")
            plugin.switchProfile("Café ✓")
            plugin.deleteProfile("Legacy")
            // ── Map and side panel buttons ──
            plugin.setEntryHidden("@tool::ic_location_white_24dp", true)
            plugin.setEntryHidden("@tool::locatorItem", true)
            plugin.setEntryHidden("@tool::MeasurementButton", true)
            eq([gnssBtn.width, measureBtn.width, cogoPointBtn.width], [0, 0, 48], "positioning and Measure hidden, COGO point button untouched")
            gnssBtn.iconSource = root.themed + "ic_location_valid_white_24dp.svg"   // the GNSS state changes its icon
            eq(gnssBtn.width, 0, "positioning stays hidden when its icon changes")
            eq([locator.opacity, locator.enabled], [0, false], "search bar hidden")
            plugin.setEntryHidden("@tool::locatorItem", false)
            plugin.setEntryHidden("@tool::ic_location_white_24dp", false)
            plugin.setEntryHidden("@tool::MeasurementButton", false)
            eq([locator.opacity, locator.enabled, gnssBtn.width, measureBtn.width], [1, true, 48, 48], "shown again")
            // ── Plugins: a button added after startup, one hidden before it's added, one from a plugin not loaded ──
            plugin.setEntryHidden("@plugin::pluginsToolbar::late-plugin/icon.svg", true)
            plugin.setEntryHidden("@plugin::pluginsToolbar::gone-plugin/icon.svg", true)
            addPluginButton("file:///plugins/tracker/icon.svg")
            addPluginButton("file:///plugins/late-plugin/icon.svg")
        },
        function () {
            eq([pluginButtons[0].width, pluginButtons[1].width], [40, 0], "buttons added later found; one already hidden is hidden at once")
            plugin.buildTree()
            check(groupRow("plugins/pluginsToolbar") !== null, "Plugins lists the map's plugin buttons")
            const trackerRow = delegateFor("@plugin::pluginsToolbar::tracker/icon.svg")
            eq(trackerRow ? trackerRow.text : "", "tracker", "named after its plugin's folder")
            const goneRow = delegateFor("@plugin::pluginsToolbar::gone-plugin/icon.svg")
            eq(goneRow ? [goneRow.text, goneRow.note] : [], ["gone-plugin", "Not loaded now"], "hidden button of a plugin not loaded listed")
            check(delegateFor("@plugin::canvasMenuActionsToolbar::snap-tools/icon.svg") !== null, "plugin button in Map Canvas Options listed")
            eq(delegateFor("@tool::CloudButton").note, "Not found in this QField version", "button missing from QField marked")
            eq(delegateFor("@tool::MeasurementButton").note, "", "found button not marked")
            finger.shot("12-plugins")
            tap(delegateFor("@plugin::pluginsToolbar::tracker/icon.svg"))
        },
        function () {
            eq(pluginButtons[0].width, 0, "tap hides a plugin's button")
            plugin.setEntryHidden("@plugin::pluginsToolbar::tracker/icon.svg", false)
            eq(pluginButtons[0].width, 40, "and it comes back")
            // ── Rings, and the plugin row in Map Canvas Options ──
            plugin.setEntryHidden("@tool::ic_copy_black_24dp", true)
            plugin.setEntryHidden("@tool::ic_geometry_mixed_24dp", true)
            eq([pieCopyBtn.opacity, pieCopyBtn.enabled, pieWalkBtn.opacity, pieLockBtn.enabled], [0, false, 1, true], "one ring button hidden, the others stay")
            eq([pieMiddle.opacity, pieMiddle.enabled], [0, false], "the middle button goes with its background")
            plugin.setEntryHidden("@tool::ic_copy_black_24dp", false)
            plugin.setEntryHidden("@tool::ic_geometry_mixed_24dp", false)
            eq([pieCopyBtn.opacity, pieCopyBtn.enabled, pieMiddle.opacity, pieMiddle.enabled], [1, true, 1, true], "shown again")
            plugin.buildTree()
            eq(delegateFor("@tool::ic_location_canvas_lock_white_24dp").note, "Not found in this QField version", "ring button missing from QField marked")
            eq(delegateFor("@tool::ic_radar_grey_24dp").note, "", "found ring button not marked")
            plugin.setEntryHidden("@plugin::canvasMenuActionsToolbar::snap-tools/icon.svg", true)
            canvasMenu.open()
        },
        function () {
            eq([canvasPluginRow.height, canvasRowDivider.height], [0, 0], "row emptied by hiding its button takes no room")
            canvasMenu.close()
            plugin.setEntryHidden("@plugin::canvasMenuActionsToolbar::snap-tools/icon.svg", false)
        },
        function () {
            canvasMenu.open()                                   // a step after closing, as a user would
        },
        function () {
            check(canvasPluginRow.height === 48 && canvasRowDivider.height > 0, "row and divider back when its button shows (" + canvasPluginRow.height + ", " + canvasRowDivider.height + ")")
            check(!plugin.pluginRowSized, "row follows its buttons again")
            canvasMenu.close()
            canvasPluginBtn.parent = null                           // the plugin takes its button away
        },
        function () {
            canvasMenu.open()
        },
        function () {
            eq([canvasPluginRow.height, canvasRowDivider.height], [0, 0], "a row with no buttons and its divider stay out, as in QField")
            canvasMenu.close()
            canvasPluginBtn.parent = canvasPluginRow
            // ── Field menus: made with a feature form, long after startup ──
            plugin.setEntryHidden("Item Menu::Scan Code", true)
            plugin.setEntryHidden("Child Menu::Delete Feature", true)
            formLoader.active = true
        },
        function () {
            formLoader.item.textField.menu.popup(0, 0)
        },
        function () {
            const menu = formLoader.item.textField.menu
            eq(collapsedIn(menu), ["Scan Code"], "field menu made after startup: hidden entry collapsed")
            eq(menu.itemAt(3).height, 0, "separator left at the end collapsed")
            check(plugin.seenKeys["Item Menu::Copy Text"] === true, "entries seen are remembered")
            menu.close()
            formLoader.item.relationEditor.childMenu.popup(0, 0)
        },
        function () {
            const menu = formLoader.item.relationEditor.childMenu
            eq(collapsedIn(menu), ["Delete Feature"], "related feature menu: hidden entry collapsed")
            menu.close()
            formLoader.active = false                           // form closed: its menus go
        },
        function () {
            formLoader.active = true                            // the next feature's form
        },
        function () {
            formLoader.item.textField.menu.popup(0, 0)
        },
        function () {
            eq(collapsedIn(formLoader.item.textField.menu), ["Scan Code"], "the next form's field menu too")
            eq(plugin.hookedMenus.filter(m => m.title === "Item Menu").length, 1, "menus of closed forms forgotten")
            formLoader.item.textField.menu.close()
            plugin.buildTree()
            eq(delegateFor("Item Menu::Copy Text").note, "", "seen field menu entry not marked")
            eq(delegateFor("Item Menu::Take a photo").note, "Not seen yet in this QField version", "unseen one marked")
            check(delegateFor("Item Menu::Read NFC Tag") !== null, "an entry this plugin doesn't know is listed once seen")
            check(plugin.rowIndex("app/Map Canvas Options/@identifiedFeature") !== -1, "feature sub-menus listed under Map Canvas Options")
            finger.shot("13-field-menus")
            // Settings is still found by its icon if QField renames it
            settingsItem.text = "Preferences"
            plugin.setEntryHidden("Main Menu::Preferences", true)
            mainMenu.open()
        },
        function () {
            eq(collapsedIn(mainMenu).indexOf("Preferences"), -1, "renamed Settings still can't be hidden")
            mainMenu.close()
            plugin.setEntryHidden("Main Menu::Preferences", false)
            settingsItem.text = "Settings"
            formLoader.active = false
            plugin.switchProfile("Walk")
            plugin.setEntryHidden("Main Menu::About QField", true)
            plugin.setDefaultProfile("Walk (2)")
            plugin.switchProfile("Café ✓")
            configDialogClose()
            loader.active = false                               // QField restart
        },
        function () {
            loader.active = true
        },
        function () {
            eq(plugin.profileNames, ["Profile 1", "Walk", "Walk (2)", "Café ✓"], "profiles survive restart")
            eq(plugin.currentProfile, "Walk (2)", "restart uses the default, not the last used")
            eq(plugin.hiddenKeysOf("Walk"), ["Main Menu::Measure Tool", "Main Menu::About QField"], "edits survive restart")
            eq(plugin.hiddenKeysOf("Walk (2)"), ["Main Menu::Print to PDF"], "imported entries survive restart")
            eq(plugin.projectChoices[projectDir + "/project.qgz"].hidden, ["Print::A3 Portrait"], "project choices survive restart")
            check(plugin.hidden["Print::A3 Portrait"] === true, "and apply")
            check(plugin.seenKeys["Item Menu::Copy Text"] === true, "seen entries survive restart")
            eq(pluginButtons[1].width, 40, "plugin button follows the profile after restart")
            mainMenu.open()
        },
        function () {
            eq(collapsedIn(mainMenu), ["Print to PDF"], "default profile applied after restart")
            eq(cloudItem.height, 0, "entry QField hides stays hidden after plugin reload")
            cloudItem.visible = true
            eq(cloudItem.height, 48, "and appears when QField shows it")
            eq([cogoBtn.width, snapBtn.width, angleBtn.width, cogoOp(1).width], [40, 40, 40, 40], "tools back after reload with a profile that shows them")
            eq(freehandBtn.width, 0, "tool QField hides stays hidden")
            freehandBtn.visible = true
            eq(freehandBtn.width, 40, "and appears when QField shows it")
            finger.shot("10-main-menu")
            mainMenu.close()
            fileBackend.setAppVersion("4.1.0-test")             // QField updated
            loader.active = false
        },
        function () {
            loader.active = true
        },
        function () {
            eq(Object.keys(plugin.seenKeys), [], "seen entries start over with a new QField version")
            eq(plugin.projectChoices[projectDir + "/project.qgz"].hidden, ["Print::A3 Portrait"], "project choices kept")
        }
    ]

    function configDialogClose() {
        const d = popupTitled("Customize Menus")
        if (d) d.close()
    }

    property int stepIndex: 0
    Timer {
        id: runner
        interval: 450
        repeat: true
        onTriggered: {
            if (stepIndex >= steps.length) {
                stop()
                console.log("RESULT " + (checks - failures) + "/" + checks + " passed")
                Qt.exit(failures === 0 ? 0 : 1)
                return
            }
            try {
                steps[stepIndex]()
            } catch (e) {
                failures++
                console.log("FAIL step " + stepIndex + " threw: " + e + "\n" + e.stack)
            }
            stepIndex++
        }
    }

    function start() {
        loader.active = true
        runner.start()
    }
}