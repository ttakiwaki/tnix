import Quickshell
import QtQuick
import ".."
import "../services"

// --- RIGHT: Package Updates + Power Button ---
Row {
    id: root

    required property Updates updates

    spacing: 6

    // Package Upgrade Counter
    Rectangle {
        id: updateBtn
        implicitWidth: updateRow.implicitWidth + 14
        width: implicitWidth
        height: 22
        radius: 6
        color: updateMouse.containsMouse
               ? Theme.cAccent
               : (root.updates.updateCount > 0
                  ? Theme.alpha(Theme.cAccent, 0.22)
                  : Theme.alpha(Theme.cFg, 0.08))
        border.color: updateMouse.containsMouse
                      ? Theme.cAccent
                      : (root.updates.updateCount > 0
                         ? Theme.alpha(Theme.cAccent, 0.45)
                         : Theme.alpha(Theme.cFg, 0.15))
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
                text: root.updates.checkingUpdates ? "󰑐" : "󰏔"
                color: updateMouse.containsMouse ? Theme.cBg : (root.updates.updateCount > 0 ? Theme.cAccent : Theme.cFg)
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.updates.updateCount
                color: updateMouse.containsMouse ? Theme.cBg : Theme.cFg
                font.family: Theme.fontFamily
                font.pixelSize: 11
                font.bold: root.updates.updateCount > 0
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
                    root.updates.refresh();
                } else {
                    // Left-click launches the interactive updater
                    root.updates.upgrade();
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
               ? Theme.cAccent
               : Theme.alpha(Theme.cAccent, 0.15)
        border.color: powerMouse.containsMouse
                      ? Theme.cAccent
                      : Theme.alpha(Theme.cAccent, 0.35)
        border.width: 1

        Behavior on color { ColorAnimation { duration: 150 } }
        Behavior on border.color { ColorAnimation { duration: 150 } }

        Text {
            anchors.centerIn: parent
            text: "󰐥"
            color: powerMouse.containsMouse ? Theme.cBg : Theme.cFg
            font.family: Theme.fontFamily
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
                    "-e", Theme.powerScript
                ])
            }
        }
    }
}
