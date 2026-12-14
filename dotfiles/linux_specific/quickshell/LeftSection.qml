import Quickshell.Hyprland
import QtQuick

// --- LEFT: Hyprland Workspaces (only occupied ones, plus the focused one) ---
Row {
    id: root

    property color cBg
    property color cFg
    property color cAccent

    spacing: 6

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
        model: root.visibleWorkspaces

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
