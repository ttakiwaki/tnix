import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import QtQuick
import QtQuick.Layouts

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

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: bar
            property var modelData
            screen: modelData

            anchors {
                top: true
                left: true
                right: true
            }

            exclusiveZone: 40
            implicitHeight: 40
            color: "transparent"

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

                // --- LEFT: Fixed & Clean Hyprland Workspaces (1 - 5) ---
                Row {
                    anchors {
                        left: parent.left
                        leftMargin: 10
                        verticalCenter: parent.verticalCenter
                    }
                    spacing: 6

                    Repeater {
                        model: 5

                        Rectangle {
                            required property int index
                            property int wsId: index + 1
                            property bool isActive: Hyprland.focusedMonitor?.activeWorkspace?.id === wsId

                            property bool isOccupied: {
                                let list = Hyprland.workspaces.values;
                                for (let i = 0; i < list.length; i++) {
                                    if (list[i].id === wsId) return true;
                                }
                                return false;
                            }

                            implicitWidth: isActive ? 32 : 24
                            width: implicitWidth
                            height: 22
                            radius: 6

                            color: isActive
                                   ? root.cAccent
                                   : (isOccupied ? Qt.rgba(root.cAccent.r, root.cAccent.g, root.cAccent.b, 0.22) : "transparent")
                            border.color: isActive
                                          ? "transparent"
                                          : (isOccupied
                                             ? Qt.rgba(root.cAccent.r, root.cAccent.g, root.cAccent.b, 0.45)
                                             : Qt.rgba(root.cFg.r, root.cFg.g, root.cFg.b, 0.15))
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
                                color: parent.isActive
                                       ? root.cBg
                                       : (parent.isOccupied ? root.cFg : Qt.rgba(root.cFg.r, root.cFg.g, root.cFg.b, 0.45))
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

                // --- CENTER (When Playing): [Gradient Cava] [Marquee Title] [Gradient Cava] ---
                Row {
                    id: mediaSection
                    anchors.centerIn: parent
                    spacing: 10

                    property MprisPlayer activePlayer: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null
                    property bool isPlaying: activePlayer !== null && activePlayer.playbackState === MprisPlaybackState.Playing
                    property var cavaValues: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
                    property string fullTrackText: {
                        if (!activePlayer) return "";
                        let artist = activePlayer.trackArtist ? activePlayer.trackArtist + " — " : "";
                        return artist + activePlayer.trackTitle;
                    }

                    property bool showMedia: isPlaying && activePlayer.trackTitle !== ""

                    opacity: showMedia ? 1.0 : 0.0
                    visible: opacity > 0

                    Behavior on opacity {
                        NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
                    }

                    Process {
                        id: cavaProc
                        running: mediaSection.showMedia
                        command: [
                            "sh", "-c",
                            "printf '[general]\\nbars = 12\\nframerate = 60\\n[output]\\nmethod = raw\\nraw_target = /dev/stdout\\ndata_format = ascii\\nascii_max_range = 16\\n' | cava -p /dev/stdin"
                        ]
                        stdout: SplitParser {
                            onRead: data => {
                                let parts = data.trim().split(";");
                                let vals = [];
                                for (let i = 0; i < 12; i++) {
                                    let v = parseInt(parts[i]);
                                    vals.push(isNaN(v) ? 0 : v);
                                }
                                mediaSection.cavaValues = vals;
                            }
                        }
                    }

                    // Left Cava (Bars 0 to 5, mirrored + Pywal Vertical Gradient)
                    Row {
                        spacing: 2
                        anchors.verticalCenter: parent.verticalCenter

                        Repeater {
                            model: 6

                            Rectangle {
                                required property int index
                                width: 3
                                height: {
                                    if (!mediaSection.isPlaying) return 2;
                                    let val = mediaSection.cavaValues[5 - index] ?? 0;
                                    return Math.max(2, val);
                                }
                                radius: 1.5
                                anchors.verticalCenter: parent.verticalCenter

                                gradient: Gradient {
                                    GradientStop { position: 0.0; color: root.cGrad3 }
                                    GradientStop { position: 0.5; color: root.cGrad2 }
                                    GradientStop { position: 1.0; color: root.cGrad1 }
                                }

                                Behavior on height {
                                    NumberAnimation { duration: 50 }
                                }
                            }
                        }
                    }

                    // Clickable Marquee Track Title
                    Item {
                        id: marqueeContainer
                        property real maxWidth: 200
                        property bool overflow: measureText.implicitWidth > maxWidth

                        width: overflow ? maxWidth : measureText.implicitWidth
                        height: 22
                        clip: true
                        anchors.verticalCenter: parent.verticalCenter

                        Text {
                            id: measureText
                            visible: false
                            text: mediaSection.fullTrackText
                            font.family: "JetBrains Mono"
                            font.pixelSize: 12
                        }

                        Text {
                            id: scrollingText
                            anchors.verticalCenter: parent.verticalCenter
                            text: marqueeContainer.overflow
                                  ? mediaSection.fullTrackText + "   •   " + mediaSection.fullTrackText
                                  : mediaSection.fullTrackText
                            color: mediaSection.isPlaying ? root.cFg : Qt.rgba(root.cFg.r, root.cFg.g, root.cFg.b, 0.5)
                            font.family: "JetBrains Mono"
                            font.pixelSize: 12
                            x: 0

                            onTextChanged: {
                                x = 0;
                                if (marqueeContainer.overflow) {
                                    marqueeAnim.restart();
                                }
                            }

                            NumberAnimation on x {
                                id: marqueeAnim
                                from: 0
                                to: -(measureText.implicitWidth + measureSpacer.implicitWidth)
                                duration: Math.max(4000, (measureText.implicitWidth + measureSpacer.implicitWidth) * 28)
                                loops: Animation.Infinite
                                running: marqueeContainer.overflow && mediaSection.showMedia
                            }
                        }

                        Text {
                            id: measureSpacer
                            visible: false
                            text: "   •   "
                            font.family: "JetBrains Mono"
                            font.pixelSize: 12
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (mediaSection.activePlayer) {
                                    mediaSection.activePlayer.togglePlaying();
                                }
                            }
                        }
                    }

                    // Right Cava (Bars 0 to 5 + Pywal Vertical Gradient)
                    Row {
                        spacing: 2
                        anchors.verticalCenter: parent.verticalCenter

                        Repeater {
                            model: 6

                            Rectangle {
                                required property int index
                                width: 3
                                height: {
                                    if (!mediaSection.isPlaying) return 2;
                                    let val = mediaSection.cavaValues[index] ?? 0;
                                    return Math.max(2, val);
                                }
                                radius: 1.5
                                anchors.verticalCenter: parent.verticalCenter

                                gradient: Gradient {
                                    GradientStop { position: 0.0; color: root.cGrad3 }
                                    GradientStop { position: 0.5; color: root.cGrad2 }
                                    GradientStop { position: 1.0; color: root.cGrad1 }
                                }

                                Behavior on height {
                                    NumberAnimation { duration: 50 }
                                }
                            }
                        }
                    }
                }

                // --- DYNAMIC CLOCK: Centered when idle, slides left of rightControls when music plays ---
                Row {
                    id: clockSection
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    // Automatically accounts for the exact width of the Updates + Power buttons
                    x: mediaSection.showMedia
                       ? (parent.width - width - rightControls.width - 22)
                       : (parent.width - width) / 2

                    Behavior on x {
                        NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
                    }

                    SystemClock {
                        id: clock
                        precision: SystemClock.Seconds
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "󰃭  " + Qt.formatDateTime(clock.date, "ddd, MMM dd")
                        color: root.cAccent
                        font.family: "JetBrains Mono"
                        font.pixelSize: 12
                        font.bold: true
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "|"
                        color: Qt.rgba(root.cFg.r, root.cFg.g, root.cFg.b, 0.25)
                        font.family: "JetBrains Mono"
                        font.pixelSize: 12
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "󰥔  " + Qt.formatDateTime(clock.date, "hh:mm:ss AP")
                        color: root.cFg
                        font.family: "JetBrains Mono"
                        font.pixelSize: 12
                        font.bold: true
                    }
                }

                // --- RIGHT: Package Updates Pill + Power Button ---
                Row {
                    id: rightControls
                    anchors {
                        right: parent.right
                        rightMargin: 10
                        verticalCenter: parent.verticalCenter
                    }
                    spacing: 6

                    // Package Upgrade Counter Pill
                    Rectangle {
                        id: updateBtn
                        implicitWidth: updateRow.implicitWidth + 14
                        width: implicitWidth
                        height: 22
                        radius: 6
                        color: updateMouse.containsMouse
                               ? root.cAccent
                               : (root.updateCount > 0
                                  ? Qt.rgba(root.cAccent.r, root.cAccent.g, root.cAccent.b, 0.22)
                                  : Qt.rgba(root.cFg.r, root.cFg.g, root.cFg.b, 0.08))
                        border.color: updateMouse.containsMouse
                                      ? root.cAccent
                                      : (root.updateCount > 0
                                         ? Qt.rgba(root.cAccent.r, root.cAccent.g, root.cAccent.b, 0.45)
                                         : Qt.rgba(root.cFg.r, root.cFg.g, root.cFg.b, 0.15))
                        border.width: 1

                        Behavior on color { ColorAnimation { duration: 150 } }
                        Behavior on border.color { ColorAnimation { duration: 150 } }
                        Behavior on implicitWidth { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

                        Row {
                            id: updateRow
                            anchors.centerIn: parent
                            spacing: 5

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.checkingUpdates ? "󰑐" : "󰏔"
                                color: updateMouse.containsMouse ? root.cBg : (root.updateCount > 0 ? root.cAccent : root.cFg)
                                font.family: "JetBrains Mono"
                                font.pixelSize: 12
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.updateCount
                                color: updateMouse.containsMouse ? root.cBg : root.cFg
                                font.family: "JetBrains Mono"
                                font.pixelSize: 11
                                font.bold: root.updateCount > 0
                            }
                        }

                        MouseArea {
                            id: updateMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            onClicked: mouse => {
                                if (mouse.button === Qt.RightButton) {
                                    // Right-click manually refreshes the count
                                    updateCheckProc.running = true;
                                } else {
                                    // Left-click launches the interactive updater
                                    runUpdateProc.running = true;
                                }
                            }
                        }
                    }

                    // Power Button
                    Rectangle {
                        id: powerBtn
                        width: 24
                        height: 22
                        radius: 6
                        color: powerMouse.containsMouse
                               ? root.cAccent
                               : Qt.rgba(root.cAccent.r, root.cAccent.g, root.cAccent.b, 0.15)
                        border.color: powerMouse.containsMouse
                                      ? root.cAccent
                                      : Qt.rgba(root.cAccent.r, root.cAccent.g, root.cAccent.b, 0.35)
                        border.width: 1

                        Behavior on color { ColorAnimation { duration: 150 } }
                        Behavior on border.color { ColorAnimation { duration: 150 } }

                        Text {
                            anchors.centerIn: parent
                            text: "󰐥"
                            color: powerMouse.containsMouse ? root.cBg : root.cFg
                            font.family: "JetBrains Mono"
                            font.pixelSize: 13
                        }

                        MouseArea {
                            id: powerMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                Quickshell.execDetached([
                                    "kitty",
                                    "--class", "powermenu",
                                    "--title", "Power Menu",
                                    "-e", "/home/taki/.config/quickshell/power"
                                ])
                            }
                        }
                    }
                }
            }
        }
    }
}
