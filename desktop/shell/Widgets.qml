import QtQuick
import QtQuick.Window

// The widget column on the right: a bottom-layer surface, so application
// windows cover it. Which widgets show comes from the user's preferences.
// Moving and resizing widgets is not built yet.
Window {
    id: win
    objectName: "widgets"
    title: "VYLO OS Widgets"
    // Folded, the window shrinks to just the tab that unfolds it.
    readonly property bool folded: Sys.prefs.widgetsFolded === true
    width: folded ? 44 : 332
    height: folded ? 44 : 650
    visible: false
    color: "transparent"

    Theme { id: th; dark: Sys.theme === "dark"; accentName: Sys.prefs.accent; reducedMotion: Sys.prefs.reducedMotion === true
            corners: Sys.prefs.corners; dockSize: Sys.prefs.dockSize }

    Rectangle {
        id: tab
        anchors.right: parent.right; anchors.rightMargin: 10
        y: 6
        width: 28; height: 28; radius: th.radiusSmall + 2
        color: tabArea.containsMouse ? th.hover : Qt.alpha(th.cardAlt, 0.8)
        border.width: 1; border.color: Qt.alpha(th.border, 0.7)
        Text {
            anchors.centerIn: parent
            text: win.folded ? "‹" : "›"
            font.family: th.fontUi; font.pixelSize: 18; color: th.text
        }
        MouseArea {
            id: tabArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: Sys.setPref("widgetsFolded", !win.folded)
        }
    }

    Column {
        visible: !win.folded
        x: 4; y: 42
        width: 312
        spacing: th.gap
        ClockWidget { theme: th; width: parent.width; height: 132; visible: Sys.prefs.showClock }
        MonitorWidget { theme: th; width: parent.width; height: 138; visible: Sys.prefs.showMonitor }
        CalendarWidget { theme: th; width: parent.width; height: 270; visible: Sys.prefs.showCalendar }
        WeatherWidget { theme: th; width: parent.width; height: 120; visible: Sys.prefs.showWeather }
    }
}
