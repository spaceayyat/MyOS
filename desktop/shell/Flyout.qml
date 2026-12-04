import QtQuick
import QtQuick.Controls
import QtQuick.Window

// Opened from the right of the bar: volume, connection and battery,
// notifications and a month calendar.
Window {
    id: win
    objectName: "flyout"
    title: "VYLO OS Quick Panel"
    width: 340
    height: Math.min(740, Screen.height - 130)
    color: "transparent"
    visible: Shell.flyoutOpen

    Theme { id: th; dark: Sys.theme === "dark"; accentName: Sys.prefs.accent; reducedMotion: Sys.prefs.reducedMotion === true
            corners: Sys.prefs.corners; dockSize: Sys.prefs.dockSize }

    Connections {
        target: Shell
        function onFlyoutOpenChanged() { if (Shell.flyoutOpen) { Sys.refreshVolume(); Hub.refresh(); month.offset = 0 } }
    }

    function run(command) { Shell.closeAll(); Sys.launch(command) }

    // A switch with a name. Hardware that is missing says so and cannot be pressed.
    component Tile: Rectangle {
        id: tile
        property string icon
        property string label
        property bool available: true
        property bool active: false
        signal clicked()
        width: (parent.width - parent.spacing) / 2; height: 50; radius: th.radiusSmall + 4
        color: available && active ? th.accent : tileArea.containsMouse && available ? th.hover : th.cardAlt
        border.width: 1; border.color: th.border
        opacity: available ? 1 : 0.55
        Rectangle {
            x: 10; width: 28; height: 28; radius: th.radiusSmall - 2 > 1 ? th.radiusSmall - 2 : 2; color: th.iconTile
            anchors.verticalCenter: parent.verticalCenter
            Icon { anchors.centerIn: parent; name: tile.icon }
        }
        Column {
            x: 46; anchors.verticalCenter: parent.verticalCenter
            Text {
                text: tile.label
                font.family: th.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold
                color: tile.available && tile.active ? th.accentText : th.text
            }
            Text {
                text: !tile.available ? "Not found" : tile.active ? "On" : "Off"
                font.family: th.fontUi; font.pixelSize: th.textSmall
                color: tile.available && tile.active ? th.accentText : th.textMuted
            }
        }
        MouseArea { id: tileArea; anchors.fill: parent; hoverEnabled: true; enabled: tile.available; onClicked: tile.clicked() }
    }
    component RoundButton: Rectangle {
        id: round
        property string icon
        signal clicked()
        width: 32; height: 32; radius: 16
        color: roundArea.containsMouse ? th.hover : th.iconTile
        border.width: 1; border.color: th.border
        Icon { anchors.centerIn: parent; name: round.icon; size: 16 }
        MouseArea { id: roundArea; anchors.fill: parent; hoverEnabled: true; onClicked: round.clicked() }
    }

    Card {
        theme: th
        anchors.fill: parent
        color: th.popup

        Column {
            id: top
            width: parent.width
            spacing: 12
            Grid {
                columns: 2; spacing: 8
                width: parent.width
                Tile {
                    icon: "wifi"; label: "Wi-Fi"
                    available: Hub.wifiAvailable; active: Hub.wifiOn
                    onClicked: Hub.setWifi(!Hub.wifiOn)
                }
                Tile {
                    icon: "bluetooth"; label: "Bluetooth"
                    available: Hub.bluetoothAvailable; active: Hub.bluetoothOn
                    onClicked: Hub.setBluetooth(!Hub.bluetoothOn)
                }
                Tile {
                    icon: "bell"; label: "Do not disturb"
                    active: Notices.quiet
                    onClicked: Notices.quiet = !Notices.quiet
                }
                Tile {
                    icon: "brightness"; label: "Night light"
                    active: Sys.prefs.nightLight === true
                    onClicked: { Sys.setPref("nightLight", !active); Sys.launch("vylo-nightlight") }
                }
                Tile {
                    icon: "battery"; label: "Keep awake"
                    active: Sys.prefs.keepAwake === true
                    onClicked: { Sys.setPref("keepAwake", !active); Sys.launch("vylo-idle") }
                }
                Tile {
                    icon: "moon"; label: "Dark theme"
                    active: Sys.theme === "dark"
                    onClicked: Sys.theme = Sys.theme === "dark" ? "light" : "dark"
                }
            }
            Row {
                width: parent.width
                spacing: 10
                Rectangle {
                    width: 32; height: 32; radius: th.radiusSmall
                    color: muteArea.containsMouse ? th.hover : th.iconTile
                    Icon { anchors.centerIn: parent; name: Sys.volume < 0 || Sys.muted ? "muted" : "volume" }
                    MouseArea { id: muteArea; anchors.fill: parent; hoverEnabled: true; onClicked: Sys.toggleMute() }
                }
                Slider {
                    id: level
                    visible: Sys.volume >= 0
                    width: parent.width - 90; height: 32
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
                    width: 32; height: 32; radius: th.radiusSmall; color: th.iconTile
                    Icon { anchors.centerIn: parent; name: "brightness" }
                }
                Slider {
                    id: light
                    width: parent.width - 90; height: 32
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
                Text {
                    width: parent.width - actions.width - 8
                    anchors.verticalCenter: parent.verticalCenter
                    elide: Text.ElideRight
                    text: ({ wired: "Wired network", wifi: "Wi-Fi connected", offline: "Not connected" })[Sys.networkState]
                          + (Sys.batteryPercent >= 0 ? "   ·   Battery " + Sys.batteryPercent + "%" : "")
                    font.family: th.fontUi; font.pixelSize: 12; color: th.textMuted
                }
                Row {
                    id: actions
                    spacing: 6
                    RoundButton { icon: "camera"; onClicked: win.run("sh -c \"sleep 0.4; vylo-screenshot\"") }
                    RoundButton { icon: "settings"; onClicked: win.run("vylo-settings") }
                    RoundButton { icon: "lock"; visible: !Sys.live; onClicked: win.run("vylo-lock") }
                }
            }
            Rectangle { width: parent.width; height: 1; color: th.border }
            Item {
                width: parent.width; height: 24
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Notifications"
                    font.family: th.fontHead; font.pixelSize: 14; font.weight: Font.DemiBold; color: th.text
                }
                Row {
                    anchors.right: parent.right; spacing: 10
                    Text {
                        visible: Notices.history.length > 0
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Clear"
                        font.family: th.fontUi; font.pixelSize: 12; color: th.textMuted
                        MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: Notices.clearAll() }
                    }
                }
            }
        }

        ListView {
            anchors.top: top.bottom; anchors.topMargin: 10
            anchors.bottom: month.top; anchors.bottomMargin: 12
            width: parent.width
            clip: true
            spacing: 8
            model: Notices.history
            delegate: NoticeCard {
                required property var modelData
                theme: th
                notice: modelData
                width: ListView.view.width
                onDismissed: Notices.dismiss(modelData.id)
            }
            Text {
                anchors.centerIn: parent
                visible: Notices.history.length === 0
                text: "All quiet"
                font.family: th.fontUi; font.pixelSize: th.textBody; color: th.textMuted
            }
        }

        MonthView { id: month; theme: th; width: parent.width; anchors.bottom: parent.bottom }
    }
}
