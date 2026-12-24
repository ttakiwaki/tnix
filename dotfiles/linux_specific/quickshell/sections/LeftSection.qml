import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import QtQuick
import ".."
import "../services"

// --- LEFT: Hyprland Workspaces, swapped for a search input while launching ---
Row {
    id: root

    property string screenName: ""
    required property bool searchOpen
    required property Launcher launcher
    signal closeRequested

    readonly property var bestMatch: root.launcher.bestMatch
    readonly property string query: root.launcher.query

    spacing: 6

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
                       ? Theme.cAccent
                       : Theme.alpha(Theme.cAccent, 0.22)
                border.color: isActive
                              ? "transparent"
                              : Theme.alpha(Theme.cAccent, 0.45)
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
                    color: parent.isActive ? Theme.cBg : Theme.cFg
                    font.family: Theme.fontFamily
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
                color: Theme.alpha(Theme.cFg, 0.45)
                font.family: Theme.fontFamily
                font.pixelSize: 13
            }

            TextInput {
                id: input
                anchors.fill: parent
                clip: true

                color: Theme.cFg
                font.family: Theme.fontFamily
                font.pixelSize: 13
                verticalAlignment: TextInput.AlignVCenter

                selectionColor: Theme.alpha(Theme.cAccent, 0.45)
                selectedTextColor: Theme.cFg

                onTextChanged: root.launcher.query = text
                onAccepted: {
                    root.launcher.launchBest();
                    root.closeRequested();
                }
                Keys.onEscapePressed: root.closeRequested()
            }
        }
    }
}
