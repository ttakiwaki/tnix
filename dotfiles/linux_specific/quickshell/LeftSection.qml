import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Widgets
import QtQuick

// --- LEFT: Hyprland Workspaces, swapped for a search input while launching ---
Row {
    id: root

    property color cBg
    property color cFg
    property color cAccent
    property string screenName: ""

    spacing: 6

    // --- Launcher state (owned by the bar window; toggled via qs ipc) ---
    required property bool searchOpen
    signal searchToggled(bool value)
    property string query: ""

    // Closest fuzzy match for the current query, or null
    readonly property var bestMatch: {
        const q = root.query.trim().toLowerCase();
        if (!q) return null;
        let best = null;
        let bestScore = -Infinity;
        const apps = DesktopEntries.applications.values;
        for (let i = 0; i < apps.length; i++) {
            const entry = apps[i];
            const score = root.fuzzyScore(q, entry);
            if (score === null) continue;
            const name = (entry.name || "").toLowerCase();
            if (score > bestScore
                    || (score === bestScore && best !== null
                        && name < (best.name || "").toLowerCase())) {
                best = entry;
                bestScore = score;
            }
        }
        return best;
    }

    function fuzzyScore(q, entry) {
        let best = root.scoreText(q, entry.name || "");
        const generic = root.scoreText(q, entry.genericName || "");
        if (generic !== null)
            best = best === null ? generic - 50 : Math.max(best, generic - 50);
        const keywords = (entry.keywords || []).join(" ");
        const kw = root.scoreText(q, keywords);
        if (kw !== null)
            best = best === null ? kw - 80 : Math.max(best, kw - 80);
        return best;
    }

    // Subsequence fuzzy score; null when q is not a subsequence of text.
    // Prefix hits win big, then word-boundary and consecutive bonuses.
    function scoreText(q, text) {
        const t = text.toLowerCase();
        if (!t) return null;
        if (t.startsWith(q)) return 1000 - t.length;
        let qi = 0;
        let score = 0;
        let lastPos = -2;
        for (let p = 0; p < t.length && qi < q.length; p++) {
            if (t[p] !== q[qi]) continue;
            score += 10;
            if (p === 0 || " -_/.".indexOf(t[p - 1]) !== -1) score += 15;
            if (p === lastPos + 1) score += 10;
            lastPos = p;
            qi++;
        }
        return qi === q.length ? score : null;
    }

    function isFocusedScreen() {
        const mon = Hyprland.focusedMonitor;
        if (!mon || !root.screenName) return true;
        return mon.name === root.screenName;
    }

    function openSearch() {
        if (!root.isFocusedScreen()) { root.closeSearch(); return; }
        root.searchToggled(true);
    }

    function closeSearch() {
        root.searchToggled(false);
    }

    function toggleSearch() {
        if (root.searchOpen) root.closeSearch();
        else root.openSearch();
    }

    function launchBest() {
        if (!root.bestMatch) return;
        const entry = root.bestMatch;
        root.closeSearch();
        if (entry.runInTerminal) {
            Quickshell.execDetached({
                command: ["kitty", "-e"].concat(entry.command),
                workingDirectory: entry.workingDirectory
            });
        } else {
            Quickshell.execDetached({
                command: entry.command,
                workingDirectory: entry.workingDirectory
            });
        }
    }

    IpcHandler {
        target: "launcher"
        function toggle() { root.toggleSearch(); }
        function open() { root.openSearch(); }
        function close() { root.closeSearch(); }
    }

    onSearchOpenChanged: {
        if (root.searchOpen) {
            input.text = "";
            root.query = "";
            Qt.callLater(function () {
                if (root.searchOpen) input.forceActiveFocus();
            });
        }
    }

    // --- Workspaces (hidden while searching) ---
    Row {
        spacing: 6
        visible: !root.searchOpen

        // Workspaces that contain windows, plus the focused workspace even when
        // empty (so the active pill is always visible). E.g. windows only on
        // 1, 2 and 5 shows exactly 1, 2, 5.
        property var visibleWorkspaces: {
            let ids = [];
            let list = Hyprland.workspaces.values;
            for (let i = 0; i < list.length; i++) {
                let id = list[i].id;
                if (id >= 1 && ids.indexOf(id) === -1) ids.push(id);
            }
            let focusedId = Hyprland.focusedMonitor?.activeWorkspace?.id;
            if (focusedId >= 1 && ids.indexOf(focusedId) === -1) ids.push(focusedId);
            ids.sort(function (a, b) { return a - b; });
            return ids;
        }

        Repeater {
            model: parent.visibleWorkspaces

            Rectangle {
                required property int modelData
                property int wsId: modelData
                property bool isActive: Hyprland.focusedMonitor?.activeWorkspace?.id === wsId

                implicitWidth: isActive ? 32 : 24
                width: implicitWidth
                height: 22
                radius: 6

                color: isActive
                       ? root.cAccent
                       : Qt.rgba(root.cAccent.r, root.cAccent.g, root.cAccent.b, 0.22)
                border.color: isActive
                              ? "transparent"
                              : Qt.rgba(root.cAccent.r, root.cAccent.g, root.cAccent.b, 0.45)
                border.width: 1

                Behavior on implicitWidth {
                    NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
                }
                Behavior on color {
                    ColorAnimation { duration: 150 }
                }

                Text {
                    anchors.centerIn: parent
                    text: parent.wsId
                    color: parent.isActive ? root.cBg : root.cFg
                    font.family: "JetBrains Mono"
                    font.pixelSize: 12
                    font.bold: parent.isActive
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Hyprland.dispatch("workspace " + parent.wsId)
                }
            }
        }
    }

    // --- Search input, in place of the workspaces ---
    Row {
        spacing: 10
        visible: root.searchOpen

        opacity: root.searchOpen ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

        Item {
            width: 22
            height: 22
            anchors.verticalCenter: parent.verticalCenter

            IconImage {
                id: appIcon
                anchors.centerIn: parent
                implicitSize: 22
                width: 22
                height: 22
                mipmap: true
                visible: root.bestMatch !== null && root.bestMatch.icon !== ""
                source: (root.bestMatch && root.bestMatch.icon !== "")
                        ? Quickshell.iconPath(root.bestMatch.icon) : ""
            }

            Text {
                anchors.centerIn: parent
                visible: !appIcon.visible
                text: "󰍉"
                color: root.cAccent
                font.family: "JetBrains Mono"
                font.pixelSize: 15
            }
        }

        Item {
            anchors.verticalCenter: parent.verticalCenter
            width: 300
            height: 22

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                visible: input.text === ""
                text: "Search apps…"
                color: Qt.rgba(root.cFg.r, root.cFg.g, root.cFg.b, 0.45)
                font.family: "JetBrains Mono"
                font.pixelSize: 13
            }

            TextInput {
                id: input
                anchors.fill: parent
                clip: true

                color: root.cFg
                font.family: "JetBrains Mono"
                font.pixelSize: 13
                verticalAlignment: TextInput.AlignVCenter

                selectionColor: Qt.rgba(root.cAccent.r, root.cAccent.g, root.cAccent.b, 0.45)
                selectedTextColor: root.cFg

                onTextChanged: root.query = text
                onAccepted: root.launchBest()
                Keys.onEscapePressed: root.closeSearch()
            }
        }
    }
}
