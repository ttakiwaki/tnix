import Quickshell
import QtQuick
import ".."
import "../services"

FocusScope {
    id: root

    required property bool active
    required property UiState ui

    property int selectedIndex: 0
    property bool confirming: false
    readonly property int rowHeight: 27
    readonly property int sessionActionsStart: 3
    readonly property int sectionGap: 9
    readonly property string swayLocker: (Quickshell.env("XDG_CONFIG_HOME") || Theme.home + "/.config") + "/sway/lock.py"
    readonly property var actions: [
        { label: "Lock", cmd: ["python3", root.swayLocker] },
        { label: "Suspend", cmd: ["systemctl", "suspend"] },
        { label: "Hibernate", cmd: ["systemctl", "hibernate"] },
        { label: "Log out", cmd: ["swaymsg", "exit"] },
        { label: "Reboot", cmd: ["systemctl", "reboot"] },
        { label: "Shut down", cmd: ["systemctl", "poweroff"] }
    ]

    implicitHeight: header.height + actions.length * rowHeight + sectionGap + footer.height
    visible: active
    focus: active

    function moveSelection(delta) {
        confirming = false;
        selectedIndex = (selectedIndex + delta + actions.length) % actions.length;
    }

    function choose(index) {
        selectedIndex = index;
        if (index >= sessionActionsStart) confirming = true;
        else execute();
    }

    function execute() {
        root.ui.closePower();
        Quickshell.execDetached(root.actions[root.selectedIndex].cmd);
    }

    onActiveChanged: {
        if (!active) return;
        selectedIndex = 0;
        confirming = false;
        Qt.callLater(() => {
            if (root.active) root.forceActiveFocus();
        });
    }

    Keys.onEscapePressed: {
        if (root.confirming) root.confirming = false;
        else root.ui.closePower();
    }
    Keys.onPressed: event => {
        switch (event.key) {
        case Qt.Key_Down:
        case Qt.Key_Right:
        case Qt.Key_J:
        case Qt.Key_L:
            root.moveSelection(1);
            break;
        case Qt.Key_Up:
        case Qt.Key_Left:
        case Qt.Key_H:
        case Qt.Key_K:
            root.moveSelection(-1);
            break;
        case Qt.Key_Home:
            root.confirming = false;
            root.selectedIndex = 0;
            break;
        case Qt.Key_End:
            root.confirming = false;
            root.selectedIndex = root.actions.length - 1;
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            if (!event.isAutoRepeat) {
                if (root.confirming) root.execute();
                else root.choose(root.selectedIndex);
            }
            break;
        default:
            return;
        }
        event.accepted = true;
    }

    Text {
        id: header
        width: parent.width
        height: 34
        leftPadding: Theme.spaceMd
        verticalAlignment: Text.AlignVCenter
        text: ":pwr"
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeBase
        font.bold: true
        color: Theme.cAccent
    }

    ListView {
        id: list
        anchors {
            top: header.bottom
            bottom: footer.top
            left: parent.left
            right: parent.right
        }
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        keyNavigationEnabled: false
        model: root.actions
        currentIndex: root.selectedIndex

        delegate: Item {
            id: row
            required property int index
            required property var modelData
            readonly property bool selected: ListView.isCurrentItem
            readonly property bool startsSection: index === root.sessionActionsStart

            width: list.width
            height: root.rowHeight + (startsSection ? root.sectionGap : 0)

            Rectangle {
                visible: row.startsSection
                x: Theme.spaceMd
                y: Math.floor(root.sectionGap / 2)
                width: parent.width - 2 * x
                height: 1
                color: Theme.cHairline
            }

            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: root.rowHeight
                color: row.selected ? Theme.cAccent : mouse.containsMouse ? Theme.alpha(Theme.cFg, 0.08) : "transparent"

                Text {
                    anchors.fill: parent
                    leftPadding: Theme.spaceMd
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                    text: row.modelData.label
                    color: row.selected ? Theme.cBg : Theme.cFg
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeBase
                }

                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.choose(row.index)
                }
            }
        }
    }

    Item {
        id: footer
        anchors.bottom: parent.bottom
        width: parent.width
        height: 30

        Text {
            anchors.left: parent.left
            anchors.leftMargin: Theme.spaceMd
            anchors.verticalCenter: parent.verticalCenter
            text: root.confirming ? root.actions[root.selectedIndex].label + "?" : "↑↓ move   ↵ run   esc"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSm
            color: root.confirming ? Theme.cAccent : Theme.cTextMuted
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: Theme.spaceMd
            anchors.verticalCenter: parent.verticalCenter
            visible: root.confirming
            spacing: Theme.spaceSm

            Text {
                text: "[yes]"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSm
                color: Theme.cFg
                TapHandler { onTapped: root.execute() }
            }

            Text {
                text: "[no]"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSm
                color: Theme.cTextMuted
                TapHandler { onTapped: root.confirming = false }
            }
        }
    }
}
