import QtCore
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.qfield
import Theme

/**
 * Menu Customizer: hide the QField menu entries you never use.
 *
 * In QField, open the Plugin Manager and tap this plugin's configure (gear)
 * button. Untick the entries you want hidden. Changes apply the next time
 * each menu opens.
 */
Item {
  id: plugin

  readonly property var appWindow: iface.mainWindow()

  // Hidden entries as "<menu title>::<entry key>" -> true
  property var hidden: ({})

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
    return h;
  }

  Settings {
    id: settings
    category: "qfieldMenuCustomizer"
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
    loadHidden();
    hookMenus();
  }

  Component.onDestruction: {
    // Plugin disabled or uninstalled: put collapsed entries back.
    // A QField restart restores menus fully.
    for (const c of collapsedItems) {
      try {
        c.item.opacity = 1;
        c.item.height = naturalHeight(c.item);
      } catch (e) {}
    }
    collapsedItems = [];
  }

  // Called by QField's Plugin Manager configure button
  function configure() {
    configDialog.open();
  }

  // ---- Settings ----------------------------------------------------------

  function loadHidden() {
    let list = [];
    try {
      list = JSON.parse(settings.hiddenEntries);
    } catch (e) {
      list = [];
    }
    const map = {};
    if (Array.isArray(list)) {
      for (const key of list) {
        map[key] = true;
      }
    }
    hidden = map;
  }

  function saveHidden() {
    settings.hiddenEntries = JSON.stringify(Object.keys(hidden));
    settings.sync();
  }

  function setEntryHidden(key, isHidden) {
    const map = Object.assign({}, hidden);
    if (isHidden) {
      map[key] = true;
    } else {
      delete map[key];
    }
    hidden = map;
    saveHidden();
  }

  function showAll() {
    hidden = {};
    saveHidden();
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

  function naturalHeight(item) {
    return item.implicitHeight > 0 ? item.implicitHeight : 48;
  }

  // Walks QField's object tree from the main window and returns every menu in it
  function findMenus() {
    const found = [];
    const seen = new Set();
    const stack = [];
    const push = value => {
      if (value && typeof value === "object") {
        stack.push(value);
      }
    };
    const pushAll = list => {
      if (list && typeof list === "object" && typeof list.length === "number") {
        for (let i = 0; i < list.length; i++) {
          push(list[i]);
        }
      }
    };

    push(appWindow.contentItem);
    pushAll(appWindow.contentData);
    while (stack.length > 0) {
      const o = stack.pop();
      if (seen.has(o)) {
        continue;
      }
      seen.add(o);
      if (isMenu(o)) {
        found.push(o);
      }
      pushAll(o.data);
      pushAll(o.contentData);
      if (o.item) {
        push(o.item); // Loader content
      }
    }
    return found;
  }

  function hookMenus() {
    // Forget menus that have been destroyed since the last scan
    hookedMenus = hookedMenus.filter(m => {
      try {
        return m && typeof m.title === "string";
      } catch (e) {
        return false;
      }
    });
    for (const menu of findMenus()) {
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
      return item.visible ? plugin.naturalHeight(item) : 0;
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
      } else if (indexOfCollapsed(item) !== -1) {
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

    standardButtons: Dialog.Reset | Dialog.Close

    onAboutToShow: {
      plugin.refreshEntries();
      const resetButton = standardButton(Dialog.Reset);
      if (resetButton) {
        resetButton.text = qsTr("Show all");
      }
      const closeButton = standardButton(Dialog.Close);
      if (closeButton) {
        closeButton.text = qsTr("Close");
      }
    }

    onReset: plugin.showAll()

    ColumnLayout {
      anchors.fill: parent
      spacing: 8

      Label {
        Layout.fillWidth: true
        text: qsTr("Untick entries to hide them. Changes apply the next time each menu opens.")
        wrapMode: Text.WordWrap
        font: Theme.tipFont
        color: Theme.secondaryTextColor
      }

      ListView {
        id: entriesList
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
          onToggled: plugin.setEntryHidden(model.key, !checked)
        }

        ScrollBar.vertical: ScrollBar {}
      }
    }
  }
}
