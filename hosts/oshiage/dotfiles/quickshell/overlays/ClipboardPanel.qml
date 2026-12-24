import Quickshell
import QtQuick
import QtQuick.Effects
import ".."
import "../services"

// --- CLIPBOARD HISTORY: full-width searchless bare-ink filmstrip ---
FocusScope {
    id: root

    required property bool active
    required property UiState ui
    required property Clipboard clipboard

    readonly property int verticalPad: 10
    readonly property int colSpacing: 12
    readonly property int visibleCols: Math.max(3, Math.floor(innerWidth / 340))
    readonly property real innerWidth: Math.max(0, root.width - Theme.barPaddingX * 2)
    readonly property real colWidth: Math.max(180, Math.floor((innerWidth - colSpacing * (visibleCols - 1)) / visibleCols))
    readonly property int tileBottomGap: 6

    function urlHost(raw) {
        const m = (raw || "").trim().match(/^https?:\/\/([^\/\s?#]+)/i);
        return m ? m[1] : "";
    }

    function urlRest(raw) {
        const t = (raw || "").trim();
        const m = t.match(/^https?:\/\/[^\/\s?#]+(.*)$/i);
        return m ? m[1] : "";
    }

    visible: active
    opacity: 1.0
    focus: active

    onActiveChanged: {
        if (!active) return;
        root.clipboard.reset();
        root.clipboard.refresh();
        openAnim.restart();
        Qt.callLater(function () {
            if (root.active) root.forceActiveFocus();
        });
    }

    Keys.onEscapePressed: root.ui.closeClipboard()
    Keys.onReturnPressed: root.clipboard.copyItem(root.clipboard.currentItem())
    Keys.onEnterPressed: root.clipboard.copyItem(root.clipboard.currentItem())
    Keys.onRightPressed: root.clipboard.moveSelection(1)
    Keys.onLeftPressed: root.clipboard.moveSelection(-1)
    Keys.onDownPressed: root.clipboard.moveSelection(1)
    Keys.onUpPressed: root.clipboard.moveSelection(-1)
    Keys.onDeletePressed: (event) => {
        if (event.modifiers & Qt.ControlModifier) root.clipboard.wipeAll();
        else root.clipboard.deleteItem(root.clipboard.currentItem());
    }
    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_L || event.key === Qt.Key_J) {
            root.clipboard.moveSelection(1);
            event.accepted = true;
        } else if (event.key === Qt.Key_H || event.key === Qt.Key_K) {
            root.clipboard.moveSelection(-1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Home) {
            if (root.clipboard.filtered.length > 0) root.clipboard.selectedIndex = 0;
            event.accepted = true;
        } else if (event.key === Qt.Key_End) {
            if (root.clipboard.filtered.length > 0)
                root.clipboard.selectedIndex = root.clipboard.filtered.length - 1;
            event.accepted = true;
        } else if (event.key === Qt.Key_X || event.key === Qt.Key_Backspace) {
            root.clipboard.deleteItem(root.clipboard.currentItem());
            event.accepted = true;
        } else if (event.key === Qt.Key_R) {
            root.clipboard.refresh();
            event.accepted = true;
        }
    }

    Connections {
        target: root.clipboard
        function onCopyCompleted() {
            root.ui.closeClipboard();
        }
        function onSelectedIndexChanged() {
            if (root.clipboard.selectedIndex >= 0)
                list.positionViewAtIndex(root.clipboard.selectedIndex, ListView.Contain);
        }
    }

    NumberAnimation {
        id: openAnim
        target: root
        property: "opacity"
        from: 0.0
        to: 1.0
        duration: Theme.motionFast
        easing.type: Easing.OutCubic
    }

    // --- Unshadowed media layer (sits behind inkLayer so hover × renders cleanly on top) ---
    ListView {
        id: mediaList
        anchors.fill: parent
        anchors.leftMargin: Theme.barPaddingX
        anchors.rightMargin: Theme.barPaddingX
        anchors.topMargin: root.verticalPad
        anchors.bottomMargin: root.verticalPad

        orientation: ListView.Horizontal
        spacing: root.colSpacing
        clip: true
        enabled: false
        interactive: false
        boundsBehavior: Flickable.StopAtBounds
        model: root.clipboard.filtered
        visible: root.clipboard.filtered.length > 0

        delegate: Item {
            id: mediaTile
            required property var modelData
            required property int index

            readonly property bool isCurrent: index === root.clipboard.selectedIndex

            width: root.colWidth
            height: mediaList.height

            Image {
                anchors {
                    top: parent.top
                    left: parent.left
                    right: parent.right
                    bottom: parent.bottom
                    bottomMargin: root.tileBottomGap
                }
                readonly property bool hasThumb: mediaTile.modelData.isImage
                                               && !!root.clipboard.thumbsReady[mediaTile.modelData.id]
                visible: hasThumb
                source: hasThumb ? "file://" + root.clipboard.thumbPath(mediaTile.modelData) : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                sourceSize.width: Math.max(400, Math.round(root.colWidth * 1.5))
                sourceSize.height: 220
                opacity: mediaTile.isCurrent ? 1.0 : 0.62

                Behavior on opacity { NumberAnimation { duration: Theme.motionFast } }
            }

            Rectangle {
                anchors {
                    top: parent.top
                    left: parent.left
                    right: parent.right
                }
                height: 52
                visible: mediaTile.modelData.kind === "color"
                color: mediaTile.modelData.kind === "color" ? mediaTile.modelData.colorValue : "transparent"
                opacity: mediaTile.isCurrent ? 1.0 : 0.72

                Behavior on opacity { NumberAnimation { duration: Theme.motionFast } }
            }
        }
    }

    // --- Ink layer: edge-to-edge tiles with Bar.qml's soft pywal halo ---
    Item {
        id: inkLayer
        anchors.fill: parent
        anchors.leftMargin: Theme.barPaddingX
        anchors.rightMargin: Theme.barPaddingX
        anchors.topMargin: root.verticalPad
        anchors.bottomMargin: root.verticalPad

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Theme.cInkShadow
            shadowBlur: Theme.inkShadowBlur
            shadowHorizontalOffset: 0
            shadowVerticalOffset: Theme.inkShadowOffsetY
        }

        ListView {
            id: list
            anchors.fill: parent
            orientation: ListView.Horizontal
            spacing: root.colSpacing
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            snapMode: ListView.SnapToItem
            model: root.clipboard.filtered
            currentIndex: root.clipboard.selectedIndex
            highlightFollowsCurrentItem: true
            highlightMoveDuration: Theme.motionFast
            visible: root.clipboard.filtered.length > 0

            onContentXChanged: {
                if (mediaList.contentX !== contentX)
                    mediaList.contentX = contentX;
            }

            WheelHandler {
                onWheel: function (event) {
                    const delta = event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x;
                    if (delta < 0) root.clipboard.moveSelection(1);
                    else if (delta > 0) root.clipboard.moveSelection(-1);
                }
            }

            delegate: Item {
                id: tile

                required property var modelData
                required property int index

                property bool isCurrent: ListView.isCurrentItem
                property bool isHovered: tileHover.hovered

                width: root.colWidth
                height: list.height

                HoverHandler {
                    id: tileHover
                }

                // Soft surface wash for text/color tiles (images render pure in mediaList)
                Rectangle {
                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                        bottom: parent.bottom
                        bottomMargin: root.tileBottomGap
                    }
                    visible: !tile.modelData.isImage
                    color: tile.isCurrent
                           ? Theme.alpha(Theme.cAccent, 0.10)
                           : (tile.isHovered ? Theme.alpha(Theme.cFg, 0.06) : Theme.alpha(Theme.cFg, 0.03))

                    Behavior on color { ColorAnimation { duration: Theme.motionFast } }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.clipboard.copyItem(tile.modelData)
                }

                // Plain text — fills the entire tile cleanly
                Text {
                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                        bottom: parent.bottom
                        topMargin: 10
                        leftMargin: 12
                        rightMargin: 12
                        bottomMargin: root.tileBottomGap + 10
                    }
                    visible: !tile.modelData.isImage
                             && tile.modelData.kind !== "color"
                             && tile.modelData.kind !== "url"
                    text: tile.modelData.preview
                    color: tile.isCurrent || tile.isHovered ? Theme.cFg : Theme.cTextMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeBase
                    lineHeight: 1.35
                    wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                    maximumLineCount: 5
                    elide: Text.ElideRight

                    Behavior on color { ColorAnimation { duration: Theme.motionFast } }
                }

                // URL — accented host + clean path
                Column {
                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                        bottom: parent.bottom
                        topMargin: 10
                        leftMargin: 12
                        rightMargin: 12
                        bottomMargin: root.tileBottomGap + 10
                    }
                    visible: tile.modelData.kind === "url"
                    spacing: 4

                    Text {
                        width: parent.width
                        text: root.urlHost(tile.modelData.preview)
                        color: tile.isCurrent || tile.isHovered ? Theme.cAccent : Theme.cTextMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeLg
                        elide: Text.ElideRight

                        Behavior on color { ColorAnimation { duration: Theme.motionFast } }
                    }

                    Text {
                        width: parent.width
                        visible: text.length > 0
                        text: root.urlRest(tile.modelData.preview)
                        color: tile.isCurrent || tile.isHovered ? Theme.cFg : Theme.cTextDim
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSm
                        lineHeight: 1.3
                        wrapMode: Text.WrapAnywhere
                        maximumLineCount: 3
                        elide: Text.ElideRight

                        Behavior on color { ColorAnimation { duration: Theme.motionFast } }
                    }
                }

                // Color hex label (swatch renders crisp in mediaList above)
                Text {
                    anchors {
                        left: parent.left
                        leftMargin: 12
                        bottom: parent.bottom
                        bottomMargin: root.tileBottomGap + 12
                    }
                    visible: tile.modelData.kind === "color"
                    text: tile.modelData.preview.trim()
                    color: tile.isCurrent || tile.isHovered ? Theme.cFg : Theme.cTextMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeLg

                    Behavior on color { ColorAnimation { duration: Theme.motionFast } }
                }

                // Image decoding placeholder
                Text {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: -root.tileBottomGap / 2
                    visible: tile.modelData.isImage
                             && !root.clipboard.thumbsReady[tile.modelData.id]
                    text: "󰋩"
                    color: Theme.cTextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeXl
                }

                // Full-width bottom active marker (echoes Bar.qml's underline language)
                Rectangle {
                    anchors {
                        left: parent.left
                        right: parent.right
                        bottom: parent.bottom
                    }
                    height: 2
                    radius: Theme.radiusHairline
                    color: Theme.cAccent
                    opacity: tile.isCurrent ? 1.0 : 0.0

                    Behavior on opacity { NumberAnimation { duration: Theme.motionFast } }
                }

                // Quiet hover-only delete glyph
                Item {
                    anchors {
                        top: parent.top
                        right: parent.right
                        topMargin: 4
                        rightMargin: 4
                    }
                    width: 20
                    height: 20
                    opacity: tile.isHovered ? 1.0 : 0.0
                    visible: opacity > 0

                    Behavior on opacity { NumberAnimation { duration: Theme.motionFast } }

                    Rectangle {
                        anchors.fill: parent
                        color: Theme.alpha(Theme.cBg, 0.72)
                        visible: tile.modelData.isImage
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "×"
                        color: deleteMouse.containsMouse ? Theme.cAccent : Theme.cFg
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeLg

                        Behavior on color { ColorAnimation { duration: Theme.motionFast } }
                    }

                    MouseArea {
                        id: deleteMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.clipboard.deleteItem(tile.modelData)
                    }
                }
            }
        }

        Text {
            anchors.centerIn: parent
            visible: root.clipboard.filtered.length === 0
            text: "empty"
            color: Theme.cTextDim
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeLg
        }
    }
}
