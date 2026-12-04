import QtQuick

// The VYLO design system: colour, type, spacing, shape, glass and motion.
// Instantiate once per window and pass it to components:
//     Theme { id: th; dark: Sys.theme === "dark"; accentName: Sys.prefs.accent
//             reducedMotion: Sys.prefs.reducedMotion === true }
QtObject {
    property bool dark: true
    property string accentName: "indigo"
    property bool reducedMotion: false
    // Looks the person can choose: corners "round" | "soft" | "sharp",
    // dockSize "small" | "medium" | "large". Anything else falls back to the default.
    property string corners: "round"
    property string dockSize: "medium"

    // ---- brand colours ------------------------------------------------------
    readonly property color indigo:      "#4A47FF"   // the logo: VYLO blue

    // ---- accents (dark value, light value) ----------------------------------
    // "indigo" is the default blue. Choosing another recolours the whole desktop.
    readonly property var accents: ({
        indigo:    { d: "#4A47FF", l: "#3a36e0" },
        lilac:     { d: "#C278FF", l: "#8e3ed6" },
        cyan:      { d: "#37D9FF", l: "#0889ad" },
        rose:      { d: "#ff4fa8", l: "#c4177a" },
        amber:     { d: "#ff8a3d", l: "#b54a00" }
    })
    // Colour for the clock: "white" is the text colour, an accent name is that
    // accent, anything else follows the desktop accent. Brightened on dark.
    function tone(name) {
        if (name === "white") return text
        var a = accents[name] || accents[accentName] || accents.indigo
        var c = a[dark ? "d" : "l"]
        return dark ? Qt.lighter(c, 1.25) : c
    }
    readonly property color accent: (accents[accentName] || accents.indigo)[dark ? "d" : "l"]
    readonly property color accentSoft: Qt.alpha(accent, dark ? 0.24 : 0.14)

    // Every background, line and quiet text colour is a shade of one hue, taken
    // from the accent. The default blue uses a slightly cooler navy.
    readonly property real hue: accentName === "indigo" || !accents[accentName]
        ? 232 / 360 : accent.hslHue
    function shade(saturation, lightness, alpha) {
        return Qt.hsla(hue, saturation, lightness, alpha === undefined ? 1 : alpha)
    }
    readonly property color voidBlack:   shade(0.55, 0.095)
    readonly property color cosmicWhite: shade(1.0, 0.975)
    readonly property color highlight:   dark ? shade(1.0, 0.76) : shade(0.75, 0.42)
    // Dark text on the pale accents, white on the deep ones.
    readonly property color accentText: (accent.r * 0.3 + accent.g * 0.59 + accent.b * 0.11) > 0.6 ? shade(0.55, 0.095) : "#ffffff"

    // ---- glass surfaces -------------------------------------------------------
    // Translucency without blur: blur needs compositor support labwc lacks.
    // Popups are solid, so whatever is behind them does not show through.
    readonly property color popup:     dark ? shade(0.52, 0.13) : shade(1.0, 0.988)
    readonly property color panel:     dark ? shade(0.55, 0.087, 0.85) : shade(1.0, 0.975, 0.9)
    readonly property color surface:   dark ? shade(0.54, 0.11, 0.93) : "#f4ffffff"
    readonly property color card:      dark ? shade(0.54, 0.13, 0.76) : "#dcffffff"
    readonly property color cardAlt:   dark ? shade(0.52, 0.18, 0.5) : shade(1.0, 0.945, 0.6)
    readonly property color border:    dark ? shade(1.0, 0.76, 0.25) : shade(0.65, 0.56, 0.25)
    readonly property color edge:      dark ? "#26ffffff" : "#80ffffff"   // top highlight
    readonly property color hover:     dark ? shade(1.0, 0.76, 0.2) : Qt.alpha(accent, 0.15)
    readonly property color text:      dark ? cosmicWhite : shade(0.52, 0.145)
    readonly property color textMuted: dark ? shade(0.34, 0.72) : shade(0.23, 0.41)
    readonly property color track:     dark ? shade(1.0, 0.84, 0.2) : Qt.alpha(accent, 0.15)
    readonly property color iconTile:  dark ? "#00000000" : shade(0.46, 0.22, 0.8)   // behind line icons in light mode

    // ---- type -------------------------------------------------------------------
    readonly property string fontUi: "Inter"
    // Space Grotesk is not packaged by Fedora; it is used when installed.
    readonly property string fontHead: Qt.fontFamilies().indexOf("Space Grotesk") >= 0 ? "Space Grotesk" : "Inter"
    readonly property string fontMono: "JetBrains Mono"
    readonly property int textSmall: 11
    readonly property int textBody: 13
    readonly property int textTitle: 18

    // ---- space and shape ------------------------------------------------------------
    readonly property int space: 8
    readonly property int gap: 12
    readonly property int radius: corners === "sharp" ? 4 : corners === "soft" ? 11 : 16
    readonly property int radiusSmall: corners === "sharp" ? 3 : corners === "soft" ? 7 : 10
    readonly property int barHeight: 40
    readonly property int dockIcon: dockSize === "small" ? 36 : dockSize === "large" ? 50 : 44
    readonly property int iconSmall: 17

    // ---- motion (milliseconds; zero when reduced) ------------------------------------
    readonly property int fast: reducedMotion ? 0 : 130
    readonly property int slide: reducedMotion ? 0 : 230
}
