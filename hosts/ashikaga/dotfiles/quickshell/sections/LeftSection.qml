import Quickshell.I3
import QtQuick
import ".."
import "../services"

Item {
    id: root

    required property string screenName
    required property real maximumWidth
    required property bool searchOpen
    required property bool slotCommandMatch
    required property Launcher launcher
    signal closeRequested
    signal submitted(string query)

    readonly property var workspaces: I3.workspaces.values
        .filter(workspace => workspace.monitor?.name === root.screenName)
        .sort((a, b) => a.number - b.number || a.name.localeCompare(b.name))

    width: Math.min(maximumWidth, searchOpen ? 340 : workspaceRow.width)
    height: Theme.barHeight

    onSearchOpenChanged: {
        if (root.searchOpen) {
            input.text = "";
            root.launcher.reset();
            Qt.callLater(function () {
                if (root.searchOpen) input.forceActiveFocus();
            });
        }
    }

    Flickable {
        id: workspaceStrip
        anchors.fill: parent
        visible: !root.searchOpen
        clip: true
        contentWidth: workspaceRow.width
        contentHeight: height
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentWidth > width

        Row {
            id: workspaceRow
            height: workspaceStrip.height
            spacing: Theme.spaceXs

            Repeater {
                model: root.workspaces

                Rectangle {
                    id: cell

                    required property I3Workspace modelData
                    readonly property bool active: modelData.active
                    readonly property bool urgent: modelData.urgent
                    readonly property string workspaceLabel: modelData.name === String(modelData.number)
                        ? modelData.name.padStart(2, "0") : modelData.name

                    width: Math.min(132, Math.max(34, label.implicitWidth + 12))
                    height: workspaceRow.height
                    color: active ? Theme.cAccent : "transparent"

                    Text {
                        id: label
                        anchors.fill: parent
                        anchors.leftMargin: 5
                        anchors.rightMargin: 5
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: cell.workspaceLabel
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: cell.active ? Theme.cBg : cell.urgent ? Theme.cUrgent
                            : mouse.containsMouse ? Theme.cFg : Theme.cTextMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeBase
                        font.bold: cell.active || cell.urgent
                    }

                    MouseArea {
                        id: mouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: cell.modelData.activate()
                    }
                }
            }
        }
    }

    Item {
        anchors.fill: parent
        visible: root.searchOpen

        Text {
            id: prompt
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: ":"
            color: Theme.cAccent
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeBase
            font.bold: true
        }

        Item {
            anchors {
                left: prompt.right
                leftMargin: Theme.spaceSm
                top: parent.top
                bottom: parent.bottom
                right: parent.right
                rightMargin: Theme.spaceSm
            }
            clip: true

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                visible: input.text === ""
                text: "search apps"
                color: Theme.cTextDim
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeBase
            }

            // Ghost completion for prefix matches (e.g. "fir" + dim "efox").
            Text {
                x: input.contentWidth
                anchors.verticalCenter: parent.verticalCenter
                visible: !root.slotCommandMatch && input.contentWidth < input.width
                text: root.launcher.completionSuffix
                textFormat: Text.PlainText
                color: Theme.cAccentGhost
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeBase
            }

            TextInput {
                id: input
                anchors.fill: parent
                clip: true

                color: Theme.cFg
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeBase
                verticalAlignment: TextInput.AlignVCenter

                selectionColor: Theme.alpha(Theme.cAccent, 0.45)
                selectedTextColor: Theme.cBg
                cursorDelegate: Rectangle {
                    width: 1
                    color: Theme.cAccent
                }

                onTextChanged: root.launcher.query = text
                onAccepted: root.submitted(text)
                Keys.onEscapePressed: root.closeRequested()
            }
        }
    }
}
