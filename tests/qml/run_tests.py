"""
Runs main.qml outside QField: stand-in QField modules (stubs/) and a test
driver (Driver.qml) that plays QField's main window, menus and tool buttons.
Any failed check, QML warning or JavaScript error fails the run.

Needs PySide6 (pip install PySide6-Essentials). If it is installed somewhere
other than site-packages, set PYSIDE6_DIR to the folder that contains PySide6.

    python tests/qml/run_tests.py

Set MENU_CUSTOMIZER_SHOTS to a folder to save screenshots of the dialogs, and
MENU_CUSTOMIZER_MAIN_QML to test another copy of main.qml.
"""

import json
import os
import shutil
import sys
import tempfile

try:
    sys.stdout.reconfigure(encoding="utf-8")
except AttributeError:
    pass
if os.environ.get("PYSIDE6_DIR"):
    sys.path.insert(0, os.environ["PYSIDE6_DIR"])
os.environ["QT_QPA_PLATFORM"] = "offscreen"
if os.name == "nt" and not os.environ.get("QT_QPA_FONTDIR"):  # real fonts, so text widths are real
    os.environ["QT_QPA_FONTDIR"] = os.path.join(os.environ.get("WINDIR", r"C:\Windows"), "Fonts")
os.environ.setdefault("QT_QUICK_CONTROLS_STYLE", "Material")  # QField's style

from PySide6.QtCore import (QByteArray, QCoreApplication, QObject, QPoint, QSettings, Qt,  # noqa: E402
                            QTimer, QUrl, QtMsgType, Slot, qInstallMessageHandler)
from PySide6.QtGui import QGuiApplication  # noqa: E402
from PySide6.QtQml import QQmlApplicationEngine  # noqa: E402
from PySide6.QtQuick import QQuickWindow  # noqa: E402,F401  (so the root object wraps as a QQuickWindow)
from PySide6.QtTest import QTest  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
MAIN = os.environ.get("MENU_CUSTOMIZER_MAIN_QML") or os.path.abspath(os.path.join(HERE, "..", "..", "main.qml"))
SHOTS = os.environ.get("MENU_CUSTOMIZER_SHOTS", "")
TMP = tempfile.mkdtemp(prefix="menu-customizer-test-")
PROJECT = os.path.join(TMP, "project").replace("\\", "/")
OUTSIDE = os.path.join(TMP, "outside").replace("\\", "/")
ICONS = os.path.join(TMP, "icons")
os.makedirs(PROJECT)
os.makedirs(OUTSIDE)
os.makedirs(ICONS)
# QField's Settings icon, so a menu entry can carry it
with open(os.path.join(ICONS, "ic_tune_white_24dp.svg"), "w") as f:
    f.write('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24"><rect width="24" height="24"/></svg>')
if SHOTS:
    os.makedirs(SHOTS, exist_ok=True)


def within_project(path):
    if not path or "://" in path:
        return False
    p = os.path.normcase(os.path.abspath(path))
    d = os.path.normcase(os.path.abspath(PROJECT))
    return p.startswith(d + os.sep)


class FileBackend(QObject):
    """QField's FileUtils rules: reads and writes only inside the project folder.
    Byte arrays go through Qt as they do for QField's C++ FileUtils."""

    @Slot(str, result=bool)
    def isWithinProjectDirectory(self, path):
        return within_project(path)

    @Slot(str, result=QByteArray)
    def readFileContent(self, path):
        if not within_project(path) or not os.path.exists(path):
            return QByteArray()
        with open(path, "rb") as f:
            return QByteArray(f.read())

    @Slot(str, QByteArray, result=bool)
    def writeFileContent(self, path, content):
        if not within_project(path):
            return False
        with open(path, "wb") as f:
            f.write(bytes(content.data()))
        return True

    # For the driver only
    @Slot(str, result=str)
    def readText(self, path):
        with open(path, encoding="utf-8") as f:
            return f.read()

    @Slot(str, str)
    def writeText(self, path, text):
        with open(path, "w", encoding="utf-8") as f:
            f.write(text)

    @Slot(str, result=str)
    def setting(self, key):
        return str(QSettings().value(key, ""))

    @Slot(str)
    def setAppVersion(self, version):
        """As if QField were updated: the plugin reads it when it next loads."""
        ctx.setContextProperty("appVersion", version)


class Finger(QObject):
    """Real taps and screenshots for the driver."""

    @Slot(int, int)
    def tap(self, x, y):
        QTest.mouseClick(win, Qt.MouseButton.LeftButton, Qt.KeyboardModifier.NoModifier, QPoint(x, y))

    @Slot(str)
    def shot(self, name):
        if SHOTS:
            win.grabWindow().save(os.path.join(SHOTS, name + ".png"))


problems = []


def handler(mode, context, message):
    if message.startswith(("ok   ", "FAIL", "RESULT")):
        print(message)
        return
    if mode in (QtMsgType.QtWarningMsg, QtMsgType.QtCriticalMsg, QtMsgType.QtFatalMsg):
        problems.append(message)
        print("WARN " + message)
    else:
        print("log  " + message)


qInstallMessageHandler(handler)
QSettings.setDefaultFormat(QSettings.Format.IniFormat)
QSettings.setPath(QSettings.Format.IniFormat, QSettings.Scope.UserScope, TMP)
app = QGuiApplication(sys.argv)
QCoreApplication.setOrganizationName("MenuCustomizerTest")
QCoreApplication.setApplicationName("harness")

# What version 0.1 saved, to check the upgrade to profiles
seed = QSettings()
seed.setValue("qfieldMenuCustomizer/hiddenEntries", json.dumps(["Main Menu::Plugin Manager"]))
seed.sync()

engine = QQmlApplicationEngine()
engine.addImportPath(os.path.join(HERE, "stubs"))
backend = FileBackend()
finger = Finger()
ctx = engine.rootContext()
ctx.setContextProperty("fileBackend", backend)
ctx.setContextProperty("finger", finger)
ctx.setContextProperty("mainQmlUrl", QUrl.fromLocalFile(MAIN).toString())
ctx.setContextProperty("projectDir", PROJECT)
ctx.setContextProperty("outsideDir", OUTSIDE)
ctx.setContextProperty("iconDir", QUrl.fromLocalFile(ICONS).toString())
ctx.setContextProperty("appVersion", "4.0.0-test")  # QField's version, as QField gives it to plugins
engine.load(QUrl.fromLocalFile(os.path.join(HERE, "Driver.qml")))
if not engine.rootObjects():
    print("Driver.qml failed to load")
    sys.exit(2)
win = engine.rootObjects()[0]
# QField's globals, made by the driver; the plugin is loaded after they're set
ctx.setContextProperty("iface", win.property("ifaceObj"))
ctx.setContextProperty("qgisProject", win.property("projectObj"))
ctx.setContextProperty("platformUtilities", win.property("platformObj"))
QTimer.singleShot(0, lambda: win.metaObject().invokeMethod(win, "start"))
QTimer.singleShot(90000, lambda: (print("TIMEOUT"), app.exit(3)))
code = app.exec()
shutil.rmtree(TMP, ignore_errors=True)
if problems:
    print(f"\n{len(problems)} QML warning(s):")
    for p in problems:
        print("  " + p)
    code = code or 1
sys.exit(code)
