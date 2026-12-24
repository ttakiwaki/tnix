import Quickshell
import Quickshell.Wayland
import QtQuick
import ".."
import "../services"

// --- CLIPBOARD HISTORY: wide dropdown under the bar, one card per cliphist entry ---
PanelWindow {
    id: panel

    property var modelData
    required property UiState ui
    required property Clipboard clipboard

    screen: modelData
    visible: ui.clipboardOpen && ui.focusedScreenName === modelData.name

    anchors {
        top: true
        left: true
        right: true
    }

    margins {
        top: 12
        left: 12
        right: 12
    }

    exclusiveZone: 0
    implicitHeight: 250
    color: "transparent"

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-clipboard"
    WlrLayershell.keyboardFocus: visible
                               ? WlrKeyboardFocus.Exclusive
                               : WlrKeyboardFocus.None

    onVisibleChanged: {
        if (!visible) return;
        filterInput.text = "";
        panel.clipboard.reset();
        panel.clipboard.refresh();
        Qt.callLater(function () {
            if (panel.visible) filterInput.forceActiveFocus();
        });
    }

    Connections {
        target: panel.clipboard
        function onCopyCompleted() {
            panel.ui.closeClipboard();
        }
    }

    Connections {
        target: panel.clipboard
        function onSelectedIndexChanged() {
            if (panel.clipboard.selectedIndex >= 0)
                list.positionViewAtIndex(panel.clipboard.selectedIndex, ListView.Contain);
        }
    }

    // --- UI ---

    Rectangle {
        anchors.fill: parent
        radius: 10
        color: Theme.alpha(Theme.cBg, 0.75)
        border.color: Theme.alpha(Theme.cAccent, 0.3)
        border.width: 1

        Behavior on color { ColorAnimation { duration: 200 } }
        Behavior on border.color { ColorAnimation { duration: 200 } }

        // --- Filter row ---
        Item {
            id: filterRow
            anchors {
                left: parent.left
                leftMargin: 12
                right: parent.right
                rightMargin: 12
                top: parent.top
                topMargin: 10
            }
            height: 26

            Text {
                id: searchIcon
                anchors.verticalCenter: parent.verticalCenter
                text: "󰍉"
                color: Theme.cAccent
                font.family: Theme.fontFamily
                font.pixelSize: 15
            }

            Text {
                anchors.left: searchIcon.right
                anchors.leftMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                visible: filterInput.text === ""
                text: "Search clipboard…"
                color: Theme.alpha(Theme.cFg, 0.4)
                font.family: Theme.fontFamily
                font.pixelSize: 13
            }

            TextInput {
                id: filterInput
                anchors {
                    left: searchIcon.right
                    leftMargin: 10
                    right: actions.left
                    rightMargin: 10
                    verticalCenter: parent.verticalCenter
                }
                clip: true

                color: Theme.cFg
                font.family: Theme.fontFamily
                font.pixelSize: 13
                verticalAlignment: TextInput.AlignVCenter

                selectionColor: Theme.alpha(Theme.cAccent, 0.45)
                selectedTextColor: Theme.cFg

                onTextChanged: {
                    panel.clipboard.query = text;
                    panel.clipboard.refilter();
                }

                Keys.onEscapePressed: panel.ui.closeClipboard()
                Keys.onReturnPressed: panel.clipboard.copyItem(panel.clipboard.currentItem())
                Keys.onEnterPressed: panel.clipboard.copyItem(panel.clipboard.currentItem())
                Keys.onDownPressed: panel.clipboard.moveSelection(1)
                Keys.onUpPressed: panel.clipboard.moveSelection(-1)
                Keys.onDeletePressed: (event) => {
                    if (event.modifiers & Qt.ControlModifier) panel.clipboard.wipeAll();
                    else panel.clipboard.deleteItem(panel.clipboard.currentItem());
                }
            }

            Row {
                id: actions
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: panel.clipboard.filtered.length
                          + (panel.clipboard.filtered.length === 1 ? " item" : " items")
                    color: Theme.alpha(Theme.cFg, 0.4)
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                }

                // Refresh
                Rectangle {
                    width: 24
                    height: 22
                    radius: 6
                    color: refreshMouse.containsMouse
                           ? Theme.cAccent
                           : Theme.alpha(Theme.cFg, 0.08)
                    border.color: Theme.alpha(Theme.cFg, 0.15)
                    border.width: 1

                    Behavior on color { ColorAnimation { duration: 120 } }

                    Text {
                        anchors.centerIn: parent
                        text: "󰑐"
                        color: refreshMouse.containsMouse ? Theme.cBg : Theme.cFg
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }

                    MouseArea {
                        id: refreshMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: panel.clipboard.refresh()
                    }
                }

                // Clear all
                Rectangle {
                    width: clearRow.implicitWidth + 14
                    height: 22
                    radius: 6
                    color: clearMouse.containsMouse
                           ? Theme.cAccent
                           : Theme.alpha(Theme.cAccent, 0.15)
                    border.color: Theme.alpha(Theme.cAccent, 0.35)
                    border.width: 1

                    Behavior on color { ColorAnimation { duration: 120 } }

                    Row {
                        id: clearRow
                        anchors.centerIn: parent
                        spacing: 5

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "󰆴"
                            color: clearMouse.containsMouse ? Theme.cBg : Theme.cFg
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Clear"
                            color: clearMouse.containsMouse ? Theme.cBg : Theme.cFg
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                        }
                    }

                    MouseArea {
                        id: clearMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: panel.clipboard.wipeAll()
                    }
                }
            }
        }

        Rectangle {
            id: separator
            anchors {
                left: parent.left
                leftMargin: 12
                right: parent.right
                rightMargin: 12
                top: filterRow.bottom
                topMargin: 6
            }
            height: 1
            color: Theme.alpha(Theme.cFg, 0.10)
        }

        // --- History cards ---
        ListView {
            id: list
            anchors {
                left: parent.left
                leftMargin: 12
                right: parent.right
                rightMargin: 12
                top: separator.bottom
                topMargin: 8
                bottom: footer.top
                bottomMargin: 6
            }

            orientation: ListView.Horizontal
            spacing: 8
            clip: true
            model: panel.clipboard.filtered
            currentIndex: panel.clipboard.selectedIndex
            highlightFollowsCurrentItem: true
            highlightMoveDuration: 120

            WheelHandler {
                onWheel: function (event) {
                    if (event.angleDelta.y < 0) panel.clipboard.moveSelection(1);
                    else if (event.angleDelta.y > 0) panel.clipboard.moveSelection(-1);
                }
            }

            delegate: Rectangle {
                id: card

                required property var modelData
                required property int index

                property bool isCurrent: ListView.isCurrentItem
                property bool hovered: hoverArea.containsMouse

                width: 280
                height: list.height
                radius: 8

                color: isCurrent
                       ? Theme.alpha(Theme.cAccent, 0.20)
                       : (hovered
                          ? Theme.alpha(Theme.cAccent, 0.12)
                          : Theme.alpha(Theme.cFg, 0.05))
                border.color: isCurrent
                              ? Theme.cAccent
                              : Theme.alpha(Theme.cFg, 0.10)
                border.width: 1

                Behavior on color { ColorAnimation { duration: 120 } }
                Behavior on border.color { ColorAnimation { duration: 120 } }

                MouseArea {
                    id: hoverArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: panel.clipboard.copyItem(card.modelData)
                }

                // Image preview (decoded lazily into the thumb cache)
                Image {
                    anchors.fill: parent
                    anchors.margins: 6
                    visible: card.modelData.isImage
                    source: card.modelData.isImage
                            && panel.clipboard.thumbsReady[card.modelData.id]
                            ? "file://" + panel.clipboard.thumbPath(card.modelData)
                            : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                    sourceSize.width: 560
                    sourceSize.height: 320
                    clip: true
                }

                // Text preview
                Text {
                    anchors.fill: parent
                    anchors.margins: 10
                    visible: !card.modelData.isImage
                    text: card.modelData.preview
                    color: Theme.cFg
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    lineHeight: 1.15
                    wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                    maximumLineCount: 7
                    elide: Text.ElideRight
                }

                // Image metadata pill
                Rectangle {
                    anchors {
                        left: parent.left
                        bottom: parent.bottom
                        margins: 8
                    }
                    visible: card.modelData.isImage
                    width: metaText.implicitWidth + 10
                    height: 18
                    radius: 4
                    color: Theme.alpha(Theme.cBg, 0.8)

                    Text {
                        id: metaText
                        anchors.centerIn: parent
                        text: card.modelData.meta
                        color: Theme.cAccent
                        font.family: Theme.fontFamily
                        font.pixelSize: 9
                    }
                }

                // Per-entry delete
                Rectangle {
                    width: 20
                    height: 20
                    radius: 5
                    anchors {
                        top: parent.top
                        right: parent.right
                        margins: 6
                    }
                    visible: card.hovered || card.isCurrent
                    color: delMouse.containsMouse
                           ? Theme.cAccent
                           : Theme.alpha(Theme.cBg, 0.85)
                    border.color: Theme.alpha(Theme.cFg, 0.15)
                    border.width: 1

                    Behavior on color { ColorAnimation { duration: 120 } }

                    Text {
                        anchors.centerIn: parent
                        text: "󰅖"
                        color: delMouse.containsMouse ? Theme.cBg : Theme.cFg
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }

                    MouseArea {
                        id: delMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: panel.clipboard.deleteItem(card.modelData)
                    }
                }
            }
        }

        // Empty state
        Text {
            anchors.centerIn: list
            visible: panel.clipboard.filtered.length === 0
            text: panel.clipboard.items.length === 0
                  ? "Clipboard history is empty"
                  : "No matches for \"" + panel.clipboard.query + "\""
            color: Theme.alpha(Theme.cFg, 0.45)
            font.family: Theme.fontFamily
            font.pixelSize: 12
        }

        // --- Footer hints ---
        Item {
            id: footer
            anchors {
                left: parent.left
                leftMargin: 12
                right: parent.right
                rightMargin: 12
                bottom: parent.bottom
                bottomMargin: 10
            }
            height: 14

            Row {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 16

                Text {
                    text: "↑↓  move"
                    color: Theme.alpha(Theme.cFg, 0.4)
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                }

                Text {
                    text: "↵  copy"
                    color: Theme.alpha(Theme.cFg, 0.4)
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                }

                Text {
                    text: "Del  delete"
                    color: Theme.alpha(Theme.cFg, 0.4)
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                }

                Text {
                    text: "Ctrl+Del  clear"
                    color: Theme.alpha(Theme.cFg, 0.4)
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                }

                Text {
                    text: "Esc  close"
                    color: Theme.alpha(Theme.cFg, 0.4)
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                }
            }
        }
    }
}
