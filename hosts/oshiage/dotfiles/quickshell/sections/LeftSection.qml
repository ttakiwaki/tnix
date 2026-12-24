import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick
import ".."
import "../services"

// --- LEFT: minimal workspace numbers, swapped for a search prompt while launching ---
Row {
    id: root

    property string screenName: ""
    required property bool searchOpen
    required property Launcher launcher
    signal closeRequested

    readonly property var bestMatch: root.launcher.bestMatch
    readonly property string query: root.launcher.query

    spacing: Theme.spaceSm

    onSearchOpenChanged: {
        if (root.searchOpen) {
            input.text = "";
            root.launcher.reset();
            Qt.callLater(function () {
                if (root.searchOpen) input.forceActiveFocus();
            });
        }
    }

    // --- Workspaces (hidden while searching) ---
    Row {
        spacing: Theme.spaceSm
        visible: !root.searchOpen

        // Workspaces that contain windows, plus the focused workspace even when
        // empty (so the active marker is always visible). E.g. windows only on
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

            Item {
                id: wsItem
                required property int modelData
                property int wsId: modelData
                property bool active: Hyprland.focusedMonitor?.activeWorkspace?.id === wsId
                property bool hovered: wsHover.hovered

                width: 16
                height: 24

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: -2
                    text: wsItem.wsId
                    color: wsItem.active
                           ? Theme.cAccent
                           : (wsItem.hovered ? Theme.cFg : Theme.cTextMuted)
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeLg
                    font.bold: wsItem.active

                    Behavior on color { ColorAnimation { duration: Theme.motionFast } }
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    width: wsItem.active ? 12 : 6
                    height: 2
                    radius: Theme.radiusHairline
                    color: Theme.cAccent
                    opacity: wsItem.active ? 1.0 : 0.0

                    Behavior on opacity { NumberAnimation { duration: Theme.motionBase } }
                    Behavior on width { NumberAnimation { duration: Theme.motionBase; easing.type: Easing.OutCubic } }
                }

                HoverHandler {
                    id: wsHover
                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    onTapped: Hyprland.dispatch("workspace " + wsItem.wsId)
                }
            }
        }
    }

    // --- Search prompt, in place of the workspaces ---
    Row {
        spacing: 5
        visible: root.searchOpen

        opacity: root.searchOpen ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: Theme.motionFast; easing.type: Easing.OutCubic } }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "["
            color: Theme.cAccent
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeLg
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: ">"
            color: Theme.cAccent
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeLg
            font.bold: true
        }

        Item {
            width: 18
            height: 22
            anchors.verticalCenter: parent.verticalCenter

            IconImage {
                id: appIcon
                anchors.centerIn: parent
                implicitSize: 18
                width: 18
                height: 18
                mipmap: true
                visible: root.bestMatch !== null && !!root.bestMatch.icon
                source: (root.bestMatch && root.bestMatch.icon)
                        ? Quickshell.iconPath(root.bestMatch.icon) : ""
            }

            Text {
                anchors.centerIn: parent
                visible: !appIcon.visible
                text: "󰍉"
                color: Theme.cAccent
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeLg
            }
        }

        Item {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(420, Math.max(placeholderText.implicitWidth,
                                              input.contentWidth + ghostText.implicitWidth) + 12)
            height: 22
            clip: true

            Text {
                id: placeholderText
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                visible: input.text === ""
                text: "search apps…"
                color: Theme.cTextDim
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeLg
            }

            // Ghost completion for prefix matches (e.g. "fir" + dim "efox").
            Text {
                id: ghostText
                x: input.contentWidth
                anchors.verticalCenter: parent.verticalCenter
                visible: text.length > 0
                text: root.launcher.completionSuffix
                color: Theme.cAccentGhost
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeLg
            }

            TextInput {
                id: input
                anchors.fill: parent
                clip: true

                color: Theme.cFg
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeLg
                verticalAlignment: TextInput.AlignVCenter

                selectionColor: Theme.alpha(Theme.cAccent, 0.45)
                selectedTextColor: Theme.cBg
                cursorDelegate: Rectangle {
                    width: 2
                    color: Theme.cAccent
                }

                onTextChanged: root.launcher.query = text
                onAccepted: {
                    root.launcher.launchBest();
                    root.closeRequested();
                }
                Keys.onEscapePressed: root.closeRequested()
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "]"
            color: Theme.cAccent
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeLg
        }
    }
}
