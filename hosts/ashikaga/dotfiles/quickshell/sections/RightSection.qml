import QtQuick
import Quickshell.Services.UPower
import ".."

Row {
    id: root

    required property date date
    required property string slotCommand
    property bool active: false
    property bool showDate: false
    readonly property UPowerDevice battery: UPower.displayDevice
    signal toggleRequested

    height: Theme.barHeight

    Text {
        visible: root.battery.ready && root.battery.isPresent && root.battery.isLaptopBattery
        height: root.height
        leftPadding: Theme.spaceMd
        rightPadding: Theme.spaceMd
        verticalAlignment: Text.AlignVCenter
        text: "bat " + Math.round(root.battery.percentage * 100) + "%"
            + (root.battery.state === UPowerDeviceState.Charging ? "+" : "")
        color: UPower.onBattery && root.battery.percentage <= 0.20 ? Theme.cAccent : Theme.cTextMuted
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSm
    }

    Text {
        visible: root.showDate
        height: root.height
        leftPadding: Theme.spaceMd
        rightPadding: Theme.spaceMd
        verticalAlignment: Text.AlignVCenter
        text: Qt.formatDateTime(root.date, "ddd dd MMM").toLowerCase()
        color: Theme.cTextMuted
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSm
    }

    Rectangle {
        width: timeLabel.implicitWidth + 2 * Theme.spaceMd
        height: root.height
        color: Theme.alpha(Theme.cFg, clockMouse.containsMouse ? 0.16 : 0.10)

        Text {
            id: timeLabel
            anchors.centerIn: parent
            text: Qt.formatDateTime(root.date, "HH:mm")
            color: Theme.cAccent
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeBase
            font.bold: true
        }

        MouseArea {
            id: clockMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.showDate = !root.showDate
        }
    }

    Rectangle {
        width: slotLabel.implicitWidth + 2 * Theme.spaceMd
        height: root.height
        color: slotMouse.containsMouse || root.active ? Theme.alpha(Theme.cFg, 0.08) : "transparent"

        Text {
            id: slotLabel
            anchors.centerIn: parent
            text: ":" + root.slotCommand
            color: root.active ? Theme.cAccent : slotMouse.containsMouse ? Theme.cFg : Theme.cTextMuted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSm
        }

        MouseArea {
            id: slotMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggleRequested()
        }
    }
}
