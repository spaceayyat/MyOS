import QtQuick
import QtQuick.Controls
import QtQuick.Window

// Opened by clicking the notch: volume, brightness, a few switches, search and
// the power buttons. Power actions need a second click, so a stray one cannot
// shut the machine down; locking is harmless and takes one.
Window {
    id: win
    objectName: "notchmenu"
    title: "VYLO OS Notch Menu"
    width: 380
    height: panel.height
    color: "transparent"
    visible: Shell.notchOpen

    Theme { id: th; dark: Sys.theme === "dark"; accentName: Sys.prefs.accent; reducedMotion: Sys.prefs.reducedMotion === true
            corners: Sys.prefs.corners; dockSize: Sys.prefs.dockSize }

    property string armed: ""
    Timer { id: disarm; interval: 3000; onTriggered: win.armed = "" }
    Connections {
        target: Shell
        function onNotchOpenChanged() { if (Shell.notchOpen) { Sys.refreshVolume(); Hub.refresh(); win.armed = "" } }
    }

    component Chip: Rectangle {
        id: chip
        property string icon
        property string label
        property bool active: false
        signal clicked()
        width: (parent.width - 2 * parent.spacing) / 3; height: 38; radius: th.radiusSmall + 2
        color: active ? th.accent : chipArea.containsMouse ? th.hover : th.cardAlt
        border.width: 1; border.color: th.border
        Row {
            anchors.centerIn: parent; spacing: 7
            Icon { name: chip.icon; size: 15; anchors.verticalCenter: parent.verticalCenter }
            Text {
                text: chip.label
                font.family: th.fontUi; font.pixelSize: th.textSmall; font.weight: Font.DemiBold
                color: chip.active ? th.accentText : th.text
                anchors.verticalCenter: parent.verticalCenter
            }
        }
        MouseArea { id: chipArea; anchors.fill: parent; hoverEnabled: true; onClicked: chip.clicked() }
    }

    Rectangle {
        id: panel
        width: parent.width
        height: content.implicitHeight + 32
        radius: th.radius + 4
        color: th.popup
        border.width: 1; border.color: th.border
        opacity: Shell.notchOpen ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: th.slide } }

        Column {
            id: content
            x: 16; y: 16
            width: parent.width - 32
            spacing: 12

            Row {
                width: parent.width
                spacing: 10
                Rectangle {
                    width: 34; height: 34; radius: th.radiusSmall
                    color: muteArea.containsMouse ? th.hover : th.iconTile
                    Icon { anchors.centerIn: parent; name: Sys.volume < 0 || Sys.muted ? "muted" : "volume" }
                    MouseArea { id: muteArea; anchors.fill: parent; hoverEnabled: true; onClicked: Sys.toggleMute() }
                }
                Slider {
                    id: level
                    visible: Sys.volume >= 0
                    width: parent.width - 100; height: 34
                    from: 0; to: 100; stepSize: 1
                    value: Sys.volume
                    onMoved: Sys.setVolume(value)
                }
                Text {
                    visible: Sys.volume >= 0
                    anchors.verticalCenter: parent.verticalCenter
                    text: Math.round(level.value) + "%"
                    font.family: th.fontMono; font.pixelSize: th.textSmall; color: th.text
                }
                Text {
                    visible: Sys.volume < 0
                    anchors.verticalCenter: parent.verticalCenter
                    text: "No audio device found"
                    font.family: th.fontUi; font.pixelSize: th.textBody; color: th.textMuted
                }
            }
            Row {
                visible: Hub.brightness >= 0
                width: parent.width
                spacing: 10
                Rectangle {
                    width: 34; height: 34; radius: th.radiusSmall; color: th.iconTile
                    Icon { anchors.centerIn: parent; name: "brightness" }
                }
                Slider {
                    id: light
                    width: parent.width - 100; height: 34
                    from: 1; to: 100; stepSize: 1
                    value: Hub.brightness
                    onMoved: Hub.setBrightness(value)
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Math.round(light.value) + "%"
                    font.family: th.fontMono; font.pixelSize: th.textSmall; color: th.text
                }
            }

            Row {
                width: parent.width
                spacing: 8
                Chip { icon: "brightness"; label: "Night light"; active: Sys.prefs.nightLight === true
                       onClicked: { Sys.setPref("nightLight", !active); Sys.launch("vylo-nightlight") } }
                Chip { icon: "battery"; label: "Keep awake"; active: Sys.prefs.keepAwake === true
                       onClicked: { Sys.setPref("keepAwake", !active); Sys.launch("vylo-idle") } }
                Chip { icon: "bell"; label: "Quiet"; active: Notices.quiet
                       onClicked: Notices.quiet = !Notices.quiet }
            }

            Rectangle {
                width: parent.width; height: 38; radius: th.radiusSmall + 2
                color: searchArea.containsMouse ? th.hover : th.cardAlt
                border.width: 1; border.color: th.border
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    x: 12; spacing: 9
                    Icon { name: "search"; size: 15; anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        text: "Search, calculate, or change a setting"
                        font.family: th.fontUi; font.pixelSize: th.textBody; color: th.textMuted
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
                MouseArea { id: searchArea; anchors.fill: parent; hoverEnabled: true; onClicked: Shell.launcherOpen = true }
            }

            Row {
                width: parent.width
                spacing: 8
                Repeater {
                    model: [
                        { key: "lock", label: "Lock" }, { key: "suspend", label: "Sleep" },
                        { key: "logout", label: "Log out" }, { key: "reboot", label: "Restart" },
                        { key: "poweroff", label: "Shut down" }
                    ]
                    delegate: Rectangle {
                        id: power
                        required property var modelData
                        readonly property bool isArmed: win.armed === modelData.key
                        width: (parent.width - 4 * parent.spacing) / 5; height: 58; radius: th.radiusSmall + 2
                        color: isArmed ? th.accent : powerArea.containsMouse ? th.hover : th.cardAlt
                        border.width: 1; border.color: th.border
                        Column {
                            anchors.centerIn: parent; spacing: 5
                            Icon { name: power.modelData.key; size: 18; anchors.horizontalCenter: parent.horizontalCenter }
                            Text {
                                text: power.isArmed ? "Sure?" : power.modelData.label
                                font.family: th.fontUi; font.pixelSize: 10
                                color: power.isArmed ? th.accentText : th.textMuted
                                anchors.horizontalCenter: parent.horizontalCenter
                            }
                        }
                        MouseArea {
                            id: powerArea; anchors.fill: parent; hoverEnabled: true
                            onClicked: {
                                if (power.isArmed || power.modelData.key === "lock") { Shell.closeAll(); Sys.power(power.modelData.key) }
                                else { win.armed = power.modelData.key; disarm.restart() }
                            }
                        }
                    }
                }
            }
        }
    }
}
