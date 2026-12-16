import QtQuick
import QtQuick.Controls
import org.qfield

// Test driver: plays QField (main window, menus, digitizing drawer, COGO
// operations bar, geometry editors toolbar, project, clipboard), loads
// ../../main.qml and runs it through every feature. Run via run_tests.py.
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
        MenuItem { text: "Settings" }
        MenuItem { text: "Plugin Manager" }
        MenuSeparator {}
        MenuItem { text: "About QField" }
        MenuItem { id: cloudItem; text: "Cloud Sync"; visible: false; height: visible ? 48 : 0 }   // hidden by QField itself
    }
    Menu {
        id: canvasMenu
        title: "Map Canvas Options"
        MenuItem { text: "Add Bookmark" }
        MenuItem { text: "Set as Destination" }
    }

    // QField's digitizing settings drawer (a QfToolButtonDrawer: has name and collapsed)
    Item {
        id: drawer
        property string name: "digitizingDrawer"
        property bool collapsed: false
        Column {
            QfToolButton { id: cogoBtn; width: 40; height: 40; iconSource: "qrc:/themes/qfield/nodpi/ic_cogo_white_24dp.svg" }
            QfToolButton { id: snapBtn; width: 40; height: 40; iconSource: "qrc:/themes/qfield/nodpi/ic_snapping_white_24dp.svg" }
            QfToolButton { id: freehandBtn; visible: false; width: visible ? 40 : 0; height: visible ? 40 : 0; iconSource: "qrc:/themes/qfield/nodpi/ic_freehand_white_24dp.svg" }
            QfToolButton { id: angleBtn; width: 40; height: 40; iconSource: "qrc:/themes/qfield/nodpi/ic_common_angle_white_24dp.svg" }
        }
    }
    // The layer legend's snapping button: same icon, outside the drawer, never touched
    QfToolButton { id: legendSnapBtn; width: 40; height: 40; iconSource: "qrc:/themes/qfield/nodpi/ic_snapping_white_24dp.svg" }
    // QField's COGO operations bar: a Container filled by a Repeater
    Container {
        id: cogoBar
        y: 700
        width: 300; height: 48
        contentItem: ListView { model: cogoBar.contentModel; orientation: ListView.Horizontal; spacing: 4 }
        Repeater {
            model: ["ic_cogo_xy_white_24dp", "ic_cogo_angle_distance_white_24dp", "ic_cogo_intersection_circles_white_24dp"]
            delegate: QfToolButton { width: 40; height: 40; iconSource: "qrc:/themes/qfield/nodpi/" + modelData + ".svg" }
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
            delegate: QfToolButton { visible: index !== 4; iconSource: "qrc:/themes/qfield/nodpi/" + modelData + ".svg" }
        }
    }
    function geomTool(i) { return geomRepeater.itemAt(i) }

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
    function entriesModel() { return find(plugin, o => typeof o.append === "function" && typeof o.get === "function" && typeof o.count === "number") }
    function tap(item) {
        const p = item.mapToItem(null, item.width / 2, item.height / 2)
        finger.tap(Math.round(p.x), Math.round(p.y))
    }
    function delegateFor(key) {
        const list = byName("entriesList")
        for (let i = 0; i < list.count; i++) {
            if (entriesModel().get(i).key === key) {
                list.positionViewAtIndex(i, ListView.Contain)       // scroll it into view, as a user would
                return list.itemAtIndex(i)
            }
        }
        return null
    }
    function checkedStates() {
        const list = byName("entriesList")
        const out = {}
        for (let i = 0; i < list.count; i++) {
            const d = list.itemAtIndex(i)
            if (d) out[d.text] = d.checked
        }
        return out
    }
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
            eq(plugin.toolButtons.length, 12, "finds drawer buttons, COGO operations and geometry tools, not the legend button")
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
            const s = checkedStates()
            eq(s["Plugin Manager"], false, "Plugin Manager unticked")
            eq(s["About QField"], true, "About QField ticked")
            eq(s["Settings (always shown)"], true, "Settings locked and ticked")
            finger.shot("1-config")
            tap(delegateFor("Main Menu::About QField"))          // a real tap
        },
        function () {
            check(plugin.hidden["Main Menu::About QField"] === true, "tap hides About QField")
            eq(checkedStates()["About QField"], false, "About QField unticked after tap")
            tap(byName("showAllButton"))
        },
        function () {
            eq(Object.keys(plugin.hidden), [], "Show all clears the profile")
            const s = checkedStates()
            check(Object.keys(s).every(k => s[k]), "every box ticked after Show all, including the tapped one")
            tap(byName("hideAllButton"))
        },
        function () {
            const s = checkedStates()
            eq(s["Settings (always shown)"], true, "Hide all leaves Settings")
            check(Object.keys(s).filter(k => k !== "Settings (always shown)").every(k => !s[k]), "Hide all unticks everything else")
            check(plugin.hidden["Map Canvas Options::Add Bookmark"] === true, "Hide all covers every menu")
            check(!plugin.hidden["Main Menu::Settings"], "Settings not in hidden list")
            eq(plugin.hiddenKeysOf("Profile 1").length, 20, "Hide all saved to the profile (7 menu entries, 13 tools)")
            eq([geomTool(0).width, geomTool(3).width], [0, 0], "Hide all hides geometry tools")
            eq([cogoBtn.width, snapBtn.width, angleBtn.width, cogoOp(0).width], [0, 0, 0, 0], "Hide all hides tools at once")
            eq(legendSnapBtn.width, 40, "legend button with the same icon untouched")
            finger.shot("2-hide-all")
            tap(delegateFor("Main Menu::About QField"))          // tap after Hide all: binding must still work
        },
        function () {
            check(!plugin.hidden["Main Menu::About QField"], "tap after Hide all shows About QField again")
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
            const s = checkedStates()
            check(Object.keys(s).every(k => s[k]), "all ticked in new profile")
            eq([cogoBtn.width, snapBtn.width, cogoOp(0).width], [40, 40, 40], "new profile shows tools")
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
            eq(collapsedIn(canvasMenu), ["Add Bookmark", "Set as Destination"], "Profile 1 (after Hide all) applied to Map Canvas Options")
            canvasMenu.close()
            plugin.switchProfile("Profile 2")
        },
        function () {
            canvasMenu.open()
        },
        function () {
            eq(collapsedIn(canvasMenu), ["Add Bookmark"], "Profile 2 hides only Add Bookmark")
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
