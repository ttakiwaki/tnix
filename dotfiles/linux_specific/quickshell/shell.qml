import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

ShellRoot {
    id: root

    // Live-reload pywal colors from /home/taki/.cache/wal/colors
    FileView {
        id: walFile
        path: "/home/taki/.cache/wal/colors"
        watchChanges: true
        onFileChanged: reload()
    }

    property var walColors: {
        let raw = walFile.text();
        if (!raw) return [];
        return raw.trim().split("\n");
    }

    // Mapped pywal palette + gradient stops with safe fallbacks
    property color cBg:     walColors.length > 0 ? walColors[0] : "#121212"
    property color cFg:     walColors.length > 7 ? walColors[7] : "#FFFFFF"
    property color cAccent: walColors.length > 4 ? walColors[4] : "#FFFFFF"
    property color cGrad1:  walColors.length > 2 ? walColors[2] : "#89b4fa"
    property color cGrad2:  walColors.length > 4 ? walColors[4] : "#cba6f7"
    property color cGrad3:  walColors.length > 6 ? walColors[6] : "#f5c2e7"

    // --- Package Update Counter State & Processes ---
    property int updateCount: 0
    property bool checkingUpdates: false

    Process {
        id: updateCheckProc
        running: true
        onRunningChanged: root.checkingUpdates = running
        command: [
            "sh", "-c",
            "p=$(checkupdates 2>/dev/null | wc -l); y=$(yay -Qua 2>/dev/null | wc -l); f=$(flatpak remote-ls --updates 2>/dev/null | wc -l); echo $((p + y + f))"
        ]
        stdout: SplitParser {
            onRead: data => {
                let n = parseInt(data.trim());
                if (!isNaN(n)) root.updateCount = n;
            }
        }
    }

    // Recheck available updates every 30 minutes
    Timer {
        interval: 1800000
        running: true
        repeat: true
        onTriggered: updateCheckProc.running = true
    }

    // Runs interactive updates in a kitty popup and refreshes the badge when finished
    Process {
        id: runUpdateProc
        command: [
            "kitty",
            "--class", "sysupdate",
            "--title", "System Upgrade",
            "-e", "sh", "-c",
            "echo ':: Updating Pacman...'; sudo pacman -Syu; echo ''; echo ':: Updating AUR (yay)...'; yay -Sua; echo ''; echo ':: Updating Flatpak...'; flatpak update; echo ''; read -n 1 -s -r -p 'Updates complete! Press any key to close...'"
        ]
        onRunningChanged: {
            if (!running) {
                updateCheckProc.running = true
            }
        }
    }

    // --- Clipboard history (toggled via `qs ipc call clipboard toggle`) ---
    property bool clipboardOpen: false

    IpcHandler {
        target: "clipboard"
        function toggle() { root.clipboardOpen = !root.clipboardOpen; }
        function open() { root.clipboardOpen = true; }
        function close() { root.clipboardOpen = false; }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: bar
            property var modelData
            property bool launcherSearchOpen: false
            screen: modelData

            anchors {
                top: true
                left: true
                right: true
            }

            exclusiveZone: 40
            implicitHeight: 40
            color: "transparent"

            // Launcher and clipboard history are mutually exclusive
            onLauncherSearchOpenChanged: {
                if (launcherSearchOpen) root.clipboardOpen = false;
            }

            Connections {
                target: root
                function onClipboardOpenChanged() {
                    if (root.clipboardOpen && bar.launcherSearchOpen)
                        bar.launcherSearchOpen = false;
                }
            }

            // Grab keyboard focus only while the in-bar search is open
            WlrLayershell.keyboardFocus: launcherSearchOpen
                                         ? WlrKeyboardFocus.Exclusive
                                         : WlrKeyboardFocus.None

            // Translucent Pywal Bar
            Rectangle {
                id: barBg
                anchors {
                    fill: parent
                    topMargin: 6
                    leftMargin: 10
                    rightMargin: 10
                }
                color: Qt.rgba(root.cBg.r, root.cBg.g, root.cBg.b, 0.75)
                radius: 10
                border.color: Qt.rgba(root.cAccent.r, root.cAccent.g, root.cAccent.b, 0.3)
                border.width: 1

                Behavior on color { ColorAnimation { duration: 250 } }
                Behavior on border.color { ColorAnimation { duration: 250 } }

                LeftSection {
                    anchors {
                        left: parent.left
                        leftMargin: 10
                        verticalCenter: parent.verticalCenter
                    }

                    screenName: modelData.name
                    searchOpen: bar.launcherSearchOpen
                    onSearchToggled: function (value) { bar.launcherSearchOpen = value; }
                    cBg: root.cBg
                    cFg: root.cFg
                    cAccent: root.cAccent
                }

                CenterSection {
                    anchors.fill: parent
                    rightWidth: rightSection.width

                    cFg: root.cFg
                    cAccent: root.cAccent
                    cGrad1: root.cGrad1
                    cGrad2: root.cGrad2
                    cGrad3: root.cGrad3
                }

                RightSection {
                    id: rightSection

                    anchors {
                        right: parent.right
                        rightMargin: 10
                        verticalCenter: parent.verticalCenter
                    }

                    cBg: root.cBg
                    cFg: root.cFg
                    cAccent: root.cAccent
                    updateCount: root.updateCount
                    checkingUpdates: root.checkingUpdates

                    onRefreshRequested: updateCheckProc.running = true
                    onUpgradeRequested: runUpdateProc.running = true
                }
            }
        }
    }

    // --- Clipboard history dropdown (one per screen, shown on the focused one) ---
    Variants {
        model: Quickshell.screens

        ClipboardPanel {
            open: root.clipboardOpen
            cBg: root.cBg
            cFg: root.cFg
            cAccent: root.cAccent
            cGrad1: root.cGrad1
            cGrad2: root.cGrad2
            cGrad3: root.cGrad3

            onCloseRequested: root.clipboardOpen = false
        }
    }
}
