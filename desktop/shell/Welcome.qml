import QtQuick
import QtQuick.Window

// Shown when VYLO starts: on the live image it offers to install; after an
// installation it asks, once, how the desktop should look.
Window {
    id: win
    objectName: "welcome"
    title: "Welcome to VYLO"
    readonly property bool apps: Shell.appsPage
    width: apps ? 640 : 520
    height: apps ? 660 : 400
    color: "transparent"
    visible: Shell.welcomeOpen

    Theme { id: th; dark: Sys.theme === "dark"; accentName: Sys.prefs.accent; reducedMotion: Sys.prefs.reducedMotion === true
            corners: Sys.prefs.corners; dockSize: Sys.prefs.dockSize }
    property string problem: ""
    readonly property bool pipHere: Sys.pipInstalled()

    function install() {
        if (Sys.launch("liveinst"))
            Shell.welcomeOpen = false
        else
            win.problem = "The installer could not be started."
    }
    // Ninite-style: tick what you want, install it all in one go.
    property var picked: ({})
    property int pickedCount: 0
    readonly property var catalog: Sys.appCatalog()
    // The catalogue's groups in the order they first appear.
    readonly property var groups: {
        var seen = []
        for (var i = 0; i < catalog.length; ++i)
            if (seen.indexOf(catalog[i].group) < 0) seen.push(catalog[i].group)
        return seen
    }
    function toggleApp(id) {
        var next = Object.assign({}, picked)
        if (next[id]) delete next[id]; else next[id] = true
        picked = next
        pickedCount = Object.keys(next).length
    }
    function installPicked() {
        var ids = Object.keys(picked)
        if (ids.length === 0) return
        Sys.launch("vylo-terminal vylo-apps install " + ids.join(" "))
        finish()
    }
    function finish() {
        Shell.appsPage = false
        picked = ({}); pickedCount = 0
        if (!Sys.live)
            Sys.setPref("welcomeDone", true)
        Shell.welcomeOpen = false
    }

    component Button: Rectangle {
        id: button
        property string label
        property bool primary: false
        signal clicked()
        height: 44; radius: 22
        color: primary ? th.accent : (area.containsMouse ? th.hover : th.cardAlt)
        border.width: activeFocus ? 2 : 1
        border.color: activeFocus ? th.highlight : th.border
        activeFocusOnTab: true
        Keys.onReturnPressed: clicked()
        Keys.onEnterPressed: clicked()
        Keys.onSpacePressed: clicked()
        Text {
            anchors.centerIn: parent; text: button.label
            font.family: th.fontUi; font.pixelSize: 14; font.weight: Font.DemiBold
            color: button.primary ? th.accentText : th.text
        }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: button.clicked() }
    }

    Rectangle {
        anchors.fill: parent
        radius: th.radius
        color: th.popup
        border.width: 1; border.color: th.border
        focus: true
        Keys.onEscapePressed: win.finish()

        // The apps page.
        Item {
            visible: win.apps
            anchors.fill: parent
            Text {
                x: 36; y: 28
                text: "Choose your apps"
                font.family: th.fontHead; font.pixelSize: 24; font.weight: Font.DemiBold; color: th.text
            }
            Text {
                x: 36; y: 64; width: parent.width - 72; wrapMode: Text.WordWrap
                text: "Tick what you want. It all installs in one go, from the Fedora repositories and Flathub, so you need an internet connection and your password."
                font.family: th.fontUi; font.pixelSize: th.textBody; color: th.textMuted
            }
            Flickable {
                x: 36; y: 112; width: parent.width - 72; height: parent.height - 112 - 92
                clip: true
                contentHeight: groupsColumn.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                Column {
                    id: groupsColumn
                    width: parent.width
                    spacing: 12
                    Repeater {
                        model: win.groups
                        delegate: Column {
                            id: groupBlock
                            required property string modelData
                            width: groupsColumn.width
                            spacing: 6
                            Text { text: groupBlock.modelData; font.family: th.fontHead; font.pixelSize: th.textBody; font.weight: Font.DemiBold; color: th.textMuted }
                            Flow {
                                width: parent.width
                                spacing: 8
                                Repeater {
                                    model: win.catalog.filter(function (a) { return a.group === groupBlock.modelData })
                                    delegate: Rectangle {
                        id: entry
                        required property var modelData
                        readonly property bool on: win.picked[modelData.id] === true
                        width: (parent.width - 16) / 3; height: 48; radius: th.radiusSmall + 2
                        color: on ? th.accentSoft : (entryArea.containsMouse ? th.hover : th.cardAlt)
                        border.width: on ? 2 : 1; border.color: on ? th.accent : th.border
                        Rectangle {
                            x: 12; anchors.verticalCenter: parent.verticalCenter
                            width: 20; height: 20; radius: 6
                            color: entry.on ? th.accent : "transparent"
                            border.width: 2; border.color: entry.on ? th.accent : th.textMuted
                            Text { visible: entry.on; anchors.centerIn: parent; text: "✓"; font.pixelSize: 13; font.weight: Font.Bold; color: th.accentText }
                        }
                        Column {
                            x: 44; anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 52
                            Text { width: parent.width; elide: Text.ElideRight; text: entry.modelData.name; font.family: th.fontUi; font.pixelSize: th.textBody; font.weight: Font.DemiBold; color: th.text }
                            Text { text: entry.modelData.source === "flatpak" ? "Flathub" : "Fedora"; font.family: th.fontUi; font.pixelSize: th.textSmall; color: th.textMuted }
                        }
                        MouseArea { id: entryArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.toggleApp(entry.modelData.id) }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            Button {
                x: 36; y: parent.height - 76; width: 260
                primary: win.pickedCount > 0
                label: win.pickedCount > 0 ? "Install " + win.pickedCount + (win.pickedCount === 1 ? " app" : " apps") : "Pick at least one app"
                onClicked: win.installPicked()
            }
            Button {
                x: 308; y: parent.height - 76; width: 150
                label: "Not now"
                onClicked: win.finish()
            }
        }

        Column {
            visible: !win.apps
            x: 40; y: 32
            width: parent.width - 80
            spacing: 14
            Row {
                spacing: 14
                Logo { colour: th.accent; height: 40 }
                Logo { word: true; colour: th.text; height: 32; anchors.verticalCenter: parent.verticalCenter }
            }
            Text {
                text: Sys.live ? "Welcome. Make Space Yours." : "Make it yours."
                font.family: th.fontHead; font.pixelSize: 24; font.weight: Font.DemiBold; color: th.text
            }
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: Sys.live
                      ? "You are running VYLO from the installation media. Install it, or look around first. The installer asks you to confirm before it changes any disk."
                      : "Pick a look. You can change it later in Settings."
                font.family: th.fontUi; font.pixelSize: th.textBody; color: th.textMuted
            }

            // First start of an installed system.
            Column {
                visible: !Sys.live
                width: parent.width
                spacing: 14
                Row {
                    spacing: 8
                    Button { width: 100; height: 36; label: "Dark"; primary: Sys.theme === "dark"; onClicked: Sys.theme = "dark" }
                    Button { width: 100; height: 36; label: "Light"; primary: Sys.theme === "light"; onClicked: Sys.theme = "light" }
                }
                Row {
                    spacing: 12
                    Repeater {
                        model: [{ name: "indigo", colour: "#4A47FF" }, { name: "lilac", colour: "#C278FF" },
                                { name: "cyan", colour: "#37D9FF" }, { name: "rose", colour: "#FF4FA8" },
                                { name: "amber", colour: "#FF8A3D" }]
                        delegate: Rectangle {
                            id: dot
                            required property var modelData
                            width: 30; height: 30; radius: 15
                            color: modelData.colour
                            border.width: Sys.prefs.accent === modelData.name ? 3 : 0
                            border.color: th.text
                            MouseArea { anchors.fill: parent; onClicked: Sys.setPref("accent", dot.modelData.name) }
                        }
                    }
                }
                Row {
                    visible: win.pipHere
                    spacing: 12
                    Toggle {
                        theme: th
                        checked: Sys.prefs.pipEnabled === true
                        onToggled: function (value) {
                            Sys.setPref("pipEnabled", value)
                            if (value) Sys.launch("vylo-pip")
                        }
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        Text { text: "Turn on PIP, the little helper"; font.family: th.fontUi; font.pixelSize: th.textBody; color: th.text }
                        Text { text: "Opens apps and links, and sets reminders. Optional."; font.family: th.fontUi; font.pixelSize: th.textSmall; color: th.textMuted }
                    }
                }
            }
            Text {
                visible: win.problem !== ""
                text: win.problem
                font.family: th.fontUi; font.pixelSize: th.textBody; color: th.highlight
            }
        }

        // The VM test clicks the first button: keep x 40, y 318, 220 x 44.
        Button {
            id: main
            visible: !win.apps
            x: 40; y: 318; width: 220
            primary: true
            focus: true
            label: Sys.live ? "Install VYLO" : "Start using VYLO"
            onClicked: Sys.live ? win.install() : win.finish()
        }
        Button {
            visible: Sys.live && !win.apps
            x: 272; y: 318; width: 208
            label: "Try it first"
            onClicked: win.finish()
        }
        Button {
            visible: !Sys.live && !win.apps
            x: 272; y: 318; width: 208
            label: "Choose apps"
            onClicked: Shell.appsPage = true
        }
    }
    onVisibleChanged: if (visible) main.forceActiveFocus()
}
