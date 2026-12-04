import QtQuick
import QtQuick.Window

// The level shown briefly after a volume or brightness key.
Window {
    id: win
    objectName: "osd"
    title: "VYLO OS Level"
    width: 280
    height: 56
    color: "transparent"
    visible: hide.running

    Theme { id: th; dark: Sys.theme === "dark"; accentName: Sys.prefs.accent; reducedMotion: Sys.prefs.reducedMotion === true
            corners: Sys.prefs.corners; dockSize: Sys.prefs.dockSize }
    property string kind: "volume"
    readonly property bool silent: kind === "volume" && (Sys.muted || Sys.volume < 0)
    readonly property int level: kind === "volume" ? Math.max(0, Sys.volume) : Math.max(0, Hub.brightness)

    Timer { id: hide; interval: 1600 }
    Connections {
        target: Shell
        function onOsdRequested(kind) {
            win.kind = kind
            if (kind === "volume") Sys.refreshVolume(); else Hub.refresh()
            hide.restart()
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: th.popup
        border.width: 1; border.color: th.border
        Rectangle {
            x: 14; width: 30; height: 30; radius: 9; color: th.iconTile
            anchors.verticalCenter: parent.verticalCenter
            Icon { anchors.centerIn: parent; name: win.kind === "brightness" ? "brightness" : win.silent ? "muted" : "volume" }
        }
        Rectangle {
            x: 58; width: parent.width - 128; height: 6; radius: 3; color: th.track
            anchors.verticalCenter: parent.verticalCenter
            Rectangle {
                width: parent.width * Math.min(100, win.level) / 100; height: parent.height; radius: 3
                color: win.silent ? th.textMuted : th.accent
            }
        }
        Text {
            anchors.right: parent.right; anchors.rightMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            text: win.silent && Sys.muted ? "Muted" : win.level + "%"
            font.family: th.fontMono; font.pixelSize: th.textBody; color: th.text
        }
    }
}
