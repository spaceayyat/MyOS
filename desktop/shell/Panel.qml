import QtQuick
import QtQuick.Window

// The VYLO Bar: identity on the left, search in the middle, status on the right.
Window {
    id: win
    objectName: "panel"
    title: "VYLO OS Bar"
    width: 1280
    height: 40
    visible: false
    color: th.panel

    Theme { id: th; dark: Sys.theme === "dark"; accentName: Sys.prefs.accent; reducedMotion: Sys.prefs.reducedMotion === true
            corners: Sys.prefs.corners; dockSize: Sys.prefs.dockSize }
    property date now: new Date()
    Timer { interval: 1000; repeat: true; running: true; onTriggered: win.now = new Date() }

    component BarButton: Rectangle {
        id: btn
        default property alias content: inner.data
        property bool active: false
        signal clicked()
        height: 30
        width: inner.width + 18
        radius: th.radiusSmall
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        color: active ? th.accentSoft : (area.containsMouse ? th.hover : "transparent")
        Behavior on color { ColorAnimation { duration: th.fast } }
        Row { id: inner; anchors.centerIn: parent; spacing: 10 }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: btn.clicked() }
    }
    component StatusIcon: Rectangle {
        property alias name: icon.name
        width: 22; height: 22; radius: 6; color: th.iconTile
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        Icon { id: icon; anchors.centerIn: parent; size: th.iconSmall }
    }

    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Qt.alpha(th.border, 0.5) }

    Row {
        anchors.left: parent.left
        anchors.leftMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10
        BarButton {
            active: Shell.launcherOpen
            onClicked: Shell.launcherOpen = !Shell.launcherOpen
            Logo {
                colour: th.accent
                height: 21
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Sys.osName
                font.family: th.fontHead; font.pixelSize: 14; font.weight: Font.DemiBold
                color: th.text
            }
        }
        Text {
            id: greeting
            visible: Sys.prefs.greeting !== "" && win.width >= 1100
            anchors.verticalCenter: parent.verticalCenter
            text: Sys.prefs.greeting
            font.family: th.fontUi; font.pixelSize: th.textBody
            color: th.textMuted
        }
    }

    // The notch: a dark tab hanging from the top edge. It shows the time and
    // opens the launcher; hovering widens it. Turn it off in Settings to get the
    // plain search field back.
    Rectangle {
        id: notch
        visible: Sys.prefs.notch !== false
        anchors.horizontalCenter: parent.horizontalCenter
        y: -16
        height: 16 + 34
        width: notchArea.containsMouse || Shell.launcherOpen ? 330 : 190
        radius: 16
        color: th.dark ? "#04050c" : "#12141f"
        border.width: 1; border.color: Qt.alpha(th.accent, 0.35)
        Behavior on width { NumberAnimation { duration: th.slide; easing.type: Easing.OutCubic } }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 16 + (34 - height) / 2
            spacing: 12
            Text {
                text: Qt.formatDateTime(win.now, Sys.prefs.clock24 === false ? "h:mm AP" : "HH:mm")
                font.family: th.fontHead; font.pixelSize: 15; font.weight: Font.DemiBold
                color: Sys.prefs.clockColor === "accent" ? "#ffffff" : th.tone(Sys.prefs.clockColor)
            }
            Rectangle {
                visible: Sys.prefs.nightLight === true || Sys.prefs.keepAwake === true
                width: 6; height: 6; radius: 3; color: th.accent
                anchors.verticalCenter: parent.verticalCenter
            }
            Icon { visible: notchArea.containsMouse || Shell.launcherOpen; name: "search"; size: 14; anchors.verticalCenter: parent.verticalCenter }
            Text {
                visible: notchArea.containsMouse || Shell.launcherOpen
                text: "Search, calculate, or change a setting"
                font.family: th.fontUi; font.pixelSize: 12; color: "#b9bdd6"
                anchors.verticalCenter: parent.verticalCenter
            }
        }
        MouseArea { id: notchArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Shell.launcherOpen = !Shell.launcherOpen }
    }

    Rectangle {
        visible: Sys.prefs.notch === false
        anchors.centerIn: parent
        width: Math.min(380, win.width * 0.3)
        height: 28
        radius: Math.min(14, th.radius)
        color: searchArea.containsMouse ? th.hover : Qt.alpha(th.cardAlt, 0.55)
        border.width: 0
        Row {
            anchors.verticalCenter: parent.verticalCenter
            x: 12; spacing: 9
            Rectangle {
                width: 18; height: 18; radius: 5; color: th.iconTile
                Icon { anchors.centerIn: parent; name: "search"; size: 14 }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Search applications"
                font.family: th.fontUi; font.pixelSize: 12; color: th.textMuted
            }
        }
        MouseArea { id: searchArea; anchors.fill: parent; hoverEnabled: true; onClicked: Shell.launcherOpen = true }
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4
        BarButton {
            active: Shell.flyoutOpen
            onClicked: Shell.flyoutOpen = !Shell.flyoutOpen
            StatusIcon { name: Sys.networkState }
            StatusIcon { name: Sys.volume < 0 || Sys.muted ? "muted" : "volume" }
            StatusIcon { visible: Sys.batteryPercent >= 0; name: "battery" }
            Text {
                visible: Sys.batteryPercent >= 0
                anchors.verticalCenter: parent.verticalCenter
                text: Sys.batteryPercent + "%" + (Sys.batteryCharging ? " +" : "")
                font.family: th.fontUi; font.pixelSize: 12; color: th.text
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatDateTime(win.now, Sys.prefs.clock24 === false ? "ddd d MMM   h:mm AP" : "ddd d MMM   HH:mm")
                font.family: th.fontUi; font.pixelSize: th.textBody; font.weight: Font.DemiBold
                color: Sys.prefs.clockColor === "accent" ? th.text : th.tone(Sys.prefs.clockColor)
            }
        }
    }
}
