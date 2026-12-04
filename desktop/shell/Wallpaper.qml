import QtQuick
import QtQuick.Window

// Full-screen background (layer-shell "background" surface). Still pictures
// only: it costs nothing once drawn.
Window {
    id: win
    objectName: "wallpaper"
    title: "VYLO OS Wallpaper"
    width: 1280
    height: 720
    visible: false
    color: th.voidBlack

    Theme { id: th; dark: Sys.theme === "dark"; accentName: Sys.prefs.accent; reducedMotion: Sys.prefs.reducedMotion === true
            corners: Sys.prefs.corners; dockSize: Sys.prefs.dockSize }

    Image {
        anchors.fill: parent
        source: Sys.wallpaperUrl(Sys.prefs.wallpaper, Sys.prefs.accent)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        // In real pixels, so scaled (HiDPI) screens stay sharp.
        sourceSize.width: win.width * Screen.devicePixelRatio
        sourceSize.height: win.height * Screen.devicePixelRatio
        smooth: true
        opacity: status === Image.Ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: th.slide * 2 } }
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: function (mouse) {
            if (mouse.button !== Qt.RightButton) { Shell.closeAll(); return }
            Shell.menuOpen = false
            // Kept on screen, clear of the bar and the dock.
            win.menuX = Math.min(mouse.x, win.width - menu.width - 8)
            win.menuY = Math.max(48, Math.min(mouse.y, win.height - menu.height - 84))
            Shell.menuOpen = true
        }
    }

    property real menuX: 420
    property real menuY: 200
    readonly property var menuItems: [
        { label: "Change wallpaper", icon: "picture", run: "vylo-settings --wallpaper" },
        { label: "Open Terminal", icon: "terminal", run: "vylo-terminal" },
        { label: "Open Files", icon: "folder", run: "nautilus" },
        { label: "Take a screenshot", icon: "camera", run: "sh -c \"sleep 0.4; vylo-screenshot\"" },
        { label: "Settings", icon: "settings", run: "vylo-settings" }
    ].concat(Sys.live ? [] : [{ label: "Lock the screen", icon: "lock", run: "vylo-lock" }])

    Rectangle {
        id: menu
        visible: Shell.menuOpen
        x: win.menuX; y: win.menuY
        width: 220; height: items.height + 12
        radius: th.radiusSmall + 2
        color: th.popup
        border.width: 1; border.color: th.border
        Column {
            id: items
            x: 6; y: 6; width: parent.width - 12
            Repeater {
                model: win.menuItems
                delegate: Rectangle {
                    id: entry
                    required property var modelData
                    width: items.width; height: 34; radius: 8
                    color: entryArea.containsMouse ? th.accentSoft : "transparent"
                    Rectangle {
                        x: 6; width: 22; height: 22; radius: 6; color: th.iconTile
                        anchors.verticalCenter: parent.verticalCenter
                        Icon { anchors.centerIn: parent; name: entry.modelData.icon; size: 15 }
                    }
                    Text {
                        x: 38; anchors.verticalCenter: parent.verticalCenter
                        text: entry.modelData.label
                        font.family: th.fontUi; font.pixelSize: th.textBody; color: th.text
                    }
                    MouseArea {
                        id: entryArea; anchors.fill: parent; hoverEnabled: true
                        onClicked: { Shell.closeAll(); Sys.launch(entry.modelData.run) }
                    }
                }
            }
        }
    }
}
