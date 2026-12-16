"""
Checks a QField source checkout for everything the Menu Customizer relies on,
so a new QField release can be checked before people notice anything.

    python tests/check_qfield.py [path to QField source]

Without a path it uses QFIELD_SRC, then a "QField" folder next to this repo.
Most of what it looks for is read from main.qml: QField texts (qsTranslate),
icons, object names, properties and drawer names. A few assumptions about how
QField builds its menus are listed below. Exits with 1 if anything is missing.
"""

import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
MAIN = os.path.join(HERE, "..", "main.qml")


def read(path):
    with open(path, encoding="utf-8", errors="replace") as f:
        return f.read()


def source_files(root, exts):
    for folder, _, files in os.walk(root):
        for name in files:
            if name.endswith(exts):
                yield os.path.join(folder, name)


def main():
    src = sys.argv[1] if len(sys.argv) > 1 else os.environ.get("QFIELD_SRC") or os.path.join(HERE, "..", "..", "QField")
    src = os.path.abspath(src)
    qml_dir = os.path.join(src, "src", "qml")
    if not os.path.isdir(qml_dir):
        print(f"No QField source at {src} (expected src/qml). Pass the path, or set QFIELD_SRC.")
        return 2

    plugin = read(MAIN)
    qml = {p: read(p) for p in source_files(qml_dir, (".qml",))}
    cpp = {p: read(p) for p in source_files(os.path.join(src, "src"), (".cpp", ".h"))}
    all_qml = "\n".join(qml.values())
    all_src = all_qml + "\n" + "\n".join(cpp.values())
    qml_by_name = {}
    for path in qml:
        qml_by_name.setdefault(os.path.splitext(os.path.basename(path))[0], []).append(path)

    try:
        version = subprocess.run(["git", "-C", src, "describe", "--tags"], capture_output=True, text=True).stdout.strip()
    except OSError:
        version = ""
    release = os.path.join(src, "RELEASE_NAME")
    print(f"QField source: {src}")
    print(f"Version: {version or 'unknown'}" + (f" ({read(release).strip()})" if os.path.exists(release) else ""))

    problems = []

    def report(ok, what, detail=""):
        print(("ok       " if ok else "MISSING  ") + what + (f"  [{detail}]" if detail and not ok else ""))
        if not ok:
            problems.append(what)

    # QField texts: qsTranslate("Context", "Text"). The context is the QML file's name.
    print("\nTexts the plugin matches or shows (menu titles, entries, labels):")
    pairs = sorted(set(re.findall(r'qsTranslate\("([^"]+)",\s*"([^"]+)"\)', plugin)))
    for context, text in pairs:
        literal = re.compile(r"""(qsTr|tr)\(\s*["']""" + re.escape(text) + r"""["']\s*\)""")
        files = qml_by_name.get(context, [])
        if files:
            ok = any(literal.search(qml[p]) for p in files)
            report(ok, f'{context}: "{text}"', f"not in {context}.qml")
        else:
            # C++ texts (context QObject and the like)
            ok = any(literal.search(t) or ('"' + text + '"') in t for t in cpp.values())
            report(ok, f'{context}: "{text}"', "not found in src/")

    # Icons the plugin finds buttons by, or uses in its own dialog
    print("\nIcons:")
    icon_dir = os.path.join(src, "images", "themes", "qfield", "nodpi")
    icons = sorted(set(re.findall(r'"(ic_[a-z0-9_]+)"', plugin)) | set(re.findall(r'"icon":\s*"([^"]+)"', plugin)))
    files = os.listdir(icon_dir) if os.path.isdir(icon_dir) else []
    for icon in icons:
        # Names used with indexOf() are prefixes, so "ic_copy" also matches ic_copy_black_24dp
        prefix = re.search(r'indexOf\("' + icon + r'"\)', plugin) is not None
        exists = (icon + ".svg") in files or (prefix and any(f.startswith(icon) for f in files))
        used = icon in all_src
        report(exists and used, icon + (" (prefix)" if prefix else ""), "no such icon file" if not exists else "QField doesn't use it")
    # Object names, properties and drawers that buttons and menus are found by
    print("\nObject names, properties and drawers:")
    names = set(re.findall(r'"objectName":\s*"([^"]+)"', plugin))
    names |= set(name for typeof, name in re.findall(r'(typeof\s+)?[\w.]*objectName === "([^"]+)"', plugin) if not typeof)
    for name in sorted(names):
        report(re.search(r'objectName:\s*"' + re.escape(name) + '"', all_qml) is not None, f'objectName "{name}"')
    for prop in sorted(set(re.findall(r'"property":\s*"([^"]+)"', plugin))):
        report(re.search(r"property\s+\w+\s+" + re.escape(prop) + r"\b", all_qml) is not None, f'property "{prop}"')
    # "@pie" stands for QField's ring menus, checked below
    for drawer in sorted(set(d for d in re.findall(r'"drawer":\s*"([^"]*)"', plugin) if d and not d.startswith("@"))):
        report(re.search(r'name:\s*"' + re.escape(drawer) + '"', all_qml) is not None, f'drawer "{drawer}"')

    # How QField builds things, which the plugin's approach depends on
    print("\nAssumptions about QField:")

    def qml_file(name):
        paths = qml_by_name.get(name, [])
        return qml[paths[0]] if paths else ""

    app = qml_file("qgismobileapp")
    report(re.search(r"^Menu\s*\{", qml_file("QfMenu"), re.M) is not None, "QfMenu is a Qt Quick Controls Menu")
    report("property Menu menu" in qml_file("EditorWidgetBase"), "attribute form fields keep their menu in a 'menu' property (EditorWidgetBase)")
    report("property Menu childMenu" in qml_file("RelationEditorBase"), "relation editors keep theirs in 'childMenu' (RelationEditorBase)")
    report(".menu.popup(" in qml_file("FeatureForm"), "a field's menu button opens it with popup() (FeatureForm)")
    report(re.search(r"^\s*popupType\s*:", all_qml, re.M) is None, "no popupType set, so menus open in the window's overlay")
    settings = re.search(r'text:\s*qsTr\("Settings"\)(.{0,400})', app, re.S)
    report(bool(settings) and "ic_tune_white_24dp" in settings.group(1), "Main Menu's Settings entry has the ic_tune_white_24dp icon")
    coordinates = re.search(r"id:\s*cordinateItem(.{0,600})", app, re.S)
    report(bool(coordinates) and "ic_copy" in coordinates.group(1), "the coordinate line in Map Canvas Options has an ic_copy icon")
    pie = qml_file("QfToolButtonPie")
    report(re.search(r"^Menu\s*\{", pie, re.M) is not None and "property int numberOfButtons" in pie and "property int bandWidth" in pie,
           "ring menus are Menus with numberOfButtons and bandWidth (QfToolButtonPie)")
    report(re.search(r"id:\s*centralActionContainer.*?Loader\s*\{\s*id:\s*centralActionLoader", pie, re.S) is not None,
           "a ring's middle button is loaded into its round background (QfToolButtonPie)")
    report(re.search(r'objectName:\s*"canvasMenuActionsToolbar".*?height:\s*children\.length\s*>\s*0\s*\?\s*addBookmarkItem\.height\s*:\s*0', app, re.S) is not None,
           "Map Canvas Options' plugin row takes Add Bookmark's height while it has buttons")
    report(re.search(r"MenuSeparator\s*\{[^}]*height:\s*canvasMenuActionsToolbar\.children\.length\s*>\s*0", app) is not None,
           "and the divider under it shows while it has buttons")
    iface = "\n".join(t for p, t in cpp.items() if os.path.basename(p).startswith("appinterface"))
    for place in re.findall(r'"objectName":\s*"(\w+Toolbar)"', plugin):
        report('QStringLiteral( "' + place + '" )' in iface, f'plugins put buttons in "{place}" (AppInterface)')

    print()
    if problems:
        print(f"{len(problems)} missing. The plugin may not hide these in this QField version; update main.qml to match.")
        return 1
    print("Everything the plugin relies on is there.")
    return 0


if __name__ == "__main__":
    sys.exit(main())