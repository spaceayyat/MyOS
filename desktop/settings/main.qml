import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// VYLO OS Settings: look and widgets. Every change is saved at once and the
// running desktop follows (the shell watches the same config file).
ApplicationWindow {
    id: win
    title: "VYLO OS Settings"
    width: 760
    height: 600
    minimumWidth: 620
    minimumHeight: 420
    visible: true
    color: th.dark ? th.voidBlack : th.cosmicWhite

    readonly property var pages: ["Appearance", "Wallpaper", "Widgets", "PIP", "Accounts", "System", "Shortcuts", "About"]
    // "vylo-settings --pip" (or --wallpaper, --accounts, ...) opens that page.
    property int page: Math.max(0, pages.findIndex(function (name) {
        return Qt.application.arguments.indexOf("--" + name.toLowerCase()) >= 0
    }))
    property var pictures: Sys.userPictures()
    property string problem: ""
    onPageChanged: problem = ""
    // Opens a program, saying so if it is not there.
    function start(command) {
        win.problem = Sys.launch(command) ? "" : "That program is not installed."
    }
    // Account changes ask for passwords, so they run in a terminal window that
    // stays open to show the result.
    function terminal(command) { start("foot --hold " + command) }
    property bool pipHere: Sys.pipInstalled()
    onActiveChanged: if (active) { pipHere = Sys.pipInstalled(); pictures = Sys.userPictures() }

    Theme { id: th; dark: Sys.theme === "dark"; accentName: Sys.prefs.accent; reducedMotion: Sys.prefs.reducedMotion === true
            corners: Sys.prefs.corners; dockSize: Sys.prefs.dockSize }

    component Heading: Text {
        font.family: th.fontUi; font.pixelSize: th.textSmall; font.weight: Font.DemiBold
        color: th.textMuted
    }
    component Action: Rectangle {
        id: action
        property string label
        property string hint
        signal clicked()
        Layout.fillWidth: true
        implicitHeight: 52
        radius: th.radiusSmall
        color: actionArea.containsMouse || activeFocus ? th.hover : th.cardAlt
        border.width: 1; border.color: activeFocus ? th.accent : th.border
        activeFocusOnTab: true
        Keys.onReturnPressed: clicked()
        Keys.onSpacePressed: clicked()
        Column {
            x: 14; anchors.verticalCenter: parent.verticalCenter
            Text { text: action.label; font.family: th.fontUi; font.pixelSize: 14; color: th.text }
            Text { visible: text !== ""; text: action.hint; font.family: th.fontUi; font.pixelSize: th.textSmall; color: th.textMuted }
        }
        MouseArea { id: actionArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: action.clicked() }
    }
    component Picture: Rectangle {
        id: picture
        property string key
        property alias source: image.source
        readonly property bool current: Sys.prefs.wallpaper === key
        radius: th.radiusSmall
        color: "transparent"
        border.width: current ? 3 : 1
        border.color: current ? th.accent : th.border
        Image {
            id: image
            anchors.fill: parent; anchors.margins: 4
            sourceSize.width: 400
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Sys.setPref("wallpaper", picture.key) }
    }
    // A row of choices; the chosen one is filled with the accent colour.
    component Segmented: Rectangle {
        id: seg
        property var choices: []          // [{ key, label }]
        property string current
        signal picked(string key)
        implicitWidth: row.implicitWidth + 8
        implicitHeight: 36
        radius: th.radiusSmall + 2
        color: th.cardAlt
        border.width: 1; border.color: th.border
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 4
            Repeater {
                model: seg.choices
                delegate: Rectangle {
                    id: item
                    required property var modelData
                    readonly property bool on: seg.current === modelData.key
                    width: label.implicitWidth + 28; height: 28
                    radius: th.radiusSmall
                    color: on ? th.accent : (itemArea.containsMouse ? th.hover : "transparent")
                    Behavior on color { ColorAnimation { duration: th.fast } }
                    Text {
                        id: label
                        anchors.centerIn: parent
                        text: item.modelData.label
                        font.family: th.fontUi; font.pixelSize: th.textBody
                        font.weight: item.on ? Font.DemiBold : Font.Normal
                        color: item.on ? th.accentText : th.text
                    }
                    MouseArea { id: itemArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: seg.picked(item.modelData.key) }
                }
            }
        }
    }
    component Option: RowLayout {
        id: option
        property string label
        property string hint
        property bool checked
        signal toggled(bool value)
        Layout.fillWidth: true
        spacing: 12
        Column {
            Layout.fillWidth: true
            Text { text: option.label; font.family: th.fontUi; font.pixelSize: 14; color: th.text }
            Text { visible: text !== ""; text: option.hint; font.family: th.fontUi; font.pixelSize: th.textSmall; color: th.textMuted }
        }
        Toggle {
            theme: th
            checked: option.checked
            onToggled: function (value) { option.toggled(value) }
        }
    }

    Rectangle {
        id: side
        width: 180; height: parent.height
        color: th.card
        Row {
            x: 18; y: 18; spacing: 12
            Logo { colour: th.accent; height: 26 }
            Logo { word: true; colour: th.text; height: 22; anchors.verticalCenter: parent.verticalCenter }
        }
        Column {
            x: 10; y: 70; width: parent.width - 20; spacing: 3
            Repeater {
                model: win.pages
                delegate: Rectangle {
                    required property string modelData
                    required property int index
                    width: parent.width; height: 36; radius: th.radiusSmall
                    color: win.page === index ? th.accent : (area.containsMouse ? th.hover : "transparent")
                    Text {
                        x: 12; anchors.verticalCenter: parent.verticalCenter
                        text: parent.modelData
                        font.family: th.fontUi; font.pixelSize: th.textBody
                        color: win.page === parent.index ? th.accentText : th.text
                    }
                    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: win.page = parent.index }
                }
            }
        }
    }

    StackLayout {
        anchors.left: side.right; anchors.right: parent.right
        anchors.top: parent.top; anchors.bottom: parent.bottom
        anchors.margins: 26
        currentIndex: win.page

        // ---- Appearance ---------------------------------------------------
        Flickable {
            clip: true
            contentHeight: appearance.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            ColumnLayout {
            id: appearance
            width: parent.width
            spacing: 14
            Text { text: "Appearance"; font.family: th.fontHead; font.pixelSize: 24; font.weight: Font.DemiBold; color: th.text }
            Option {
                label: "Dark theme"
                checked: Sys.theme === "dark"
                onToggled: function (value) { Sys.theme = value ? "dark" : "light" }
            }
            Option {
                label: "Reduce motion"
                hint: "Turns off fades and hover movement"
                checked: Sys.prefs.reducedMotion === true
                onToggled: function (value) { Sys.setPref("reducedMotion", value) }
            }
            Heading { text: "Accent colour" }
            Row {
                spacing: 12
                Repeater {
                    model: ["indigo", "lilac", "cyan", "rose", "amber"]
                    delegate: Rectangle {
                        required property string modelData
                        width: 34; height: 34; radius: 17
                        color: th.accents[modelData][th.dark ? "d" : "l"]
                        border.width: Sys.prefs.accent === modelData ? 3 : 0
                        border.color: th.text
                        MouseArea { anchors.fill: parent; onClicked: Sys.setPref("accent", parent.modelData) }
                    }
                }
            }
            Heading { text: "Clock colour" }
            Row {
                spacing: 12
                Repeater {
                    model: ["accent", "indigo", "lilac", "cyan", "rose", "amber", "white"]
                    delegate: Rectangle {
                        required property string modelData
                        width: 34; height: 34; radius: 17
                        color: modelData === "accent" ? th.cardAlt : th.tone(modelData)
                        border.width: Sys.prefs.clockColor === modelData ? 3 : 1
                        border.color: Sys.prefs.clockColor === modelData ? th.text : th.border
                        Text { visible: parent.modelData === "accent"; anchors.centerIn: parent; text: "A"; font.family: th.fontUi; font.pixelSize: 13; color: th.text }
                        MouseArea { anchors.fill: parent; onClicked: Sys.setPref("clockColor", parent.modelData) }
                    }
                }
            }
            Option {
                label: "Notch"
                hint: "A tab at the top of the screen with the time; click it to search"
                checked: Sys.prefs.notch !== false
                onToggled: function (value) { Sys.setPref("notch", value) }
            }
            Heading { text: "Corners" }
            Segmented {
                choices: [{ key: "round", label: "Round" }, { key: "soft", label: "Soft" }, { key: "sharp", label: "Sharp" }]
                current: Sys.prefs.corners
                onPicked: function (key) { Sys.setPref("corners", key) }
            }
            Heading { text: "Dock size" }
            Segmented {
                choices: [{ key: "small", label: "Small" }, { key: "medium", label: "Medium" }, { key: "large", label: "Large" }]
                current: Sys.prefs.dockSize
                onPicked: function (key) { Sys.setPref("dockSize", key) }
            }
            Option {
                label: "24-hour clock"
                hint: "In the top bar"
                checked: Sys.prefs.clock24 !== false
                onToggled: function (value) { Sys.setPref("clock24", value) }
            }
            Heading { text: "Greeting in the top bar" }
            TextField {
                Layout.preferredWidth: 300
                text: Sys.prefs.greeting
                maximumLength: 40
                placeholderText: "Leave empty to hide"
                placeholderTextColor: th.textMuted
                color: th.text
                font.family: th.fontUi
                background: Rectangle { radius: th.radiusSmall; color: th.cardAlt; border.width: 1; border.color: parent.activeFocus ? th.accent : th.border }
                onEditingFinished: Sys.setPref("greeting", text)
            }
            }
        }

        // ---- Wallpaper ----------------------------------------------------
        ColumnLayout {
            spacing: 16
            Text { text: "Wallpaper"; font.family: th.fontHead; font.pixelSize: 24; font.weight: Font.DemiBold; color: th.text }
            GridLayout {
                columns: 3
                columnSpacing: 10; rowSpacing: 8
                Repeater {
                    model: [
                        { key: "cosmos", label: "Cosmos" },
                        { key: "orbit-hills", label: "Orbit hills" },
                        { key: "observatory-isles", label: "Observatory isles" },
                        { key: "nebula-drift", label: "Nebula drift" },
                        { key: "deep-void", label: "Deep void" }
                    ]
                    delegate: Column {
                        id: choice
                        required property var modelData
                        spacing: 4
                        Picture {
                            width: 166; height: 94
                            key: choice.modelData.key
                            source: Sys.wallpaperUrl(choice.modelData.key, Sys.prefs.accent)
                        }
                        Text { text: choice.modelData.label; font.family: th.fontUi; font.pixelSize: 12; color: th.textMuted }
                    }
                }
            }
            Text {
                text: "Cosmos and Orbit hills follow the accent colour."
                font.family: th.fontUi; font.pixelSize: th.textSmall; color: th.textMuted
            }
            Heading { text: "Your pictures" }
            Text {
                visible: win.pictures.length === 0
                Layout.fillWidth: true; wrapMode: Text.WordWrap
                text: "Put a JPEG or PNG file in your Pictures folder and it shows up here."
                font.family: th.fontUi; font.pixelSize: th.textBody; color: th.textMuted
            }
            Flow {
                Layout.fillWidth: true
                spacing: 8
                Repeater {
                    model: win.pictures
                    delegate: Picture {
                        required property string modelData
                        width: 98; height: 62
                        key: modelData
                        source: Sys.fileUrl(modelData)
                    }
                }
            }
            Item { Layout.fillHeight: true }
        }

        // ---- Widgets ------------------------------------------------------
        ColumnLayout {
            spacing: 16
            Text { text: "Widgets"; font.family: th.fontHead; font.pixelSize: 24; font.weight: Font.DemiBold; color: th.text }
            Repeater {
                model: [
                    { key: "showClock", label: "Clock and date" },
                    { key: "showMonitor", label: "System (CPU, memory, disk, temperature)" },
                    { key: "showCalendar", label: "Calendar" },
                    { key: "showWeather", label: "Weather (no provider set up yet)" }
                ]
                delegate: Option {
                    required property var modelData
                    label: modelData.label
                    checked: Sys.prefs[modelData.key] === true
                    onToggled: function (value) { Sys.setPref(modelData.key, value) }
                }
            }
            Item { Layout.fillHeight: true }
        }

        // ---- PIP ----------------------------------------------------------
        ColumnLayout {
            spacing: 16
            Text { text: "PIP"; font.family: th.fontHead; font.pixelSize: 24; font.weight: Font.DemiBold; color: th.text }
            Text {
                Layout.fillWidth: true; wrapMode: Text.WordWrap
                text: "An optional little helper. He opens apps and links, downloads files after asking, sets reminders and changes settings. He never runs terminal commands."
                font.family: th.fontUi; font.pixelSize: th.textBody; color: th.textMuted
            }
            ColumnLayout {
                visible: !win.pipHere
                Layout.fillWidth: true
                spacing: 8
                Heading { text: "Not installed" }
                Text {
                    Layout.fillWidth: true; wrapMode: Text.WordWrap
                    text: "Download the vylo-pip package (see the install guide), then run this in a terminal from your Downloads folder:"
                    font.family: th.fontUi; font.pixelSize: th.textBody; color: th.text
                }
                TextEdit {
                    readOnly: true; selectByMouse: true
                    text: "sudo dnf install ./vylo-pip-*.rpm"
                    font.family: th.fontMono; font.pixelSize: th.textBody; color: th.text
                }
            }
            ColumnLayout {
                visible: win.pipHere
                Layout.fillWidth: true
                spacing: 16
                Option {
                    label: "Use PIP"
                    hint: "Starts him now and each time you sign in"
                    checked: Sys.prefs.pipEnabled === true
                    onToggled: function (value) {
                        Sys.setPref("pipEnabled", value)
                        if (value) Sys.launch("vylo-pip")
                    }
                }
                Heading { text: "Mood" }
                Row {
                    spacing: 8
                    Repeater {
                        model: ["cheerful", "quiet", "sleepy", "explorer"]
                        delegate: Rectangle {
                            id: mood
                            required property string modelData
                            readonly property bool current: Sys.prefs.pipMode === modelData
                            width: 96; height: 32; radius: 16
                            color: current ? th.accent : th.cardAlt
                            border.width: 1; border.color: th.border
                            Text {
                                anchors.centerIn: parent
                                text: mood.modelData.charAt(0).toUpperCase() + mood.modelData.slice(1)
                                font.family: th.fontUi; font.pixelSize: 12
                                color: mood.current ? th.accentText : th.text
                            }
                            MouseArea { anchors.fill: parent; onClicked: Sys.setPref("pipMode", mood.modelData) }
                        }
                    }
                }
                Text {
                    text: "To remove him completely:  sudo dnf remove vylo-pip"
                    font.family: th.fontUi; font.pixelSize: th.textSmall; color: th.textMuted
                }
            }
            Item { Layout.fillHeight: true }
        }

        // ---- Accounts -----------------------------------------------------
        ColumnLayout {
            spacing: 12
            Text { text: "Accounts"; font.family: th.fontHead; font.pixelSize: 24; font.weight: Font.DemiBold; color: th.text }
            Text {
                text: Sys.live ? "You are trying VYLO. Accounts you add here are gone after a restart."
                               : "Signed in as " + Sys.userName
                font.family: th.fontUi; font.pixelSize: th.textBody; color: th.textMuted
            }
            Action {
                visible: !Sys.live
                label: "Change my password"; hint: "Asks for the current one first"
                onClicked: win.terminal("vylo password")
            }
            Action {
                visible: !Sys.live
                label: "Lock the screen"; hint: "Super + L"
                onClicked: win.start("vylo-lock")
            }
            RowLayout {
                visible: !Sys.live
                spacing: 8
                Text { text: "Lock when idle after"; font.family: th.fontUi; font.pixelSize: th.textBody; color: th.text }
                Repeater {
                    model: [{ m: 5, label: "5 min" }, { m: 10, label: "10 min" }, { m: 30, label: "30 min" }, { m: 0, label: "Never" }]
                    delegate: Rectangle {
                        id: delay
                        required property var modelData
                        readonly property bool current: Sys.prefs.lockMinutes === modelData.m
                        Layout.preferredWidth: 66; Layout.preferredHeight: 30; radius: 15
                        color: current ? th.accent : th.cardAlt
                        border.width: 1; border.color: th.border
                        Text {
                            anchors.centerIn: parent
                            text: delay.modelData.label
                            font.family: th.fontUi; font.pixelSize: 12
                            color: delay.current ? th.accentText : th.text
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: { Sys.setPref("lockMinutes", delay.modelData.m); Sys.launch("vylo-idle") }
                        }
                    }
                }
            }
            Action {
                label: "Saved passwords and keys"; hint: "Wi-Fi, browser and application secrets"
                onClicked: win.start("seahorse")
            }
            Heading { text: "Add a person" }
            RowLayout {
                spacing: 10
                TextField {
                    id: newName
                    Layout.preferredWidth: 220
                    maximumLength: 31
                    validator: RegularExpressionValidator { regularExpression: /[a-z_][a-z0-9_-]*/ }
                    placeholderText: "user name (small letters)"
                    placeholderTextColor: th.textMuted
                    color: th.text; font.family: th.fontUi
                    background: Rectangle { radius: th.radiusSmall; color: th.cardAlt; border.width: 1; border.color: newName.activeFocus ? th.accent : th.border }
                }
                Toggle { id: newAdmin; theme: th; checked: false; onToggled: function (value) { checked = value } }
                Text { text: "Administrator"; font.family: th.fontUi; font.pixelSize: th.textBody; color: th.text }
            }
            Action {
                label: "Create the account"
                hint: "You choose the password in the window that opens"
                opacity: newName.acceptableInput ? 1 : 0.5
                onClicked: if (newName.acceptableInput)
                    win.terminal("vylo user add " + newName.text + (newAdmin.checked ? " --admin" : ""))
            }
            Text { visible: text !== ""; text: win.problem; font.family: th.fontUi; font.pixelSize: th.textBody; color: th.highlight }
            Item { Layout.fillHeight: true }
        }

        // ---- System -------------------------------------------------------
        ColumnLayout {
            spacing: 12
            Text { text: "System"; font.family: th.fontHead; font.pixelSize: 24; font.weight: Font.DemiBold; color: th.text }
            GridLayout {
                columns: 2
                columnSpacing: 10; rowSpacing: 10
                Layout.fillWidth: true
                Repeater {
                    model: [
                        { label: "Wi-Fi", hint: "Join a wireless network", run: "foot nmtui" },
                        { label: "Network", hint: "Wired, VPN and saved networks", run: "nm-connection-editor" },
                        { label: "Sound", hint: "Outputs, microphones, volume", run: "pavucontrol" },
                        { label: "Bluetooth", hint: "Pair headphones and more", run: "blueman-manager" },
                        { label: "Displays", hint: "Resolution and scaling", run: "wdisplays" },
                        { label: "Printers", hint: "Add and manage printers", run: "system-config-printer" },
                        { label: "Get apps", hint: "Steam, Spotify, Discord and more in one go", run: "vylo-shell --apps" },
                        { label: "Software", hint: "Install and update apps", run: "gnome-software" },
                        { label: "Disks", hint: "Drives and partitions", run: "gnome-disks" },
                        { label: "Firewall", hint: "What may reach this computer", run: "firewall-config" },
                        { label: "System monitor", hint: "What is using the computer", run: "gnome-system-monitor" }
                    ]
                    delegate: Action {
                        required property var modelData
                        label: modelData.label; hint: modelData.hint
                        onClicked: win.start(modelData.run)
                    }
                }
            }
            Text { visible: text !== ""; text: win.problem; font.family: th.fontUi; font.pixelSize: th.textBody; color: th.highlight }
            Item { Layout.fillHeight: true }
        }

        // ---- Shortcuts ----------------------------------------------------
        ColumnLayout {
            spacing: 5
            Text { text: "Shortcuts"; font.family: th.fontHead; font.pixelSize: 24; font.weight: Font.DemiBold; color: th.text }
            Repeater {
                // Matches image/config/rootfs/usr/share/vylo/labwc/rc.xml.
                model: [
                    { keys: "Super + Space", does: "Open the launcher" },
                    { keys: "Super + Enter", does: "Terminal" },
                    { keys: "Super + E", does: "Files" },
                    { keys: "Super + I", does: "Settings" },
                    { keys: "Super + L", does: "Lock the screen" },
                    { keys: "Super + Left / Right", does: "Snap the window to a side" },
                    { keys: "Super + Up", does: "Maximise or restore" },
                    { keys: "Super + Q", does: "Close the window" },
                    { keys: "Alt + Tab", does: "Switch windows" },
                    { keys: "Print", does: "Screenshot" },
                    { keys: "Shift + Print", does: "Screenshot of an area" },
                    { keys: "Right-click the desktop", does: "Desktop menu" }
                ]
                delegate: RowLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 12
                    Rectangle {
                        Layout.preferredWidth: 190; Layout.preferredHeight: 28; radius: 8
                        color: th.cardAlt; border.width: 1; border.color: th.border
                        Text { anchors.centerIn: parent; text: modelData.keys; font.family: th.fontMono; font.pixelSize: th.textSmall; color: th.text }
                    }
                    Text { Layout.fillWidth: true; text: modelData.does; font.family: th.fontUi; font.pixelSize: th.textBody; color: th.text }
                }
            }
            Item { Layout.fillHeight: true }
        }

        // ---- About --------------------------------------------------------
        ColumnLayout {
            spacing: 12
            Text { text: Sys.osName; font.family: th.fontHead; font.pixelSize: 24; font.weight: Font.DemiBold; color: th.text }
            Text { text: "Make Space Yours."; font.family: th.fontUi; font.pixelSize: 15; color: th.accent }
            Text {
                Layout.fillWidth: true; wrapMode: Text.WordWrap
                text: "A Fedora-based desktop, still early. Movable widgets and themes you can share are not built yet."
                font.family: th.fontUi; font.pixelSize: th.textBody; color: th.textMuted
            }
            Item { Layout.fillHeight: true }
        }
    }
}
