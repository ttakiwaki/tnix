pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Shared palette, paths and visual constants.
QtObject {
    id: theme

    readonly property string home: Quickshell.env("HOME") || ""
    readonly property string cacheHome: Quickshell.env("XDG_CACHE_HOME") || (home + "/.cache")

    // Paths resolved outside the dotfiles directory so nothing is hardcoded to /home/taki.
    readonly property string walPath: cacheHome + "/wal/colors"
    readonly property string powerScript: Quickshell.shellPath("power")

    readonly property string fontFamily: "JetBrains Mono"

    // --- Typography, motion, spacing and shape scale ---
    readonly property int fontSizeSm: 11
    readonly property int fontSizeBase: 12
    readonly property int fontSizeLg: 13
    readonly property int fontSizeXl: 14

    readonly property int motionCava: 50
    readonly property int motionFast: 140
    readonly property int motionBase: 200
    readonly property int motionSlow: 300

    readonly property int spaceXs: 4
    readonly property int spaceSm: 8
    readonly property int spaceMd: 12
    readonly property int spaceLg: 16

    readonly property int radiusHairline: 1
    readonly property real radiusCava: 1.5
    // Reserved for larger floating UI surfaces, not the bar itself.
    readonly property int radiusPanel: 16

    readonly property int barHeight: 40
    readonly property int barPaddingX: 16
    readonly property int barPaddingY: 5
    readonly property real inkShadowBlur: 0.75
    readonly property int inkShadowOffsetY: 1

    // --- Palette (live-reloaded pywal colors) ---
    property var walColors: []
    property FileView walFile: FileView {
        path: theme.walPath
        watchChanges: true
        onFileChanged: reload()
        onInternalTextChanged: theme.reloadPalette()
    }

    function reloadPalette() {
        const raw = walFile.text();
        if (!raw) {
            theme.walColors = [];
            return;
        }
        const colors = [];
        const lines = raw.trim().split("\n");
        for (let i = 0; i < lines.length; i++) {
            const c = lines[i].trim();
            if (/^#[0-9a-fA-F]{6}$/.test(c))
                colors.push(c);
        }
        theme.walColors = colors;
    }

    // Mapped pywal palette with safe fallbacks
    readonly property color cBg: walColors.length > 0 ? walColors[0] : "#121212"
    readonly property color cFg: walColors.length > 7 ? walColors[7] : "#FFFFFF"
    readonly property color cAccent: walColors.length > 4 ? walColors[4] : "#FFFFFF"
    readonly property color cGrad1: walColors.length > 2 ? walColors[2] : "#89b4fa"
    readonly property color cGrad2: walColors.length > 4 ? walColors[4] : "#cba6f7"
    readonly property color cGrad3: walColors.length > 6 ? walColors[6] : "#f5c2e7"

    // Derived floating-ink tokens.
    readonly property color cTextMuted: Qt.rgba(cFg.r, cFg.g, cFg.b, 0.62)
    readonly property color cTextDim: Qt.rgba(cFg.r, cFg.g, cFg.b, 0.38)
    readonly property color cAccentDim: Qt.rgba(cAccent.r, cAccent.g, cAccent.b, 0.42)
    readonly property color cAccentGhost: Qt.rgba(cAccent.r, cAccent.g, cAccent.b, 0.35)
    readonly property color cHairline: Qt.rgba(cFg.r, cFg.g, cFg.b, 0.22)
    readonly property color cInkShadow: Qt.rgba(cBg.r, cBg.g, cBg.b, 0.92)

    // Reserved surface tokens for future floating UI panels.
    readonly property color cSurface: Qt.rgba(cBg.r, cBg.g, cBg.b, 0.78)
    readonly property color cSurfaceBorder: Qt.rgba(cAccent.r, cAccent.g, cAccent.b, 0.28)

    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }

    function mix(a, b, t) {
        return Qt.rgba(
            a.r + (b.r - a.r) * t,
            a.g + (b.g - a.g) * t,
            a.b + (b.b - a.b) * t,
            a.a + (b.a - a.a) * t
        );
    }

}
