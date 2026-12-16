pragma Singleton
import QtQuick
QtObject {
    readonly property color mainColor: "#80cc28"
    readonly property color mainTextColor: "#000000"
    readonly property color secondaryTextColor: "#666666"
    readonly property color errorColor: "#c0392b"
    readonly property color warningColor: "#e67e22"
    readonly property font defaultFont: Qt.font({ pointSize: 12 })
    readonly property font tipFont: Qt.font({ pointSize: 10 })
    readonly property font strongFont: Qt.font({ pointSize: 12, bold: true })
    function getThemeVectorIcon(name) { return "" }
}
