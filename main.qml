import QtCore
import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import org.qfield
import Theme

/**
 * Menu Customizer: hide the QField menu entries, buttons and tools you never use.
 *
 * In QField, open the Plugin Manager and tap this plugin's configure (gear)
 * button. The settings dialog is a tree with three branches:
 * - App: QField's own menus (including the ones beside attribute form fields),
 *   map and side panel buttons, and editing tools. Saved in the profile.
 * - This project: menus built from the open project, such as print layouts and
 *   sensors. Saved for that project only.
 * - Plugins: buttons that other plugins add. Saved in the profile.
 * Untick what you want hidden. Menus change the next time each one opens;
 * buttons and tools change straight away.
 *
 * QField starts with the default profile, and the drop-down switches to another
 * one until QField restarts.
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

  // Choices for each project, by project file: { "<file>": { "hidden": [keys], "seen": [keys] } }.
  // "seen" keeps entries of project menus that QField only fills when they open.
  property var projectChoices: ({})

  // What's hidden now, from the current profile and the open project: key -> true.
  // Keys are "<menu title>::<entry key>", "@tool::<id>" or "@plugin::<place>::<id>".
  property var hidden: ({})

  readonly property var profileNames: profiles.map(p => p.name)

  // The open project's file, or "" when no project is open
  readonly property string projectFile: typeof qgisProject !== "undefined" && qgisProject && qgisProject.fileName ? String(qgisProject.fileName) : ""

  // The open project's folder, or "" when no project is open. QField only
  // lets plugins read and write files inside it.
  readonly property string projectFolder: projectFile !== "" ? qgisProject.homePath : ""

  // QField's version: entries seen in menus QField makes on the fly are kept per version
  readonly property string qfieldVersion: typeof appVersion !== "undefined" && appVersion ? String(appVersion) : ""

  // Keys of entries seen in this QField version's on-demand menus (onDemandMenus): key -> true
  property var seenKeys: ({})

  // Whether this device can hand a file to other apps (Android and iOS)
  readonly property bool canSendFiles: (platformUtilities.capabilities & PlatformUtilities.CustomSend) !== 0

  // Marks exported profile text, so import can recognise it
  readonly property string exportFormat: "qfield-menu-customizer-profiles"

  // Buttons that can be hidden. QField gives most of them no text, so the labels
  // are ours. A button is found by its icon ("icons" when QField changes it with
  // the button's state), narrowed down by "drawer" or "property" where other
  // buttons share the icon, or by its object name. A "drawer" of "@pie" means one
  // of QField's ring menus. "fade" makes a button see-through and untouchable
  // instead of shrinking it: the search bar's size follows its own state, and a
  // ring spaces its buttons by their number. "lift" hides the item that many
  // parents up instead of the button itself.
  readonly property var toolGroups: [
    {
      "title": qsTr("Map Buttons"),
      "hint": qsTr("On the map"),
      "drawer": "",
      "tools": [
        {
          "objectName": "locatorItem",
          "fade": true,
          "label": qsTr("Search bar")
        },
        {
          "icon": "ic_location_white_24dp",
          "icons": ["ic_location_disabled_white_24dp", "ic_location_white_24dp", "ic_location_valid_white_24dp", "ic_location_tracking_white_24dp"],
          "property": "followActive",
          "label": qsTr("Positioning (its long-press opens Positioning Options)")
        },
        {
          "icon": "ic_elevation_white_24dp",
          "label": qsTr("Elevation profile, in the measure tool")
        }
      ]
    },
    {
      "title": qsTr("Location Marker Buttons"),
      "hint": qsTr("Ring of buttons when you tap your location on the map. Hidden ones leave a gap."),
      "drawer": "@pie",
      "tools": [
        {
          "icon": "ic_location_cursor_lock_white_24dp",
          "fade": true,
          "label": qsTr("Lock the coordinate cursor to your location")
        },
        {
          "icon": "ic_location_canvas_lock_white_24dp",
          "fade": true,
          "label": qsTr("Lock the map to your location")
        },
        {
          "icon": "ic_add_bookmark_black_24dp",
          "fade": true,
          "label": qsTr("Add a bookmark at your location")
        },
        {
          "icon": "ic_copy_black_24dp",
          "fade": true,
          "label": qsTr("Copy your location")
        },
        {
          "icon": "ic_info_white_24dp",
          "fade": true,
          "label": qsTr("Show position information")
        },
        {
          "icon": "directions_walk_24dp",
          "fade": true,
          "label": qsTr("Tracking")
        },
        {
          // In the middle of the ring, on a round background of its own
          "icon": "ic_geometry_mixed_24dp",
          "fade": true,
          "lift": 2,
          "label": qsTr("Features here, in the middle when there are any")
        }
      ]
    },
    {
      "title": qsTr("Destination Marker Buttons"),
      "hint": qsTr("Ring of buttons when you tap the navigation destination on the map. Hidden ones leave a gap."),
      "drawer": "@pie",
      "tools": [
        {
          "icon": "ic_delete_forever_white_24dp",
          "fade": true,
          "label": qsTr("Clear destination")
        },
        {
          "icon": "ic_radar_grey_24dp",
          "fade": true,
          "label": qsTr("Always show the precise view")
        }
      ]
    },
    {
      "title": qsTr("Side Panel Buttons"),
      "hint": qsTr("Top row of the side panel that the menu button opens"),
      "drawer": "",
      "tools": [
        {
          "objectName": "MeasurementButton",
          "label": qsTr("Measure")
        },
        {
          "objectName": "View3DButton",
          "label": qsTr("3D view")
        },
        {
          "objectName": "PrintItemButton",
          "label": qsTr("Print")
        },
        {
          "objectName": "CloudButton",
          "label": qsTr("QFieldCloud")
        }
      ]
    },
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

  // Icon name or object name -> { "key", "drawer", "property", "fade" }.
  // Tool keys don't depend on QField's language.
  readonly property var toolsByIcon: toolLookup("icon")
  readonly property var toolsByName: toolLookup("objectName")

  readonly property string mainMenuTitle: qsTranslate("qgismobileapp", "Main Menu")
  readonly property string canvasMenuTitle: qsTranslate("qgismobileapp", "Map Canvas Options")

  // Key for the sub-menus QField adds to Map Canvas Options, one per feature
  // under a long-press. Their titles are feature names, so they share this key.
  readonly property string identifiedFeatureTitle: "@identifiedFeature"

  // Menus QField makes on the fly: one per field or related feature of an open
  // feature form, and one per feature under a long-press on the map. They're
  // listed from here, so they show in the settings dialog when none exists.
  // Entries are QField's own texts; one with "prefix" matches an entry whose
  // text goes on with a name. "property" recognises a menu whose title changes;
  // "parent" is the menu it's listed under.
  readonly property var onDemandMenus: [
    {
      "title": qsTranslate("EditorWidgetBase", "Item Menu"),
      "name": qsTr("Field Menu"),
      "hint": qsTr("Menu button beside a text or attachment field in the attribute form"),
      "entries": [qsTranslate("TextEdit", "Copy Text"), qsTranslate("TextEdit", "Paste Text"), qsTranslate("TextEdit", "Scan Code"), qsTranslate("ExternalResource", "Take a photo"), qsTranslate("ExternalResource", "Take a video"), qsTranslate("ExternalResource", "Record an audio clip"), qsTranslate("ExternalResource", "Attach a file"), qsTranslate("ExternalResource", "Attach a gallery item"), qsTranslate("ExternalResource", "Draw a sketch")]
    },
    {
      "title": qsTranslate("RelationEditorBase", "Child Menu"),
      "name": qsTr("Related Feature Menu"),
      "hint": qsTr("Menu button beside a related feature in the attribute form"),
      "entries": [qsTranslate("RelationEditorBase", "Open Form"), qsTranslate("RelationEditorBase", "Copy Feature Attributes"), qsTranslate("RelationEditorBase", "Print Atlas Feature to PDF"), qsTranslate("RelationEditorBase", "Delete Feature")]
    },
    {
      "title": identifiedFeatureTitle,
      "property": "fid",
      "parent": canvasMenuTitle,
      "name": qsTr("Identified Feature"),
      "hint": qsTr("Sub-menu for each feature where you long-pressed the map"),
      "entries": [
        {
          "prefix": qsTranslate("qgismobileapp", "Layer:"),
          "key": "@layer",
          "label": qsTr("Layer: (name)")
        },
        {
          "prefix": qsTranslate("qgismobileapp", "Feature:"),
          "key": "@feature",
          "label": qsTr("Feature: (name)")
        },
        qsTranslate("qgismobileapp", "Open Feature Form"), qsTranslate("qgismobileapp", "Cut Feature"), qsTranslate("qgismobileapp", "Copy Feature"), qsTranslate("qgismobileapp", "Duplicate Feature")]
    }
  ]

  // Map Canvas Options' entry for all the identified feature sub-menus
  readonly property var identifiedFeaturesEntry: ({
      "key": "@identifiedFeatures",
      "label": qsTr("Identified features (a sub-menu each)"),
      "prefix": ""
    })

  // Menus built from the open project. Their choices are saved for that project.
  readonly property var projectMenus: [
    {
      "title": qsTranslate("qgismobileapp", "Print"),
      "hint": qsTr("Print button, when the project has several layouts")
    },
    {
      "title": qsTranslate("NavigationBar", "Print Atlas Feature(s)"),
      "hint": qsTr("Feature menus > print")
    },
    {
      "title": qsTranslate("RelationEditorBase", "Print Atlas Feature(s)"),
      "hint": qsTr("Feature menus > print")
    },
    {
      "title": qsTranslate("qgismobileapp", "Paste Into Layer"),
      "hint": qsTr("Sub-menu of the map long-press menu, with a feature copied")
    },
    {
      "title": qsTranslate("qgismobileapp", "Sensors"),
      "hint": qsTr("Main Menu > Sensors")
    }
  ]
  readonly property var projectMenuTitles: projectMenus.map(m => m.title).filter((t, i, all) => all.indexOf(t) === i)

  // Where plugins put their buttons: QField's iface.addItemTo...Toolbar()
  readonly property var pluginPlaces: [
    {
      "objectName": "pluginsToolbar",
      "name": qsTr("On the map"),
      "hint": qsTr("Below the search bar")
    },
    {
      "objectName": "canvasMenuActionsToolbar",
      "name": qsTr("Map Canvas Options"),
      "hint": qsTr("Top row of the map long-press menu")
    },
    {
      "objectName": "dashboardActionsToolbar",
      "name": qsTr("Side panel"),
      "hint": qsTr("Top row of the side panel, after QField's own buttons")
    }
  ]

  // Tool and plugin buttons found so far: [{ "key", "item", "width", "height", "fade", "plugin", "label" }]
  property var toolButtons: []

  // Menus that already have our aboutToShow handler attached
  property var hookedMenus: []

  // Plugin button places whose new children we look out for
  property var watchedPlaces: []

  // Entries and buttons we collapsed, so they can be brought back
  property var collapsedItems: []

  // The row of plugin buttons at the top of Map Canvas Options and the divider
  // under it, whether we're sizing the row, and the height QField gives it
  property var pluginRow: null
  property var pluginRowDivider: null
  property bool pluginRowSized: false
  property real pluginRowHeight: 48
  readonly property string addBookmarkText: qsTranslate("qgismobileapp", "Add Bookmark")

  // The main menu's Settings entry always stays visible: Settings also opens the
  // Plugin Manager, so it's the way back here. It's recognised by its text, or
  // by its icon if QField renames it or its menu.
  readonly property string settingsText: qsTranslate("qgismobileapp", "Settings")
  readonly property string lockedKey: mainMenuTitle + "::" + settingsText
  readonly property string lockedIcon: "ic_tune_white_24dp"

  // App menus listed first, in this order (titles use QField's own translations)
  readonly property var preferredOrder: [mainMenuTitle, canvasMenuTitle, qsTranslate("qgismobileapp", "Positioning Options"), qsTranslate("qgismobileapp", "Navigation Options"), qsTranslate("NavigationBar", "Feature Menu"), qsTranslate("NavigationBar", "Feature List Menu"), qsTranslate("FeatureForm", "Feature Form Menu")].concat(onDemandMenus.map(m => m.title))

  // Names shown for menus whose QField title is never on screen
  readonly property var menuNames: {
    const names = {};
    for (const m of onDemandMenus) {
      names[m.title] = m.name;
    }
    return names;
  }

  readonly property var hints: {
    const h = {};
    h[mainMenuTitle] = qsTr("Long-press the menu button at the top left, or the menu button in the side panel");
    h[canvasMenuTitle] = qsTr("Long-press (or right-click) the map");
    h[qsTranslate("qgismobileapp", "Positioning Options")] = qsTr("Long-press the positioning (GNSS) button");
    h[qsTranslate("qgismobileapp", "Navigation Options")] = qsTr("Long-press the navigation button");
    h[qsTranslate("NavigationBar", "Feature Menu")] = qsTr("Menu button at the top of an open feature");
    h[qsTranslate("NavigationBar", "Feature List Menu")] = qsTr("Menu button above the list of identified features");
    h[qsTranslate("FeatureForm", "Feature Form Menu")] = qsTr("Menu button in the attribute form");
    h[qsTranslate("LayerTreeItemProperties", "Show Features Menu")] = qsTr("Layer properties > Show features drop-down");
    for (const m of onDemandMenus) {
      h[m.title] = m.hint;
    }
    for (let i = projectMenus.length - 1; i >= 0; i--) {
      h[projectMenus[i].title] = projectMenus[i].hint;
    }
    for (const group of toolGroups) {
      h[group.title] = group.hint;
    }
    return h;
  }

  // Keys: "profileList" (JSON list, as in plugin.profiles), "defaultProfile",
  // "projectChoices" (JSON, as in plugin.projectChoices) and "seenEntries"
  // (JSON: { "version", "keys" }). Read and written with value() and
  // setValue(), which save at once; property changes are only saved after a
  // delay, and are lost if QField is closed first.
  Settings {
    id: settings
    category: "qfieldMenuCustomizer"
    // Version 0.1 kept a single set of hidden entries here. It becomes the first profile.
    property string hiddenEntries: "[]"
  }

  Connections {
    target: iface

    // Picks up menus and buttons created after startup
    function onLoadProjectEnded() {
      plugin.hookMenus();
    }
  }

  // QField makes plugins outside its window. This item is put in the window to
  // reach the window's overlay, where popups go when they open.
  Item {
    id: windowProbe
    parent: plugin.appWindow.contentItem
    visible: false
    readonly property var overlay: Overlay.overlay
  }

  // Menus QField makes while running, such as the ones beside attribute form
  // fields, are caught as they open: an opening popup goes into the window's
  // overlay, just before aboutToShow.
  Connections {
    target: windowProbe.overlay || null

    function onChildrenChanged() {
      plugin.hookOpeningMenus();
    }
  }

  onProjectFileChanged: rebuildHidden()

  // Buttons and tools follow what's hidden straight away; menus when they next open
  onHiddenChanged: applyToTools()

  Component.onCompleted: {
    loadSeenKeys();
    loadProjectChoices();
    loadProfiles();
    hookMenus();
  }

  Component.onDestruction: {
    // Plugin disabled or uninstalled: put collapsed entries and buttons back.
    // A QField restart restores them fully.
    // Fixed sizes: bindings made here stop updating once the plugin is gone.
    for (const c of collapsedItems) {
      try {
        c.item.opacity = 1;
        if (c.fade) {
          c.item.enabled = true;
        } else if (c.width) {
          c.item.width = c.width;
          c.item.height = c.height;
        } else {
          c.item.height = c.item.implicitHeight > 0 ? c.item.implicitHeight : 48;
        }
      } catch (e) {}
    }
    collapsedItems = [];
    try {
      if (pluginRowSized && isAlive(pluginRow)) {
        pluginRow.height = pluginRow.children.length > 0 ? pluginRowHeight : 0;
      }
      if (isAlive(pluginRowDivider) && isAlive(pluginRow) && pluginRow.children.length === 0) {
        pluginRowDivider.height = 0;
      }
    } catch (e) {}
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

  // ---- Profiles and project choices ---------------------------------------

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

  function loadProjectChoices() {
    let data = {};
    try {
      data = JSON.parse(String(settings.value("projectChoices", "")) || "{}");
    } catch (e) {
      data = {};
    }
    const clean = {};
    if (data && typeof data === "object" && !Array.isArray(data)) {
      for (const file of Object.keys(data)) {
        const c = data[file];
        if (c && typeof c === "object") {
          clean[file] = {
            "hidden": cleanKeys(c.hidden),
            "seen": cleanKeys(c.seen)
          };
        }
      }
    }
    projectChoices = clean;
  }

  function saveProjectChoices() {
    settings.setValue("projectChoices", JSON.stringify(projectChoices));
    settings.sync();
  }

  // The open project's choices: { "hidden", "seen" }
  function projectEntry() {
    const c = projectFile !== "" ? projectChoices[projectFile] : null;
    return c ? c : {
      "hidden": [],
      "seen": []
    };
  }

  function setProjectEntry(hiddenList, seenList) {
    const all = Object.assign({}, projectChoices);
    if (hiddenList.length === 0 && seenList.length === 0) {
      delete all[projectFile];
    } else {
      all[projectFile] = {
        "hidden": hiddenList,
        "seen": seenList
      };
    }
    projectChoices = all;
  }

  // Whether an entry belongs to a menu built from the project
  function isProjectKey(key) {
    const end = key.indexOf("::");
    return end > 0 && projectMenuTitles.indexOf(key.substring(0, end)) !== -1;
  }

  function currentProfileKeys() {
    const index = profileIndex(currentProfile);
    return index === -1 ? [] : profiles[index].hidden;
  }

  // Puts together what the current profile and the open project hide
  function rebuildHidden() {
    const map = {};
    for (const key of currentProfileKeys()) {
      map[key] = true;
    }
    for (const key of projectEntry().hidden) {
      map[key] = true;
    }
    hidden = map;
  }

  // Puts a profile in use
  function switchProfile(name) {
    if (profileIndex(name) === -1) {
      return;
    }
    currentProfile = name;
    rebuildHidden();
  }

  // Hides or shows entries. Project menu entries are saved for the open project,
  // everything else in the current profile. Showing an entry also takes it out
  // of the profile, where versions before 0.3 kept project menu entries.
  function setKeysHidden(keys, isHidden) {
    let profileKeys = currentProfileKeys().slice();
    const entry = projectEntry();
    let projectKeys = entry.hidden.slice();
    for (const key of keys) {
      if (isHidden) {
        const list = isProjectKey(key) && projectFile !== "" ? projectKeys : profileKeys;
        if (list.indexOf(key) === -1) {
          list.push(key);
        }
      } else {
        profileKeys = profileKeys.filter(k => k !== key);
        projectKeys = projectKeys.filter(k => k !== key);
      }
    }
    profiles = profiles.map(p => p.name === currentProfile ? {
        "name": p.name,
        "hidden": profileKeys
      } : p);
    saveProfiles();
    if (projectFile !== "") {
      setProjectEntry(projectKeys, entry.seen);
      saveProjectChoices();
    }
    rebuildHidden();
  }

  function setEntryHidden(key, isHidden) {
    setKeysHidden([key], isHidden);
  }

  // Shows everything the profile and the open project hide
  function showAll() {
    setKeysHidden(Object.keys(hidden), false);
  }

  // Hides every entry the settings dialog lists, except the one that always stays.
  // Entries of menus not found this time stay as they were.
  function hideAll() {
    if (!treeKeys["app"]) {
      buildTree();
    }
    setKeysHidden((treeKeys["app"] || []).concat(treeKeys["project"] || [], treeKeys["plugins"] || []), true);
  }

  // Remembers entries seen in on-demand menus, for this QField version
  function rememberSeen(keys) {
    const fresh = keys.filter(k => !seenKeys[k]);
    if (fresh.length === 0) {
      return;
    }
    const map = Object.assign({}, seenKeys);
    for (const key of fresh) {
      map[key] = true;
    }
    seenKeys = map;
    settings.setValue("seenEntries", JSON.stringify({
      "version": qfieldVersion,
      "keys": Object.keys(map)
    }));
    settings.sync();
  }

  function loadSeenKeys() {
    let data = null;
    try {
      data = JSON.parse(String(settings.value("seenEntries", "")) || "null");
    } catch (e) {
      data = null;
    }
    const map = {};
    if (data && data.version === qfieldVersion) {
      for (const key of cleanKeys(data.keys)) {
        map[key] = true;
      }
    }
    seenKeys = map;
  }

  // Remembers the open project's menu entries, as some menus are only filled when they open
  function rememberProjectSeen(keys) {
    if (projectFile === "") {
      return;
    }
    const entry = projectEntry();
    const fresh = keys.filter(k => entry.seen.indexOf(k) === -1);
    if (fresh.length > 0) {
      setProjectEntry(entry.hidden, entry.seen.concat(fresh));
      saveProjectChoices();
    }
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

  // ---- Finding menus and buttons ------------------------------------------

  function isMenu(o) {
    return typeof o.itemAt === "function" && typeof o.popup === "function" && typeof o.dismiss === "function" && typeof o.title === "string";
  }

  // QField's ring menus (QfToolButtonPie): menus that lay buttons out in a circle
  function isPie(o) {
    return isMenu(o) && typeof o.numberOfButtons === "number" && typeof o.bandWidth === "number";
  }

  function isSeparator(o) {
    return String(o).indexOf("MenuSeparator") !== -1;
  }

  function isShown(o) {
    return o.visible && o.height > 0 && o.opacity > 0;
  }

  // Whether a QML object still exists
  function isAlive(o) {
    try {
      return !!o && typeof o.objectName === "string";
    } catch (e) {
      return false;
    }
  }

  // "ic_cogo_white_24dp" from "qrc:/themes/qfield/nodpi/ic_cogo_white_24dp.svg"
  function iconName(source) {
    return String(source).split("/").pop().replace(/\.svg$/, "");
  }

  function toolKey(tool) {
    return "@tool::" + (tool.icon || tool.objectName);
  }

  // Icon name or object name -> { "key", "drawer", "property", "fade", "lift" }
  function toolLookup(field) {
    const map = {};
    for (const group of toolGroups) {
      for (const tool of group.tools) {
        const names = field === "icon" ? (tool.icons || (tool.icon ? [tool.icon] : [])) : (tool.objectName ? [tool.objectName] : []);
        for (const name of names) {
          map[name] = {
            "key": toolKey(tool),
            "drawer": group.drawer,
            "property": tool.property || "",
            "fade": !!tool.fade,
            "lift": tool.lift || 0
          };
        }
      }
    }
    return map;
  }

  // The toolGroups entry for a button, or null
  function matchTool(o, drawer) {
    let tool = null;
    if (o.iconSource !== undefined) {
      tool = toolsByIcon[iconName(o.iconSource)];
    }
    if (!tool && o.objectName) {
      tool = toolsByName[o.objectName];
    }
    if (tool && typeof tool.key === "string" && (tool.drawer === "" || tool.drawer === drawer) && (tool.property === "" || o[tool.property] !== undefined)) {
      return tool;
    }
    return null;
  }

  // The key a menu's entries are saved under: its title, or a fixed one for a
  // menu whose title changes
  function menuTitle(menu) {
    for (const m of onDemandMenus) {
      if (m.property && menu[m.property] !== undefined) {
        return m.title;
      }
    }
    return menu.title;
  }

  function onDemandMenu(title) {
    return onDemandMenus.find(m => m.title === title) || null;
  }

  // Entries listed for a menu even when QField hasn't made them: [{ "key", "label", "prefix" }]
  function catalogOf(title) {
    const m = onDemandMenu(title);
    if (m) {
      return m.entries.map(e => typeof e === "string" ? {
          "key": e,
          "label": e,
          "prefix": ""
        } : e);
    }
    return title === canvasMenuTitle ? [identifiedFeaturesEntry] : [];
  }

  // Walks QField's object tree from the main window. Returns its menus, the
  // buttons from toolGroups as [{ "key", "item", "fade" }], and the places
  // where plugins put buttons.
  function scanTree() {
    const menus = [];
    const tools = [];
    const places = [];
    const placeNames = pluginPlaces.map(p => p.objectName);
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
      const pie = isPie(o);
      const drawer = pie ? "@pie" : typeof o.name === "string" && o.name !== "" && typeof o.collapsed === "boolean" ? o.name : parentDrawer;
      if (isMenu(o)) {
        if (o !== profileMenu && !pie) {
          menus.push(o);
        }
      } else {
        const tool = matchTool(o, drawer);
        if (tool) {
          let item = o;
          for (let n = 0; n < tool.lift && item.parent; n++) {
            item = item.parent;
          }
          tools.push({
            "key": tool.key,
            "item": item,
            "fade": tool.fade
          });
        }
        if (o.objectName && placeNames.indexOf(o.objectName) !== -1) {
          places.push(o);
        }
      }
      pushAll(o.data, drawer);
      pushAll(o.contentData, drawer);
      pushAll(o.contentChildren, drawer); // Container items, such as COGO operation buttons made by a Repeater
      if (o.item) {
        push(o.item, drawer); // Loader content
      }
      if (pie) {
        push(o.contentItem, drawer); // the ring's middle button
      }
    }
    return {
      "menus": menus,
      "tools": tools,
      "places": places
    };
  }

  function hookMenus() {
    const found = scanTree();
    forgetDestroyed();
    watchPlaces(found.places);
    let tools = found.tools;
    for (const place of found.places) {
      tools = tools.concat(pluginButtonsIn(place));
    }
    hookTools(tools);
    for (const menu of found.menus) {
      hookMenu(menu);
    }
    fitPluginRow();
  }

  // Attaches our aboutToShow handler, once per menu. Returns whether the menu is new.
  function hookMenu(menu) {
    if (menu === profileMenu || hookedMenus.indexOf(menu) !== -1) {
      return false;
    }
    hookedMenus.push(menu);
    menu.aboutToShow.connect(plugin, function () {
      plugin.applyToMenu(menu);
    });
    return true;
  }

  // Forgets menus and items destroyed since, such as those of a closed feature form
  function forgetDestroyed() {
    hookedMenus = hookedMenus.filter(m => isAlive(m));
    collapsedItems = collapsedItems.filter(c => isAlive(c.item));
  }

  // Hooks menus QField made after the last scan as they open, and applies the
  // profile to them straight away in case aboutToShow came first
  function hookOpeningMenus() {
    const children = windowProbe.overlay ? windowProbe.overlay.children : [];
    for (let i = 0; i < children.length; i++) {
      const menu = menuOfPopupItem(children[i]);
      if (menu && menu !== profileMenu && hookedMenus.indexOf(menu) === -1) {
        forgetDestroyed();
        hookMenu(menu);
        applyToMenu(menu);
      }
    }
  }

  // The menu an overlay child shows, or null. Menu entries know their menu.
  function menuOfPopupItem(item) {
    try {
      const model = item.contentItem ? item.contentItem.model : null;
      if (!model || typeof model.get !== "function" || typeof model.count !== "number") {
        return null;
      }
      for (let i = 0; i < model.count; i++) {
        const entry = model.get(i);
        if (entry && entry.menu && isMenu(entry.menu)) {
          return entry.menu;
        }
      }
    } catch (e) {}
    return null;
  }
  // ---- Plugin buttons -----------------------------------------------------

  // Looks out for buttons plugins add to a place later. They're looked at once
  // the plugin has finished making them.
  function watchPlaces(places) {
    for (const place of places) {
      if (watchedPlaces.indexOf(place) !== -1) {
        continue;
      }
      watchedPlaces.push(place);
      const hookPlace = function () {
        plugin.hookTools(plugin.pluginButtonsIn(place));
      };
      place.childrenChanged.connect(plugin, function () {
        Qt.callLater(hookPlace);
      });
    }
  }

  // The buttons plugins put in a place: [{ "key", "item", "label", "plugin" }].
  // QField's own buttons there are tools.
  function pluginButtonsIn(place) {
    const found = [];
    const children = place.children || [];
    for (let i = 0; i < children.length; i++) {
      const item = children[i];
      if (matchTool(item, "")) {
        continue;
      }
      const id = pluginButtonId(item);
      if (!id) {
        continue;
      }
      let key = "@plugin::" + place.objectName + "::" + id.id;
      // Two buttons alike from one plugin
      for (let n = 2; found.some(f => f.key === key); n++) {
        key = "@plugin::" + place.objectName + "::" + id.id + "#" + n;
      }
      found.push({
        "key": key,
        "item": item,
        "label": id.label,
        "plugin": true
      });
    }
    return found;
  }

  // A plugin button's id and label, from its icon file, its text or its object name.
  // An icon in a plugin's folder gives the folder's name, which names the plugin.
  function pluginButtonId(item) {
    const icon = findInItem(item, 3, o => {
      const s = o.iconSource !== undefined ? o.iconSource : o.icon && o.icon.source !== undefined ? o.icon.source : "";
      return s ? String(s) : "";
    });
    const text = findInItem(item, 1, o => typeof o.text === "string" ? o.text.trim() : "");
    if (icon) {
      const parts = icon.split("/").filter(p => p !== "");
      const file = parts.pop() || "";
      const folder = parts.pop() || "";
      if (icon.indexOf("qrc:") === 0) {
        return {
          "id": iconName(file),
          "label": text || iconName(file)
        };
      }
      return {
        "id": folder + "/" + file,
        "label": text || folder
      };
    }
    if (text) {
      return {
        "id": "text:" + text,
        "label": text
      };
    }
    if (item.objectName) {
      return {
        "id": "name:" + item.objectName,
        "label": item.objectName
      };
    }
    return null;
  }

  // The first value read() finds in an item or its children, a few levels deep
  function findInItem(item, depth, read) {
    try {
      const value = read(item);
      if (value) {
        return value;
      }
    } catch (e) {}
    if (depth > 0) {
      const children = item.children || [];
      for (let i = 0; i < children.length; i++) {
        const value = findInItem(children[i], depth - 1, read);
        if (value) {
          return value;
        }
      }
    }
    return "";
  }

  // A label for a hidden plugin button that isn't loaded now, from its key
  function pluginLabelFromKey(key) {
    const id = key.split("::").slice(2).join("::").replace(/#\d+$/, "");
    if (id.indexOf("text:") === 0 || id.indexOf("name:") === 0) {
      return id.substring(5);
    }
    return id.indexOf("/") !== -1 ? id.split("/")[0] : id;
  }

  // ---- Hiding entries ----------------------------------------------------

  // Returns { key, label, locked } for a menu entry, or null if it can't be customized
  function describeEntry(menu, item) {
    if (!item || isSeparator(item)) {
      return null;
    }
    // The row of plugin buttons at the top of Map Canvas Options: listed under Plugins
    if (item.objectName && pluginPlaces.some(p => p.objectName === item.objectName)) {
      return null;
    }
    const title = menuTitle(menu);
    if (typeof item.text === "string") {
      // The long-press menu's coordinate line: its text changes every time, so key it by its icon
      if (menu.objectName === "canvasMenu" && item.icon && String(item.icon.source).indexOf("ic_copy") !== -1) {
        return {
          "key": "@coordinates",
          "label": qsTr("Coordinates (tap to copy)"),
          "locked": false
        };
      }
      // A long-pressed feature's sub-menu: one per feature, so one entry for them all
      if (item.subMenu && isMenu(item.subMenu) && menuTitle(item.subMenu) === identifiedFeatureTitle) {
        return {
          "key": identifiedFeaturesEntry.key,
          "label": identifiedFeaturesEntry.label,
          "locked": false
        };
      }
      const text = item.text.trim();
      if (text === "") {
        return null;
      }
      for (const e of catalogOf(title)) {
        if (e.prefix && text.indexOf(e.prefix) === 0) {
          return {
            "key": e.key,
            "label": e.label,
            "locked": false
          };
        }
      }
      const icon = item.icon ? iconName(item.icon.source) : "";
      return {
        "key": text,
        "label": text,
        "locked": title + "::" + text === lockedKey || (icon === lockedIcon && (title === mainMenuTitle || text === settingsText))
      };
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
      "label": texts.join(" / "),
      "locked": false
    } : null;
  }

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
    if (item === pluginRowDivider && isAlive(pluginRow)) {
      // As QField sizes it: shown while the row of plugin buttons has any
      const row = pluginRow;
      item.height = Qt.binding(function () {
        return row.children.length > 0 ? item.implicitHeight : 0;
      });
      return;
    }
    item.height = Qt.binding(function () {
      return item.visible ? (item.implicitHeight > 0 ? item.implicitHeight : 48) : 0;
    });
  }

  function applyToMenu(menu) {
    const title = menuTitle(menu);

    // Separators are re-evaluated on every opening
    for (const c of collapsedItems.filter(c => c.menu === menu && c.separator)) {
      restore(c.item);
    }

    let hiddenCount = 0;
    const keys = [];
    for (let i = 0; i < menu.count; i++) {
      const item = menu.itemAt(i);
      const entry = describeEntry(menu, item);
      if (!entry) {
        continue;
      }
      const key = title + "::" + entry.key;
      keys.push(key);
      if (hidden[key] && !entry.locked) {
        collapse(menu, item, false);
        hiddenCount++;
      } else if (indexOfCollapsed(item) !== -1 || item.height === 0) {
        // A height of 0 can also be left by an earlier copy of the plugin (disabled,
        // or replaced by an update) whose height binding stopped with it
        restore(item);
      }
    }

    if (onDemandMenu(title)) {
      rememberSeen(keys);
    } else if (projectMenuTitles.indexOf(title) !== -1) {
      rememberProjectSeen(keys);
    }

    if (menu.objectName === "canvasMenu") {
      fitPluginRow();
    }

    if (hiddenCount > 0) {
      // Entries only report themselves visible once the menu is on screen
      Qt.callLater(function () {
        plugin.tidySeparators(menu);
      });
    }
  }

  // ---- Hiding buttons ----------------------------------------------------

  // Adds newly found buttons to toolButtons, with the size each has when shown
  function hookTools(found) {
    const kept = toolButtons.filter(t => isAlive(t.item));
    for (const f of found) {
      if (!kept.some(t => t.item === f.item)) {
        kept.push({
          "key": f.key,
          "item": f.item,
          "width": f.item.width > 0 ? f.item.width : 40,
          "height": f.item.height > 0 ? f.item.height : 40,
          "fade": !!f.fade,
          "plugin": !!f.plugin,
          "label": f.label || ""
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
        } else if (indexOfCollapsed(t.item) !== -1) {
          restoreTool(t);
        } else if (!t.plugin && (t.fade ? !t.item.enabled && t.item.opacity === 0 : t.item.width === 0)) {
          // A width of 0 is either QField hiding the button, which the restored
          // binding repeats, or one left by an earlier copy of the plugin
          restoreTool(t);
        }
      } catch (e) {}
    }
    fitPluginRow();
  }

  // QField gives the row of plugin buttons at the top of Map Canvas Options
  // Add Bookmark's height whenever it holds any buttons. With all its buttons
  // hidden it would stay as an empty row, and hiding Add Bookmark would hide the
  // buttons too. In those two cases we size the row ourselves, and hide the
  // divider under it while it's empty.
  function fitPluginRow() {
    const row = watchedPlaces.find(p => isAlive(p) && p.objectName === "canvasMenuActionsToolbar") || null;
    const menu = hookedMenus.find(m => isAlive(m) && m.objectName === "canvasMenu") || null;
    if (!row || !menu) {
      return;
    }
    pluginRow = row;
    pluginRowDivider = null;
    for (let i = 0; i < menu.count - 1; i++) {
      if (menu.itemAt(i) === row) {
        const next = menu.itemAt(i + 1);
        pluginRowDivider = next && isSeparator(next) ? next : null;
        break;
      }
    }
    const buttons = row.children.length;
    let shown = 0;
    for (let i = 0; i < buttons; i++) {
      if (indexOfCollapsed(row.children[i]) === -1) {
        shown++;
      }
    }
    const bookmarkHidden = collapsedItems.some(c => c.menu === menu && !c.separator && isAlive(c.item) && c.item.text === addBookmarkText);
    if (!pluginRowSized && row.height > 0) {
      pluginRowHeight = row.height;
    }
    if (buttons > 0 && (shown === 0 || bookmarkHidden)) {
      row.height = shown > 0 ? pluginRowHeight : 0;
      pluginRowSized = true;
    } else if (pluginRowSized) {
      const height = pluginRowHeight;
      row.height = Qt.binding(function () {
        return row.children.length > 0 ? height : 0;
      });
      pluginRowSized = false;
    }
    if (pluginRowDivider && buttons > 0 && row.height === 0) {
      collapse(menu, pluginRowDivider, true);
    }
  }

  // Zero size takes a button out of its drawer or bar, and it can't be tapped.
  // A faded one keeps its size, but can't be seen or tapped.
  function collapseTool(t) {
    if (t.fade) {
      t.item.enabled = false;
    } else {
      t.item.width = 0;
      t.item.height = 0;
    }
    t.item.opacity = 0;
    if (indexOfCollapsed(t.item) === -1) {
      collapsedItems.push({
        "menu": null,
        "item": t.item,
        "separator": false,
        "width": t.width,
        "height": t.height,
        "fade": t.fade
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
    const width = t.width;
    const height = t.height;
    item.opacity = 1;
    if (t.fade) {
      item.enabled = true;
      return;
    }
    item.width = Qt.binding(function () {
      return item.visible ? width : 0;
    });
    item.height = Qt.binding(function () {
      return item.visible ? height : 0;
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
  // ---- Settings dialog tree ----------------------------------------------

  // The tree: nodes { "id", "kind" ("branch", "group" or "entry"), "label",
  // "hint", "note", "key", "locked", "children" }
  property var treeNodes: []

  // Node id -> keys of the entries under it that can be hidden
  property var treeKeys: ({})

  // Entry key -> ids of the nodes above it
  property var treePaths: ({})

  // Ids of expanded nodes. Branches start expanded, menus and tool groups collapsed.
  property var expanded: ({
      "app": true,
      "project": true,
      "plugins": true
    })

  // The rows on screen: the tree's nodes whose parents are expanded
  ListModel {
    id: rowsModel
  }

  function treeNode(id, kind, label, hint, note, key, locked) {
    return {
      "id": id,
      "kind": kind,
      "label": label,
      "hint": hint || "",
      "note": note || "",
      "key": key || "",
      "locked": !!locked,
      "children": []
    };
  }

  function entryNode(key, label, note, locked) {
    return treeNode("entry:" + key, "entry", label, "", note, key, locked);
  }

  // Entries of the live menus whose titles pass accept(): title -> [{ key, label, locked }]
  function liveEntries(accept) {
    const groups = {};
    for (const menu of hookedMenus) {
      if (!isAlive(menu)) {
        continue;
      }
      const title = menuTitle(menu);
      if (!title || !accept(title)) {
        continue;
      }
      const list = groups[title] || (groups[title] = []);
      for (let i = 0; i < menu.count; i++) {
        const entry = describeEntry(menu, menu.itemAt(i));
        if (entry && !list.some(e => e.key === entry.key)) {
          list.push(entry);
        }
      }
    }
    return groups;
  }

  function sortTitles(titles) {
    return titles.sort((a, b) => {
      const ia = preferredOrder.indexOf(a);
      const ib = preferredOrder.indexOf(b);
      if (ia !== -1 || ib !== -1) {
        return (ia === -1 ? 999 : ia) - (ib === -1 ? 999 : ib);
      }
      return (menuNames[a] || a).localeCompare(menuNames[b] || b);
    });
  }

  // App: QField's menus (live ones, and the on-demand ones from onDemandMenus), then its buttons
  function appBranch() {
    const branch = treeNode("app", "branch", qsTr("App"), qsTr("QField's own menus, buttons and tools. Saved in the profile."));
    const live = liveEntries(t => projectMenuTitles.indexOf(t) === -1);
    const titles = Object.keys(live);
    for (const m of onDemandMenus) {
      if (titles.indexOf(m.title) === -1) {
        titles.push(m.title);
      }
    }
    const groups = {};
    for (const title of sortTitles(titles)) {
      const group = treeNode("app/" + title, "group", menuNames[title] || title, hints[title]);
      const add = (key, label, note, locked) => {
        if (!group.children.some(c => c.key === title + "::" + key)) {
          group.children.push(entryNode(title + "::" + key, label, note, locked));
        }
      };
      if (onDemandMenu(title)) {
        // In QField's order. Seen ones not listed here are ones QField has changed or added.
        for (const e of catalogOf(title)) {
          add(e.key, e.label, seenKeys[title + "::" + e.key] ? "" : qsTr("Not seen yet in this QField version"), false);
        }
        for (const e of live[title] || []) {
          add(e.key, e.label, "", e.locked);
        }
        for (const seenKey of Object.keys(seenKeys)) {
          if (seenKey.indexOf(title + "::") === 0) {
            const key = seenKey.substring(title.length + 2);
            add(key, key, "", false);
          }
        }
      } else {
        for (const e of (live[title] || []).concat(catalogOf(title))) {
          add(e.key, e.label, "", e.locked);
        }
      }
      groups[title] = group;
    }
    // Sub-menus go under the menu they open from
    for (const title of Object.keys(groups)) {
      const m = onDemandMenu(title);
      const parentGroup = m && m.parent ? groups[m.parent] : null;
      if (parentGroup) {
        groups[title].id = parentGroup.id + "/" + title;
        parentGroup.children.push(groups[title]);
      } else {
        branch.children.push(groups[title]);
      }
    }
    for (const group of toolGroups) {
      const node = treeNode("tools/" + group.title, "group", group.title, group.hint);
      for (const tool of group.tools) {
        const key = toolKey(tool);
        const found = toolButtons.some(t => t.key === key);
        node.children.push(entryNode(key, tool.label, found ? "" : qsTr("Not found in this QField version"), false));
      }
      branch.children.push(node);
    }
    return branch;
  }

  // This project: entries of menus built from the open project
  function projectBranch() {
    const name = projectFile.split("/").pop();
    const branch = treeNode("project", "branch", qsTr("This project"), projectFile === "" ? qsTr("Open a project to choose entries of menus built from it, such as print layouts.") : qsTr("Menus built from %1. Saved for this project only.").arg(name));
    if (projectFile === "") {
      return branch;
    }
    const live = liveEntries(t => projectMenuTitles.indexOf(t) !== -1);
    const liveKeys = [];
    for (const title of Object.keys(live)) {
      for (const e of live[title]) {
        liveKeys.push(title + "::" + e.key);
      }
    }
    rememberProjectSeen(liveKeys);
    const entry = projectEntry();
    // Entries of menus QField only fills when they open, and choices kept in the profile before 0.3
    const known = entry.seen.concat(entry.hidden, currentProfileKeys().filter(k => isProjectKey(k)));
    for (const title of projectMenuTitles) {
      const group = treeNode("project/" + title, "group", title, hints[title]);
      const add = (key, label) => {
        if (!group.children.some(c => c.key === title + "::" + key)) {
          group.children.push(entryNode(title + "::" + key, label, "", false));
        }
      };
      for (const e of live[title] || []) {
        add(e.key, e.label);
      }
      for (const k of known) {
        if (k.indexOf(title + "::") === 0) {
          const key = k.substring(title.length + 2);
          add(key, key);
        }
      }
      if (group.children.length > 0) {
        branch.children.push(group);
      }
    }
    if (branch.children.length === 0) {
      branch.hint = qsTr("Nothing from %1 yet. Print layouts and sensors show here once QField has loaded them, and layers to paste into once that menu has opened.").arg(name);
    }
    return branch;
  }

  // Plugins: buttons other plugins added, by where they are
  function pluginsBranch() {
    const branch = treeNode("plugins", "branch", qsTr("Plugins"), qsTr("Buttons other plugins add. Saved in the profile."));
    for (const place of pluginPlaces) {
      const prefix = "@plugin::" + place.objectName + "::";
      const group = treeNode("plugins/" + place.objectName, "group", place.name, place.hint);
      for (const t of toolButtons) {
        if (t.plugin && t.key.indexOf(prefix) === 0 && !group.children.some(c => c.key === t.key)) {
          group.children.push(entryNode(t.key, t.label, "", false));
        }
      }
      // Hidden, but from a plugin that isn't loaded now
      for (const key of currentProfileKeys()) {
        if (key.indexOf(prefix) === 0 && !group.children.some(c => c.key === key)) {
          group.children.push(entryNode(key, pluginLabelFromKey(key), qsTr("Not loaded now"), false));
        }
      }
      if (group.children.length > 0) {
        branch.children.push(group);
      }
    }
    if (branch.children.length === 0) {
      branch.hint = qsTr("No plugin has added buttons.");
    }
    return branch;
  }

  // Finds the current menus and buttons, and makes the tree and its rows anew
  function buildTree() {
    hookMenus();
    const nodes = [appBranch(), projectBranch(), pluginsBranch()];
    const keys = {};
    const paths = {};
    const walk = (node, ancestors) => {
      if (node.kind === "entry") {
        paths[node.key] = ancestors;
        return node.locked ? [] : [node.key];
      }
      let list = [];
      for (const child of node.children) {
        list = list.concat(walk(child, ancestors.concat([node.id])));
      }
      keys[node.id] = list;
      return list;
    };
    for (const node of nodes) {
      walk(node, []);
    }
    treeNodes = nodes;
    treeKeys = keys;
    treePaths = paths;
    refreshRows();
  }

  function rowOf(node, depth) {
    return {
      "rowId": node.id,
      "kind": node.kind,
      "depth": depth,
      "label": node.label,
      "hint": node.hint,
      "note": node.note,
      "key": node.key,
      "locked": node.locked,
      "expandable": node.kind !== "entry" && node.children.length > 0,
      "canHide": node.kind === "entry" ? !node.locked : (treeKeys[node.id] || []).length > 0
    };
  }

  // A node's row and, if it's expanded, the rows under it
  function visibleRows(node, depth, rows) {
    rows.push(rowOf(node, depth));
    if (node.kind !== "entry" && expanded[node.id]) {
      for (const child of node.children) {
        visibleRows(child, depth + 1, rows);
      }
    }
    return rows;
  }

  function refreshRows() {
    rowsModel.clear();
    for (const node of treeNodes) {
      for (const row of visibleRows(node, 0, [])) {
        rowsModel.append(row);
      }
    }
  }

  function findNode(id, list) {
    for (const node of list || treeNodes) {
      if (node.id === id) {
        return node;
      }
      const found = findNode(id, node.children);
      if (found) {
        return found;
      }
    }
    return null;
  }

  function rowIndex(id) {
    for (let i = 0; i < rowsModel.count; i++) {
      if (rowsModel.get(i).rowId === id) {
        return i;
      }
    }
    return -1;
  }

  // Opens or closes a branch or group. Rows are added or removed in place, so
  // the list doesn't jump.
  function toggleExpanded(id) {
    const index = rowIndex(id);
    const node = findNode(id);
    if (index === -1 || !node) {
      return;
    }
    const open = Object.assign({}, expanded);
    open[id] = !open[id];
    expanded = open;
    const depth = rowsModel.get(index).depth;
    let end = index + 1;
    while (end < rowsModel.count && rowsModel.get(end).depth > depth) {
      end++;
    }
    if (end > index + 1) {
      rowsModel.remove(index + 1, end - index - 1);
    }
    if (open[id]) {
      let at = index + 1;
      for (const child of node.children) {
        for (const row of visibleRows(child, depth + 1, [])) {
          rowsModel.insert(at++, row);
        }
      }
    }
  }

  // Opens the branch and groups above an entry. Returns its row, or -1.
  function revealEntry(key) {
    const path = treePaths[key];
    if (!path) {
      return -1;
    }
    for (const id of path) {
      if (!expanded[id]) {
        toggleExpanded(id);
      }
    }
    return rowIndex("entry:" + key);
  }

  // How many of the entries under a branch or group are hidden
  function hiddenCount(id) {
    let n = 0;
    for (const key of treeKeys[id] || []) {
      if (hidden[key]) {
        n++;
      }
    }
    return n;
  }

  function groupState(id) {
    const n = hiddenCount(id);
    return n === 0 ? Qt.Checked : n === (treeKeys[id] || []).length ? Qt.Unchecked : Qt.PartiallyChecked;
  }

  // A branch or group's box: hides everything under it if anything shows, else shows it all
  function toggleGroup(id) {
    const keys = treeKeys[id] || [];
    setKeysHidden(keys, keys.some(k => !hidden[k]));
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
      plugin.buildTree();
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
          text: qsTr("Untick what you want hidden. Tap a menu to see its entries. Menus change the next time they open, buttons and tools straight away.")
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
        model: rowsModel

        delegate: Item {
          id: row

          required property string rowId
          required property string kind
          required property int depth
          required property string label
          required property string hint
          required property string note
          required property string key
          required property bool locked
          required property bool expandable
          required property bool canHide

          readonly property bool isEntry: kind === "entry"
          readonly property bool isOpen: !!plugin.expanded[rowId]
          readonly property int wantedState: isEntry ? (locked || !plugin.hidden[key] ? Qt.Checked : Qt.Unchecked) : plugin.groupState(rowId)
          // Whether it shows, or for a group, whether anything under it shows
          readonly property bool checked: wantedState !== Qt.Unchecked
          readonly property string text: locked ? label + " " + qsTr("(always shown)") : label

          // Tapping a branch or group opens or closes it; tapping an entry hides or shows it
          function activate() {
            if (expandable) {
              plugin.toggleExpanded(rowId);
            } else if (isEntry && canHide) {
              plugin.setEntryHidden(key, !plugin.hidden[key]);
            }
          }

          width: entriesList.width
          height: Math.max(44, texts.implicitHeight + 10)

          Rectangle {
            anchors.fill: parent
            visible: row.kind === "branch"
            color: Theme.mainColor
            opacity: 0.15
          }

          MouseArea {
            anchors.fill: parent
            onClicked: row.activate()
          }

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: row.depth * 14
            spacing: 0

            QfToolButton {
              objectName: "expandButton"
              Layout.preferredWidth: 32
              Layout.preferredHeight: 32
              opacity: row.expandable ? 1 : 0
              enabled: row.expandable
              iconSource: Theme.getThemeVectorIcon(row.isOpen ? "ic_chevron_down" : "ic_chevron_right_white_24dp")
              iconColor: Theme.mainTextColor
              bgcolor: "transparent"
              onClicked: row.activate()
            }

            CheckBox {
              objectName: "rowCheck"
              tristate: !row.isEntry
              enabled: row.canHide
              checkState: row.wantedState
              onClicked: {
                if (row.isEntry) {
                  plugin.setEntryHidden(row.key, !plugin.hidden[row.key]);
                } else {
                  plugin.toggleGroup(row.rowId);
                }
                // Tapping set the state directly; follow the choices again
                checkState = Qt.binding(() => row.wantedState);
              }
            }

            ColumnLayout {
              id: texts
              Layout.fillWidth: true
              spacing: 0

              Label {
                Layout.fillWidth: true
                text: row.text
                font: row.isEntry ? Theme.defaultFont : Theme.strongFont
                color: row.kind === "branch" ? Theme.mainColor : Theme.mainTextColor
                wrapMode: Text.WordWrap
              }

              Label {
                Layout.fillWidth: true
                text: row.note !== "" ? row.note : row.hint
                visible: text !== ""
                font: Theme.tipFont
                color: row.note !== "" ? Theme.warningColor : Theme.secondaryTextColor
                wrapMode: Text.WordWrap
              }
            }

            Label {
              Layout.rightMargin: 6
              visible: !row.isEntry && text !== ""
              text: {
                const n = plugin.hiddenCount(row.rowId);
                return n > 0 ? qsTr("%1 hidden").arg(n) : "";
              }
              font: Theme.tipFont
              color: Theme.secondaryTextColor
            }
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
