import QtQuick
import ".."
import "../services"

FocusScope {
    id: root

    required property bool active
    required property UiState ui
    required property Clipboard clipboard

    readonly property int rowHeight: 28
    property bool confirmWipe: false

    implicitHeight: header.height + footer.height
        + rowHeight * Math.max(1, Math.min(7, clipboard.items.length))
    visible: active
    focus: active

    onActiveChanged: {
        if (!active) return;
        confirmWipe = false;
        clipboard.reset();
        clipboard.refresh();
        Qt.callLater(() => {
            if (root.active) search.forceActiveFocus();
        });
    }

    Connections {
        target: root.clipboard

        function onCopyCompleted() {
            if (root.active) root.ui.closeClipboard();
        }
    }

    Item {
        id: header
        width: parent.width
        height: 34

        Text {
            id: prompt
            anchors.left: parent.left
            anchors.leftMargin: Theme.spaceMd
            anchors.verticalCenter: parent.verticalCenter
            text: ":clip"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeBase
            font.bold: true
            color: Theme.cAccent
        }

        TextInput {
            id: search
            anchors {
                left: prompt.right
                right: parent.right
                leftMargin: Theme.spaceMd
                rightMargin: Theme.spaceMd
                top: parent.top
                bottom: parent.bottom
            }
            verticalAlignment: TextInput.AlignVCenter
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeBase
            color: Theme.cFg
            selectionColor: Theme.cAccent
            selectedTextColor: Theme.cBg
            clip: true
            focus: true
            text: root.clipboard.query

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: !search.text && !search.preeditText
                text: "filter history"
                font: search.font
                color: Theme.cTextDim
            }

            onTextEdited: {
                root.confirmWipe = false;
                root.clipboard.query = text;
            }

            Keys.onDownPressed: root.clipboard.moveSelection(1)
            Keys.onUpPressed: root.clipboard.moveSelection(-1)
            Keys.onEscapePressed: {
                if (root.confirmWipe) root.confirmWipe = false;
                else root.ui.closeClipboard();
            }
            onAccepted: {
                if (root.confirmWipe) {
                    root.confirmWipe = false;
                    root.clipboard.wipeAll();
                } else {
                    root.clipboard.copyItem(root.clipboard.currentItem());
                }
            }
            Keys.onPressed: event => {
                if (event.key !== Qt.Key_Delete || !(event.modifiers & Qt.ShiftModifier)) return;
                event.accepted = true;
                if (event.isAutoRepeat) return;
                if (event.modifiers & Qt.ControlModifier) {
                    root.confirmWipe = root.clipboard.items.length > 0;
                } else {
                    root.confirmWipe = false;
                    root.clipboard.deleteItem(root.clipboard.currentItem());
                }
            }
        }

        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: 1
            color: Theme.cHairline
        }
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
        model: root.clipboard.filtered
        currentIndex: root.clipboard.selectedIndex

        delegate: Rectangle {
            id: row

            required property var modelData
            readonly property bool selected: ListView.isCurrentItem
            readonly property color foreground: selected ? Theme.cBg : Theme.cFg

            width: list.width
            height: root.rowHeight
            color: selected ? Theme.cAccent : hover.hovered ? Theme.alpha(Theme.cFg, 0.08) : "transparent"

            HoverHandler { id: hover }

            Text {
                id: kind
                anchors.left: parent.left
                anchors.leftMargin: Theme.spaceMd
                anchors.verticalCenter: parent.verticalCenter
                width: 34
                text: ({ text: "txt", url: "url", color: "hex", image: "img" })[row.modelData.kind]
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSm
                color: row.selected ? row.foreground : Theme.cTextMuted
            }

            Image {
                id: thumbnail
                anchors.left: kind.right
                anchors.verticalCenter: parent.verticalCenter
                width: visible ? 30 : 0
                height: 22
                visible: row.modelData.isImage && !!root.clipboard.thumbsReady[row.modelData.id]
                source: visible ? "file://" + root.clipboard.thumbPath(row.modelData) : ""
                fillMode: Image.PreserveAspectFit
                sourceSize.height: 44
                sourceSize.width: 60
                asynchronous: true
            }

            Rectangle {
                id: swatch
                anchors.left: thumbnail.right
                anchors.verticalCenter: parent.verticalCenter
                width: visible ? 14 : 0
                height: 14
                visible: row.modelData.kind === "color"
                color: visible ? row.modelData.colorValue : "transparent"
                border.color: row.foreground
            }

            Text {
                anchors {
                    left: swatch.right
                    leftMargin: thumbnail.visible || swatch.visible ? Theme.spaceSm : 0
                    right: remove.left
                    verticalCenter: parent.verticalCenter
                }
                text: row.modelData.isImage ? row.modelData.meta : row.modelData.singleLine
                textFormat: Text.PlainText
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeBase
                color: row.foreground
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.clipboard.copyItem(row.modelData)
            }

            Text {
                id: remove
                anchors.right: parent.right
                width: 28
                height: parent.height
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                visible: hover.hovered
                text: "×"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeBase
                color: row.foreground

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.clipboard.deleteItem(row.modelData)
                }
            }
        }
    }

    Text {
        anchors.centerIn: list
        visible: list.count === 0
        text: root.clipboard.query.trim() ? "no matches" : "clipboard is empty"
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeBase
        color: Theme.cTextDim
    }

    Text {
        id: footer
        anchors.bottom: parent.bottom
        width: parent.width
        height: 28
        leftPadding: Theme.spaceMd
        rightPadding: Theme.spaceMd
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
        text: root.confirmWipe ? "clear clipboard history?   enter clear · esc cancel"
            : "↑↓ move   ↵ copy   shift+del delete   esc close"
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSm
        color: root.confirmWipe ? Theme.cAccent : Theme.cTextMuted
    }
}
