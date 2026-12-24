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
    readonly property string updateCheckScript: Quickshell.shellPath("scripts/check-updates.sh")

    readonly property string fontFamily: "JetBrains Mono"
    readonly property int barRadius: 10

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
