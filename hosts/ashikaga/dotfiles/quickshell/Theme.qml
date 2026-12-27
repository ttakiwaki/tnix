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

    readonly property string fontFamily: "JetBrains Mono"

    // --- Typography, motion, spacing and shape scale ---
    readonly property int fontSizeSm: 11
    readonly property int fontSizeBase: 12
    readonly property int fontSizeLg: 13
    readonly property int fontSizeXl: 14

    readonly property int motionFast: 140
    readonly property int motionBase: 200

    readonly property int spaceXs: 4
    readonly property int spaceSm: 8
    readonly property int spaceMd: 12
    readonly property int spaceLg: 16

    readonly property int barHeight: 22
    readonly property int barPaddingX: 12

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

    readonly property color cBg: "#18181b"
    readonly property color cFg: "#e4e3e7"
    readonly property color walAccent: walColors.length > 4 ? walColors[4] : "#d0b58c"
    readonly property color cAccent: walAccent.hslLightness >= 0.55 ? walAccent
        : Qt.hsla(walAccent.hslHue, walAccent.hslSaturation, 0.55, 1)
    readonly property color cUrgent: walColors.length > 1 ? walColors[1] : "#ef7777"

    readonly property color cTextMuted: alpha(cFg, 0.72)
    readonly property color cTextDim: alpha(cFg, 0.58)
    readonly property color cAccentGhost: alpha(cAccent, 0.65)
    readonly property color cHairline: alpha(cFg, 0.16)

    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }
}
