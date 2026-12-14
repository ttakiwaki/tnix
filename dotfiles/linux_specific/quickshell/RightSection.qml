import Quickshell
import QtQuick

// --- RIGHT: Package Updates Pill + Power Button ---
Row {
    id: root

    property color cBg
    property color cFg
    property color cAccent
    property int updateCount: 0
    property bool checkingUpdates: false

    signal refreshRequested
    signal upgradeRequested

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
                    root.refreshRequested();
                } else {
                    // Left-click launches the interactive updater
                    root.upgradeRequested();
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
