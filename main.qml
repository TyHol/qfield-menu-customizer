import QtCore
import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import org.qfield
import Theme

/**
 * Menu Customizer: hide the QField menu entries you never use.
 *
 * In QField, open the Plugin Manager and tap this plugin's configure (gear)
 * button. Untick the entries you want hidden. Menus change the next time each
 * one opens; digitizing tools, COGO operations and geometry editing tools
 * change straight away.
 *
 * Choices are kept in profiles. QField starts with the default profile, and
 * the drop-down switches to another one until QField restarts.
 */
Item {
  id: plugin

  readonly property var appWindow: iface.mainWindow()

  // Profiles in drop-down order: [{ "name": ..., "hidden": [entry keys] }]
  property var profiles: []

  // The profile QField starts with
  property string defaultProfile: ""

  // The profile in use now. Switching lasts until QField restarts.
  property string currentProfile: ""

  // The current profile's hidden entries as "<menu title>::<entry key>" -> true
  property var hidden: ({})

  readonly property var profileNames: profiles.map(p => p.name)

  // The open project's folder, or "" when no project is open. QField only
  // lets plugins read and write files inside it.
  readonly property string projectFolder: typeof qgisProject !== "undefined" && qgisProject && qgisProject.fileName ? qgisProject.homePath : ""

  // Whether this device can hand a file to other apps (Android and iOS)
  readonly property bool canSendFiles: (platformUtilities.capabilities & PlatformUtilities.CustomSend) !== 0

  // Marks exported profile text, so import can recognise it
  readonly property string exportFormat: "qfield-menu-customizer-profiles"

  // Map tool buttons that can be hidden, found by icon. QField gives them no
  // text, so the labels are ours. With a drawer, only buttons inside that drawer
  // count: some of these icons are used by other buttons too.
  readonly property var toolGroups: [
    {
      "title": qsTr("Digitizing Tools"),
      "hint": qsTr("Drawer at the top left while digitizing"),
      "drawer": "digitizingDrawer",
      "tools": [
        {
          "icon": "ic_cogo_white_24dp",
          "label": qsTr("COGO digitizing")
        },
        {
          "icon": "ic_snapping_white_24dp",
          "label": qsTr("Snapping")
        },
        {
          "icon": "ic_topology_white_24dp",
          "label": qsTr("Topological editing")
        },
        {
          "icon": "ic_freehand_white_24dp",
          "label": qsTr("Freehand digitizing")
        },
        {
          "icon": "ic_common_angle_white_24dp",
          "label": qsTr("Snap to common angle")
        }
      ]
    },
    {
      "title": qsTr("COGO Operations"),
      "hint": qsTr("Bar shown while COGO digitizing is on"),
      "drawer": "",
      "tools": [
        {
          "icon": "ic_cogo_xy_white_24dp",
          "label": qsTranslate("QObject", "XYZ Parameters")
        },
        {
          "icon": "ic_cogo_angle_distance_white_24dp",
          "label": qsTranslate("QObject", "Distance/Angle from Point")
        },
        {
          "icon": "ic_cogo_intersection_circles_white_24dp",
          "label": qsTranslate("QObject", "Circles Intersection")
        }
      ]
    },
    {
      "title": qsTr("Geometry Editing Tools"),
      "hint": qsTr("Buttons shown while editing a feature's geometry"),
      "drawer": "",
      "tools": [
        {
          "icon": "ic_vertex_tool_white_24dp",
          "label": qsTranslate("GeometryEditorsToolbar", "Vertex Tool")
        },
        {
          "icon": "ic_split_tool_white_24dp",
          "label": qsTranslate("GeometryEditorsToolbar", "Split Tool")
        },
        {
          "icon": "ic_reshape_tool_white_24dp",
          "label": qsTranslate("GeometryEditorsToolbar", "Reshape Tool")
        },
        {
          "icon": "ic_erase_tool_white_24dp",
          "label": qsTranslate("GeometryEditorsToolbar", "Erase Tool")
        },
        {
          "icon": "ic_ring_tool_white_24dp",
          "label": qsTranslate("GeometryEditorsToolbar", "Fill Ring Tool")
        }
      ]
    }
  ]

  // Icon name -> { "key", "drawer" }. Tool keys don't depend on QField's language.
  readonly property var toolsByIcon: {
    const map = {};
    for (const group of toolGroups) {
      for (const tool of group.tools) {
        map[tool.icon] = {
          "key": "@tool::" + tool.icon,
          "drawer": group.drawer
        };
      }
    }
    return map;
  }

  // Tool buttons found so far: [{ "key", "item", "size" }]
  property var toolButtons: []

  // Menus that already have our aboutToShow handler attached
  property var hookedMenus: []

  // Entries and separators we collapsed, so they can be brought back
  property var collapsedItems: []

  // The main menu's Settings entry always stays visible. Settings also opens
  // the Plugin Manager, so it's the way back here if Plugin Manager is hidden.
  readonly property string lockedKey: qsTranslate("qgismobileapp", "Main Menu") + "::" + qsTranslate("qgismobileapp", "Settings")

  // Menus listed first in the settings dialog (titles use QField's own translations)
  readonly property var preferredOrder: [qsTranslate("qgismobileapp", "Main Menu"), qsTranslate("qgismobileapp", "Map Canvas Options"), qsTranslate("qgismobileapp", "Positioning Options"), qsTranslate("qgismobileapp", "Navigation Options"), qsTranslate("NavigationBar", "Feature Menu"), qsTranslate("NavigationBar", "Feature List Menu"), qsTranslate("FeatureForm", "Feature Form Menu")]

  readonly property var hints: {
    const h = {};
    h[qsTranslate("qgismobileapp", "Main Menu")] = qsTr("Long-press the menu button at the top left, or the menu button in the side panel");
    h[qsTranslate("qgismobileapp", "Map Canvas Options")] = qsTr("Long-press (or right-click) the map");
    h[qsTranslate("qgismobileapp", "Positioning Options")] = qsTr("Long-press the positioning (GNSS) button");
    h[qsTranslate("qgismobileapp", "Navigation Options")] = qsTr("Long-press the navigation button");
    h[qsTranslate("qgismobileapp", "Paste Into Layer")] = qsTr("Sub-menu of the map long-press menu");
    h[qsTranslate("qgismobileapp", "Sensors")] = qsTr("Main Menu > Sensors");
    h[qsTranslate("qgismobileapp", "Print")] = qsTr("Print button, when the project has several layouts");
    h[qsTranslate("NavigationBar", "Feature Menu")] = qsTr("Menu button at the top of an open feature");
    h[qsTranslate("NavigationBar", "Feature List Menu")] = qsTr("Menu button above the list of identified features");
    h[qsTranslate("NavigationBar", "Print Atlas Feature(s)")] = qsTr("Feature menus > print");
    h[qsTranslate("FeatureForm", "Feature Form Menu")] = qsTr("Menu button in the attribute form");
    h[qsTranslate("LayerTreeItemProperties", "Show Features Menu")] = qsTr("Layer properties > Show features drop-down");
    for (const group of toolGroups) {
      h[group.title] = group.hint;
    }
    return h;
  }

  // Keys: "profileList" (JSON list, as in plugin.profiles) and "defaultProfile".
  // Read and written with value() and setValue(), which save at once; property
  // changes are only saved after a delay, and are lost if QField is closed first.
  Settings {
    id: settings
    category: "qfieldMenuCustomizer"
    // Version 0.1 kept a single set of hidden entries here. It becomes the first profile.
    property string hiddenEntries: "[]"
  }

  Connections {
    target: iface

    // Picks up menus created after startup
    function onLoadProjectEnded() {
      plugin.hookMenus();
    }
  }

  Component.onCompleted: {
    loadProfiles();
    hookMenus();
  }

  Component.onDestruction: {
    // Plugin disabled or uninstalled: put collapsed entries back.
    // A QField restart restores menus fully.
    // Fixed sizes: bindings made here stop updating once the plugin is gone.
    for (const c of collapsedItems) {
      try {
        c.item.opacity = 1;
        if (c.size) {
          c.item.width = c.size;
          c.item.height = c.size;
        } else {
          c.item.height = c.item.implicitHeight > 0 ? c.item.implicitHeight : 48;
        }
      } catch (e) {}
    }
    collapsedItems = [];
  }

  // Called by QField's Plugin Manager configure button
  function configure() {
    configDialog.open();
  }

  function toast(message) {
    if (typeof appWindow.displayToast === "function") {
      appWindow.displayToast(message);
    }
  }

  // ---- Profiles ----------------------------------------------------------

  // Entry keys from untrusted input, without duplicates
  function cleanKeys(list) {
    const keys = [];
    if (Array.isArray(list)) {
      for (const key of list) {
        if (typeof key === "string" && keys.indexOf(key) === -1) {
          keys.push(key);
        }
      }
    }
    return keys;
  }

  function profileIndex(name) {
    return profiles.findIndex(p => p.name === name);
  }

  function hiddenKeysOf(name) {
    const index = profileIndex(name);
    return index === -1 ? [] : profiles[index].hidden.slice();
  }

  function loadProfiles() {
    const storedList = String(settings.value("profileList", ""));
    const storedDefault = String(settings.value("defaultProfile", ""));
    let list = [];
    try {
      list = JSON.parse(storedList || "[]");
    } catch (e) {
      list = [];
    }
    const loaded = [];
    if (Array.isArray(list)) {
      for (const p of list) {
        const name = p && typeof p.name === "string" ? p.name.trim() : "";
        if (name !== "" && !loaded.some(q => q.name === name)) {
          loaded.push({
            "name": name,
            "hidden": cleanKeys(p.hidden)
          });
        }
      }
    }
    if (loaded.length === 0) {
      // First run, or an upgrade from 0.1: one profile with the choices made so far
      let old = [];
      try {
        old = JSON.parse(settings.hiddenEntries);
      } catch (e) {
        old = [];
      }
      loaded.push({
        "name": qsTr("Profile 1"),
        "hidden": cleanKeys(old)
      });
    }
    profiles = loaded;
    defaultProfile = profileIndex(storedDefault) !== -1 ? storedDefault : loaded[0].name;
    switchProfile(defaultProfile);
    if (JSON.stringify(profiles) !== storedList || defaultProfile !== storedDefault) {
      saveProfiles();
    }
  }

  function saveProfiles() {
    settings.setValue("profileList", JSON.stringify(profiles));
    settings.setValue("defaultProfile", defaultProfile);
    settings.sync();
  }

  // Tools follow the current profile straight away; menus when they next open
  onHiddenChanged: applyToTools()

  // Puts a profile in use
  function switchProfile(name) {
    const index = profileIndex(name);
    if (index === -1) {
      return;
    }
    const map = {};
    for (const key of profiles[index].hidden) {
      map[key] = true;
    }
    currentProfile = name;
    hidden = map;
  }

  // Replaces the current profile's hidden entries
  function setHiddenKeys(keys) {
    const map = {};
    for (const key of keys) {
      map[key] = true;
    }
    hidden = map;
    profiles = profiles.map(p => p.name === currentProfile ? {
        "name": p.name,
        "hidden": keys
      } : p);
    saveProfiles();
  }

  function setEntryHidden(key, isHidden) {
    const keys = Object.keys(hidden).filter(k => k !== key);
    if (isHidden) {
      keys.push(key);
    }
    setHiddenKeys(keys);
  }

  function showAll() {
    setHiddenKeys([]);
  }

  // Hides every entry the settings dialog lists, except the one that always stays.
  // Entries of menus not found this time stay as they were.
  function hideAll() {
    const keys = Object.keys(hidden);
    for (let i = 0; i < entriesModel.count; i++) {
      const key = entriesModel.get(i).key;
      if (key !== lockedKey && keys.indexOf(key) === -1) {
        keys.push(key);
      }
    }
    setHiddenKeys(keys);
  }

  // Why a profile name can't be used, or "" if it can
  function nameProblem(name, ownName) {
    const trimmed = name.trim();
    if (trimmed === "") {
      return qsTr("Enter a name.");
    }
    if (trimmed !== ownName && profileIndex(trimmed) !== -1) {
      return qsTr("There's already a profile with this name.");
    }
    return "";
  }

  // The name, or the name with " (2)", " (3)"... added if it's in taken
  function uniqueName(name, taken) {
    let candidate = name;
    for (let n = 2; taken.indexOf(candidate) !== -1; n++) {
      candidate = name + " (" + n + ")";
    }
    return candidate;
  }

  // "Profile N" with the lowest N not in use
  function freeProfileName() {
    for (let n = profiles.length + 1;; n++) {
      const name = qsTr("Profile %1").arg(n);
      if (profileIndex(name) === -1) {
        return name;
      }
    }
  }

  function addProfile(name, keys) {
    profiles = profiles.concat([
      {
        "name": name,
        "hidden": cleanKeys(keys)
      }
    ]);
    saveProfiles();
  }

  function renameProfile(oldName, newName) {
    if (defaultProfile === oldName) {
      defaultProfile = newName;
    }
    if (currentProfile === oldName) {
      currentProfile = newName;
    }
    profiles = profiles.map(p => p.name === oldName ? {
        "name": newName,
        "hidden": p.hidden
      } : p);
    saveProfiles();
  }

  // The last profile can't be deleted
  function deleteProfile(name) {
    if (profiles.length < 2 || profileIndex(name) === -1) {
      return;
    }
    profiles = profiles.filter(p => p.name !== name);
    if (defaultProfile === name) {
      defaultProfile = profiles[0].name;
    }
    if (currentProfile === name) {
      switchProfile(defaultProfile);
    }
    saveProfiles();
  }

  function setDefaultProfile(name) {
    if (profileIndex(name) !== -1) {
      defaultProfile = name;
      saveProfiles();
    }
  }

  // ---- Export and import -------------------------------------------------

  // The named profiles as text that parseProfiles reads back
  function exportJson(names) {
    return JSON.stringify({
      "format": exportFormat,
      "version": 1,
      "profiles": profiles.filter(p => names.indexOf(p.name) !== -1)
    }, null, 2);
  }

  function exportFileName(names) {
    const base = names.length === 1 ? names[0] : "profiles";
    const slug = base.replace(/[^A-Za-z0-9_-]+/g, "-").replace(/^-+|-+$/g, "");
    return "menu-customizer-" + (slug !== "" ? slug : "profile") + ".json";
  }

  // Writes the export into the project folder. Returns its path, or "" if it couldn't.
  function writeExportFile(names) {
    if (projectFolder === "") {
      return "";
    }
    const path = projectFolder + "/" + exportFileName(names);
    return FileUtils.writeFileContent(path, exportJson(names)) ? path : "";
  }

  // Reads exported profiles: { "profiles": [...] }, a list of profiles, or one profile.
  // Returns { "profiles": [...], "error": "" }.
  function parseProfiles(text) {
    if (text.trim() === "") {
      return {
        "profiles": [],
        "error": ""
      };
    }
    let data;
    try {
      data = JSON.parse(text);
    } catch (e) {
      return {
        "profiles": [],
        "error": qsTr("This isn't exported profile text.")
      };
    }
    const list = data && Array.isArray(data.profiles) ? data.profiles : Array.isArray(data) ? data : [data];
    const found = [];
    for (const p of list) {
      if (p && typeof p.name === "string" && p.name.trim() !== "" && Array.isArray(p.hidden)) {
        found.push({
          "name": p.name.trim(),
          "hidden": cleanKeys(p.hidden)
        });
      }
    }
    return {
      "profiles": found,
      "error": found.length > 0 ? "" : qsTr("No profiles found in this text.")
    };
  }

  // Adds the profiles, numbering any whose name is taken. Returns the names given.
  function importProfiles(list) {
    const taken = profileNames.slice();
    const added = [];
    const updated = profiles.slice();
    for (const p of list) {
      const name = uniqueName(p.name, taken);
      taken.push(name);
      added.push(name);
      updated.push({
        "name": name,
        "hidden": cleanKeys(p.hidden)
      });
    }
    profiles = updated;
    saveProfiles();
    return added;
  }

  function folderUrl(path) {
    return path.startsWith("/") ? "file://" + path : "file:///" + path;
  }

  function urlToPath(url) {
    const s = String(url).replace(/^file:\/\/\/(?=[A-Za-z]:)/, "").replace(/^file:\/\//, "");
    try {
      return decodeURIComponent(s);
    } catch (e) {
      return s;
    }
  }

  // FileUtils.readFileContent gives bytes; this turns UTF-8 bytes into text
  function bytesToText(data) {
    if (typeof data === "string") {
      return data;
    }
    const bytes = new Uint8Array(data);
    let binary = "";
    for (let i = 0; i < bytes.length; i++) {
      binary += String.fromCharCode(bytes[i]);
    }
    try {
      return decodeURIComponent(escape(binary));
    } catch (e) {
      return binary;
    }
  }

  // Reads a picked file into the import box
  function readImportFile(url) {
    const path = urlToPath(url);
    if (!FileUtils.isWithinProjectDirectory(path)) {
      importDialog.fileError = qsTr("QField only lets plugins open files in the open project's folder. Move the file there, or open it in another app and paste its text above.");
      return;
    }
    const text = bytesToText(FileUtils.readFileContent(path));
    if (text.trim() === "") {
      importDialog.fileError = qsTr("Couldn't read that file.");
      return;
    }
    importDialog.fileError = "";
    importText.text = text;
  }

  // ---- Finding menus -----------------------------------------------------

  function isMenu(o) {
    return typeof o.itemAt === "function" && typeof o.popup === "function" && typeof o.dismiss === "function" && typeof o.title === "string";
  }

  function isSeparator(o) {
    return String(o).indexOf("MenuSeparator") !== -1;
  }

  function isShown(o) {
    return o.visible && o.height > 0 && o.opacity > 0;
  }

  // "ic_cogo_white_24dp" from "qrc:/themes/qfield/nodpi/ic_cogo_white_24dp.svg"
  function iconName(source) {
    return String(source).split("/").pop().replace(/\.svg$/, "");
  }

  // Walks QField's object tree from the main window. Returns its menus, and the
  // tool buttons from toolGroups as [{ "key", "item" }].
  function scanTree() {
    const menus = [];
    const tools = [];
    const seen = new Set();
    const stack = [];
    // Each entry: [object, name of the drawer it's in, or ""]
    const push = (value, drawer) => {
      if (value && typeof value === "object") {
        stack.push([value, drawer]);
      }
    };
    const pushAll = (list, drawer) => {
      if (list && typeof list === "object" && typeof list.length === "number") {
        for (let i = 0; i < list.length; i++) {
          push(list[i], drawer);
        }
      }
    };

    push(appWindow.contentItem, "");
    pushAll(appWindow.contentData, "");
    while (stack.length > 0) {
      const [o, parentDrawer] = stack.pop();
      if (seen.has(o)) {
        continue;
      }
      seen.add(o);
      const drawer = typeof o.name === "string" && o.name !== "" && typeof o.collapsed === "boolean" ? o.name : parentDrawer;
      if (isMenu(o)) {
        if (o !== profileMenu) {
          menus.push(o);
        }
      } else if (o.iconSource !== undefined) {
        const tool = toolsByIcon[iconName(o.iconSource)];
        if (tool && (tool.drawer === "" || tool.drawer === drawer)) {
          tools.push({
            "key": tool.key,
            "item": o
          });
        }
      }
      pushAll(o.data, drawer);
      pushAll(o.contentData, drawer);
      pushAll(o.contentChildren, drawer); // Container items, such as COGO operation buttons made by a Repeater
      if (o.item) {
        push(o.item, drawer); // Loader content
      }
    }
    return {
      "menus": menus,
      "tools": tools
    };
  }

  function hookMenus() {
    const found = scanTree();
    hookTools(found.tools);
    // Forget menus that have been destroyed since the last scan
    hookedMenus = hookedMenus.filter(m => {
      try {
        return m && typeof m.title === "string";
      } catch (e) {
        return false;
      }
    });
    for (const menu of found.menus) {
      if (hookedMenus.indexOf(menu) !== -1) {
        continue;
      }
      hookedMenus.push(menu);
      menu.aboutToShow.connect(plugin, function () {
        plugin.applyToMenu(menu);
      });
    }
  }

  // Returns { key, label } for a menu entry, or null if it can't be customized
  function describeEntry(menu, item) {
    if (!item || isSeparator(item)) {
      return null;
    }
    if (typeof item.text === "string") {
      // The long-press menu's coordinate line: its text changes every time, so key it by its icon
      if (menu.objectName === "canvasMenu" && item.icon && String(item.icon.source).indexOf("ic_copy") !== -1) {
        return {
          "key": "@coordinates",
          "label": qsTr("Coordinates (tap to copy)")
        };
      }
      const text = item.text.trim();
      return text !== "" ? {
        "key": text,
        "label": text
      } : null;
    }
    // Composite rows, such as Undo / Redo at the top of the main menu
    const texts = [];
    const children = item.children || [];
    for (let i = 0; i < children.length; i++) {
      const t = children[i].text;
      if (typeof t === "string" && t.trim() !== "") {
        texts.push(t.trim());
      }
    }
    return texts.length > 0 ? {
      "key": "@row:" + texts.join("|"),
      "label": texts.join(" / ")
    } : null;
  }

  // ---- Hiding entries ----------------------------------------------------

  function indexOfCollapsed(item) {
    for (let i = 0; i < collapsedItems.length; i++) {
      if (collapsedItems[i].item === item) {
        return i;
      }
    }
    return -1;
  }

  // Shrinks an entry to nothing. Its visible/enabled bindings stay untouched,
  // so QField's own show/hide and permission logic keeps working.
  function collapse(menu, item, isSeparatorItem) {
    item.height = 0;
    item.opacity = 0;
    if (indexOfCollapsed(item) === -1) {
      collapsedItems.push({
        "menu": menu,
        "item": item,
        "separator": isSeparatorItem
      });
    }
  }

  function restore(item) {
    const index = indexOfCollapsed(item);
    if (index !== -1) {
      collapsedItems.splice(index, 1);
    }
    item.opacity = 1;
    item.height = Qt.binding(function () {
      return item.visible ? (item.implicitHeight > 0 ? item.implicitHeight : 48) : 0;
    });
  }

  function applyToMenu(menu) {
    const title = menu.title;

    // Separators are re-evaluated on every opening
    for (const c of collapsedItems.filter(c => c.menu === menu && c.separator)) {
      restore(c.item);
    }

    let hiddenCount = 0;
    for (let i = 0; i < menu.count; i++) {
      const item = menu.itemAt(i);
      const entry = describeEntry(menu, item);
      if (!entry) {
        continue;
      }
      const key = title + "::" + entry.key;
      if (hidden[key] && key !== lockedKey) {
        collapse(menu, item, false);
        hiddenCount++;
      } else if (indexOfCollapsed(item) !== -1 || item.height === 0) {
        // A height of 0 can also be left by an earlier copy of the plugin (disabled,
        // or replaced by an update) whose height binding stopped with it
        restore(item);
      }
    }

    if (hiddenCount > 0) {
      // Entries only report themselves visible once the menu is on screen
      Qt.callLater(function () {
        plugin.tidySeparators(menu);
      });
    }
  }

  // ---- Hiding tool buttons ----------------------------------------------

  // Adds newly found buttons to toolButtons, with the size each has when shown
  function hookTools(found) {
    const kept = toolButtons.filter(t => {
      try {
        return t.item && typeof t.item.width === "number";
      } catch (e) {
        return false;
      }
    });
    for (const f of found) {
      if (!kept.some(t => t.item === f.item)) {
        const size = Math.max(f.item.width, f.item.height);
        kept.push({
          "key": f.key,
          "item": f.item,
          "size": size > 0 ? size : 40
        });
      }
    }
    toolButtons = kept;
    applyToTools();
  }

  function applyToTools() {
    for (const t of toolButtons) {
      try {
        if (hidden[t.key]) {
          collapseTool(t);
        } else if (indexOfCollapsed(t.item) !== -1 || t.item.width === 0) {
          // A width of 0 is either QField hiding the button, which the restored
          // binding repeats, or one left by an earlier copy of the plugin
          restoreTool(t);
        }
      } catch (e) {}
    }
  }

  // Zero size takes the button out of its drawer or bar, and it can't be tapped
  function collapseTool(t) {
    t.item.width = 0;
    t.item.height = 0;
    t.item.opacity = 0;
    if (indexOfCollapsed(t.item) === -1) {
      collapsedItems.push({
        "menu": null,
        "item": t.item,
        "separator": false,
        "size": t.size
      });
    }
  }

  // The size binding QField itself uses for buttons that come and go
  function restoreTool(t) {
    const index = indexOfCollapsed(t.item);
    if (index !== -1) {
      collapsedItems.splice(index, 1);
    }
    const item = t.item;
    const size = t.size;
    item.opacity = 1;
    item.width = Qt.binding(function () {
      return item.visible ? size : 0;
    });
    item.height = Qt.binding(function () {
      return item.visible ? size : 0;
    });
  }

  // ---- Separators --------------------------------------------------------

  // Collapses separators left leading, trailing or doubled up by hidden entries
  function tidySeparators(menu) {
    let seenContent = false;
    let pending = null;
    for (let i = 0; i < menu.count; i++) {
      const item = menu.itemAt(i);
      if (!item || !isShown(item)) {
        continue;
      }
      if (isSeparator(item)) {
        if (!seenContent || pending) {
          collapse(menu, item, true);
        } else {
          pending = item;
        }
      } else {
        seenContent = true;
        pending = null;
      }
    }
    if (pending) {
      collapse(menu, pending, true);
    }
  }

  // ---- Settings dialog ---------------------------------------------------

  ListModel {
    id: entriesModel
  }

  function refreshEntries() {
    hookMenus();
    const groups = {};
    const titles = [];
    for (const menu of hookedMenus) {
      const title = menu.title;
      if (!title) {
        continue;
      }
      if (!groups[title]) {
        groups[title] = {
          "seen": {},
          "entries": []
        };
        titles.push(title);
      }
      const group = groups[title];
      for (let i = 0; i < menu.count; i++) {
        const entry = describeEntry(menu, menu.itemAt(i));
        if (!entry || group.seen[entry.key]) {
          continue;
        }
        group.seen[entry.key] = true;
        group.entries.push(entry);
      }
    }

    titles.sort((a, b) => {
      const ia = preferredOrder.indexOf(a);
      const ib = preferredOrder.indexOf(b);
      if (ia !== -1 || ib !== -1) {
        return (ia === -1 ? 999 : ia) - (ib === -1 ? 999 : ib);
      }
      return a.localeCompare(b);
    });

    entriesModel.clear();
    for (const title of titles) {
      for (const entry of groups[title].entries) {
        const key = title + "::" + entry.key;
        entriesModel.append({
          "menuTitle": title,
          "key": key,
          "label": entry.label,
          "locked": key === lockedKey
        });
      }
    }
    // Tools are listed whether or not QField has made their buttons yet
    for (const group of toolGroups) {
      for (const tool of group.tools) {
        entriesModel.append({
          "menuTitle": group.title,
          "key": "@tool::" + tool.icon,
          "label": tool.label,
          "locked": false
        });
      }
    }
  }

  Dialog {
    id: configDialog
    parent: plugin.appWindow.contentItem
    modal: true
    font: Theme.defaultFont
    title: qsTr("Customize Menus")

    width: Math.min(parent.width - 24, 440)
    height: Math.min(parent.height - 48, 680)
    x: (parent.width - width) / 2
    y: (parent.height - height) / 2

    standardButtons: Dialog.Close

    onAboutToShow: {
      plugin.refreshEntries();
      const closeButton = standardButton(Dialog.Close);
      if (closeButton) {
        closeButton.text = qsTr("Close");
      }
    }

    ColumnLayout {
      anchors.fill: parent
      spacing: 8

      RowLayout {
        Layout.fillWidth: true
        spacing: 4

        ComboBox {
          id: profileCombo
          objectName: "profileCombo"
          Layout.fillWidth: true
          font: Theme.defaultFont
          model: plugin.profiles.map(p => p.name === plugin.defaultProfile ? qsTr("%1 (default)").arg(p.name) : p.name)

          // The model is rebuilt on every profile change, so the index is set again afterwards
          readonly property int wantedIndex: plugin.profileIndex(plugin.currentProfile)
          function syncIndex() {
            currentIndex = wantedIndex;
          }
          onWantedIndexChanged: Qt.callLater(syncIndex)
          onModelChanged: Qt.callLater(syncIndex)
          Component.onCompleted: syncIndex()

          onActivated: index => plugin.switchProfile(plugin.profiles[index].name)
        }

        QfToolButton {
          objectName: "profileMenuButton"
          iconSource: Theme.getThemeVectorIcon("ic_dot_menu_black_24dp")
          iconColor: Theme.mainTextColor
          bgcolor: "transparent"
          onClicked: profileMenu.popup(this, 0, height)
        }
      }

      Label {
        Layout.fillWidth: true
        text: plugin.currentProfile === plugin.defaultProfile ? qsTr("QField starts with this profile.") : qsTr("In use until QField restarts. QField starts with %1, the default.").arg(plugin.defaultProfile)
        wrapMode: Text.WordWrap
        font: Theme.tipFont
        color: Theme.secondaryTextColor
      }

      RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Label {
          Layout.fillWidth: true
          text: qsTr("Untick entries to hide them. Menus change the next time they open, tools straight away.")
          wrapMode: Text.WordWrap
          font: Theme.tipFont
          color: Theme.secondaryTextColor
        }

        Button {
          objectName: "showAllButton"
          text: qsTr("Show all")
          font: Theme.tipFont
          flat: true
          onClicked: plugin.showAll()
        }

        Button {
          objectName: "hideAllButton"
          text: qsTr("Hide all")
          font: Theme.tipFont
          flat: true
          onClicked: plugin.hideAll()
        }
      }

      ListView {
        id: entriesList
        objectName: "entriesList"
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        model: entriesModel

        section.property: "menuTitle"
        section.delegate: Column {
          width: entriesList.width
          topPadding: 14
          bottomPadding: 2

          Label {
            width: parent.width
            text: section
            font: Theme.strongFont
            color: Theme.mainColor
            wrapMode: Text.WordWrap
          }

          Label {
            width: parent.width
            text: plugin.hints[section] || ""
            visible: text !== ""
            font: Theme.tipFont
            color: Theme.secondaryTextColor
            wrapMode: Text.WordWrap
          }
        }

        delegate: CheckDelegate {
          width: entriesList.width
          text: model.locked ? model.label + " " + qsTr("(always shown)") : model.label
          font: Theme.defaultFont
          enabled: !model.locked
          checked: !plugin.hidden[model.key]
          onToggled: {
            plugin.setEntryHidden(model.key, !checked);
            // Tapping set checked directly; follow the profile again for Show all, Hide all and switching
            checked = Qt.binding(() => !plugin.hidden[model.key]);
          }
        }

        ScrollBar.vertical: ScrollBar {}
      }
    }
  }

  Menu {
    id: profileMenu
    font: Theme.defaultFont

    MenuItem {
      text: qsTr("New profile…")
      onTriggered: nameDialog.ask("new")
    }
    MenuItem {
      text: qsTr("Duplicate…")
      onTriggered: nameDialog.ask("duplicate")
    }
    MenuItem {
      text: qsTr("Rename…")
      onTriggered: nameDialog.ask("rename")
    }
    MenuItem {
      text: qsTr("Set as default")
      enabled: plugin.currentProfile !== plugin.defaultProfile
      onTriggered: plugin.setDefaultProfile(plugin.currentProfile)
    }
    MenuItem {
      text: qsTr("Delete…")
      enabled: plugin.profiles.length > 1
      onTriggered: deleteDialog.open()
    }
    MenuSeparator {}
    MenuItem {
      text: qsTr("Export…")
      onTriggered: exportDialog.open()
    }
    MenuItem {
      text: qsTr("Import…")
      onTriggered: importDialog.open()
    }
  }

  // Asks for a profile name: for a new profile, a copy of the current one, or a rename
  Dialog {
    id: nameDialog
    parent: plugin.appWindow.contentItem
    modal: true
    font: Theme.defaultFont
    width: Math.min(parent.width - 24, 360)
    x: (parent.width - width) / 2
    y: Math.max(12, (parent.height - height) / 4) // clear of the on-screen keyboard

    property string mode: "new"
    property string original: ""
    readonly property string problem: plugin.nameProblem(nameField.text, mode === "rename" ? original : "")

    title: mode === "rename" ? qsTr("Rename profile") : mode === "duplicate" ? qsTr("Duplicate profile") : qsTr("New profile")
    standardButtons: Dialog.Ok | Dialog.Cancel

    function ask(newMode) {
      mode = newMode;
      original = plugin.currentProfile;
      if (newMode === "rename") {
        nameField.text = original;
      } else if (newMode === "duplicate") {
        nameField.text = plugin.uniqueName(original, plugin.profileNames);
      } else {
        nameField.text = plugin.freeProfileName();
      }
      open();
    }

    onAboutToShow: {
      const okButton = standardButton(Dialog.Ok);
      if (okButton) {
        okButton.enabled = Qt.binding(() => nameDialog.problem === "");
      }
    }

    onOpened: {
      nameField.selectAll();
      nameField.forceActiveFocus();
    }

    onAccepted: {
      if (problem !== "") {
        return;
      }
      const name = nameField.text.trim();
      if (mode === "rename") {
        plugin.renameProfile(original, name);
      } else {
        plugin.addProfile(name, mode === "duplicate" ? plugin.hiddenKeysOf(original) : []);
        plugin.switchProfile(name);
      }
    }

    ColumnLayout {
      anchors.fill: parent
      spacing: 6

      Label {
        Layout.fillWidth: true
        visible: nameDialog.mode === "new"
        text: qsTr("A new profile starts with every entry shown.")
        wrapMode: Text.WordWrap
        font: Theme.tipFont
        color: Theme.secondaryTextColor
      }

      TextField {
        id: nameField
        objectName: "nameField"
        Layout.fillWidth: true
        font: Theme.defaultFont
        onAccepted: {
          if (nameDialog.problem === "") {
            nameDialog.accept();
          }
        }
      }

      Label {
        Layout.fillWidth: true
        text: nameDialog.problem
        visible: text !== ""
        wrapMode: Text.WordWrap
        font: Theme.tipFont
        color: Theme.errorColor
      }
    }
  }

  Dialog {
    id: deleteDialog
    parent: plugin.appWindow.contentItem
    modal: true
    font: Theme.defaultFont
    width: Math.min(parent.width - 24, 360)
    x: (parent.width - width) / 2
    y: (parent.height - height) / 2
    title: qsTr("Delete profile")
    standardButtons: Dialog.Ok | Dialog.Cancel

    onAboutToShow: {
      const okButton = standardButton(Dialog.Ok);
      if (okButton) {
        okButton.text = qsTr("Delete");
      }
    }

    onAccepted: plugin.deleteProfile(plugin.currentProfile)

    Label {
      width: parent.width
      text: plugin.currentProfile === plugin.defaultProfile ? qsTr("Delete %1? It's the default, so %2 becomes the default.").arg(plugin.currentProfile).arg(plugin.profiles.length > 1 ? plugin.profiles.find(p => p.name !== plugin.currentProfile).name : "") : qsTr("Delete %1?").arg(plugin.currentProfile)
      wrapMode: Text.WordWrap
    }
  }

  Dialog {
    id: exportDialog
    parent: plugin.appWindow.contentItem
    modal: true
    font: Theme.defaultFont
    width: Math.min(parent.width - 24, 400)
    x: (parent.width - width) / 2
    y: (parent.height - height) / 2
    title: qsTr("Export profiles")
    standardButtons: Dialog.Close

    property bool allProfiles: false
    property string savedPath: ""
    property string saveError: ""
    readonly property var names: allProfiles ? plugin.profileNames : [plugin.currentProfile]

    onAboutToShow: {
      allProfiles = false;
      thisProfileRadio.checked = true;
      savedPath = "";
      saveError = "";
      const closeButton = standardButton(Dialog.Close);
      if (closeButton) {
        closeButton.text = qsTr("Close");
      }
    }

    function save() {
      savedPath = plugin.writeExportFile(names);
      saveError = savedPath === "" ? qsTr("Couldn't write the file in the project folder.") : "";
      return savedPath;
    }

    ColumnLayout {
      anchors.fill: parent
      spacing: 6

      RadioButton {
        id: thisProfileRadio
        Layout.fillWidth: true
        text: qsTr("This profile: %1").arg(plugin.currentProfile)
        checked: true
        onToggled: exportDialog.allProfiles = !checked
      }

      RadioButton {
        Layout.fillWidth: true
        text: qsTr("All profiles (%1)").arg(plugin.profiles.length)
        onToggled: exportDialog.allProfiles = checked
      }

      Button {
        Layout.fillWidth: true
        text: qsTr("Copy to clipboard")
        onClicked: {
          platformUtilities.copyTextToClipboard(plugin.exportJson(exportDialog.names));
          plugin.toast(qsTr("Profiles copied. Use Import to paste them in."));
        }
      }

      Button {
        Layout.fillWidth: true
        text: qsTr("Save file in project folder")
        enabled: plugin.projectFolder !== ""
        onClicked: exportDialog.save()
      }

      Button {
        Layout.fillWidth: true
        visible: plugin.canSendFiles
        text: qsTr("Send file…")
        enabled: plugin.projectFolder !== ""
        onClicked: {
          const path = exportDialog.save();
          if (path !== "") {
            platformUtilities.sendDatasetTo(path);
          }
        }
      }

      Label {
        Layout.fillWidth: true
        text: exportDialog.saveError !== "" ? exportDialog.saveError : exportDialog.savedPath !== "" ? qsTr("Saved as %1").arg(exportDialog.savedPath) : plugin.projectFolder === "" ? qsTr("Open a project to save a file. QField only lets plugins write files in the open project's folder.") : ""
        visible: text !== ""
        wrapMode: Text.WrapAnywhere
        font: Theme.tipFont
        color: exportDialog.saveError !== "" ? Theme.errorColor : Theme.secondaryTextColor
      }
    }
  }

  Dialog {
    id: importDialog
    parent: plugin.appWindow.contentItem
    modal: true
    font: Theme.defaultFont
    width: Math.min(parent.width - 24, 440)
    height: Math.min(parent.height - 48, 520)
    x: (parent.width - width) / 2
    y: (parent.height - height) / 2
    title: qsTr("Import profiles")
    standardButtons: Dialog.Ok | Dialog.Cancel

    property string fileError: ""
    readonly property var parsed: plugin.parseProfiles(importText.text)

    onAboutToShow: {
      fileError = "";
      importText.text = "";
      // Offer what Export copied, if it's on the clipboard
      const clipboard = platformUtilities.getTextFromClipboard();
      if (clipboard && plugin.parseProfiles(clipboard).profiles.length > 0) {
        importText.text = clipboard;
      }
      const okButton = standardButton(Dialog.Ok);
      if (okButton) {
        okButton.text = qsTr("Import");
        okButton.enabled = Qt.binding(() => importDialog.parsed.profiles.length > 0);
      }
    }

    onAccepted: {
      if (parsed.profiles.length === 0) {
        return;
      }
      const added = plugin.importProfiles(parsed.profiles);
      plugin.toast(qsTr("Imported: %1").arg(added.join(", ")));
    }

    ColumnLayout {
      anchors.fill: parent
      spacing: 6

      Label {
        Layout.fillWidth: true
        text: qsTr("Paste text from Export, or open an exported file in the project folder. A profile whose name is taken gets a number added.")
        wrapMode: Text.WordWrap
        font: Theme.tipFont
        color: Theme.secondaryTextColor
      }

      RowLayout {
        Layout.fillWidth: true

        Button {
          Layout.fillWidth: true
          text: qsTr("Paste")
          onClicked: {
            importDialog.fileError = "";
            importText.text = platformUtilities.getTextFromClipboard();
          }
        }

        Button {
          Layout.fillWidth: true
          text: qsTr("Open file…")
          enabled: plugin.projectFolder !== ""
          onClicked: {
            importFileDialog.currentFolder = plugin.folderUrl(plugin.projectFolder);
            importFileDialog.open();
          }
        }
      }

      ScrollView {
        Layout.fillWidth: true
        Layout.fillHeight: true

        TextArea {
          id: importText
          objectName: "importText"
          wrapMode: TextEdit.WrapAnywhere
          font: Theme.tipFont
          placeholderText: qsTr("Exported profiles")
        }
      }

      Label {
        Layout.fillWidth: true
        text: importDialog.fileError !== "" ? importDialog.fileError : importDialog.parsed.error !== "" ? importDialog.parsed.error : importDialog.parsed.profiles.length > 0 ? qsTr("Found: %1").arg(importDialog.parsed.profiles.map(p => p.name).join(", ")) : ""
        visible: text !== ""
        wrapMode: Text.WordWrap
        font: Theme.tipFont
        color: importDialog.fileError !== "" || importDialog.parsed.error !== "" ? Theme.errorColor : Theme.secondaryTextColor
      }
    }
  }

  FileDialog {
    id: importFileDialog
    title: qsTr("Open exported profiles")
    nameFilters: [qsTr("Profile files (*.json)"), qsTr("All files (*)")]
    onAccepted: plugin.readImportFile(selectedFile)
  }
}
