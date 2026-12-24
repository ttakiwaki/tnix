import Quickshell
import QtQuick
import ".."

// --- RIGHT: bare power glyph ---
Item {
    id: root

    width: 28
    height: 24

    Text {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: -2
        text: "󰐥"
        color: powerHover.hovered ? Theme.cFg : Theme.cAccent
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeXl

        Behavior on color { ColorAnimation { duration: Theme.motionFast } }
    }

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        width: 12
        height: 2
        radius: Theme.radiusHairline
        color: Theme.cAccent
    }

    HoverHandler {
        id: powerHover
        cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
        onTapped: {
            Quickshell.execDetached([
                "kitty",
                "--class", "powermenu",
                "--title", "Power Menu",
                "-e", Theme.powerScript
            ])
        }
    }
}
