import Quickshell.Services.Mpris
import QtQuick
import ".."
import "../services"

FocusScope {
    id: root

    required property bool active
    required property Media media
    signal closeRequested

    readonly property MprisPlayer player: media.activePlayer
    readonly property bool hasPosition: player?.positionSupported ?? false
    readonly property real position: hasPosition ? player.position : 0
    readonly property real duration: player?.lengthSupported ? player.length : 0
    readonly property var controls: [
        { label: "prev", available: player?.canGoPrevious ?? false, run: () => root.player.previous() },
        { label: media.isPlaying ? "pause" : "play", available: media.canTogglePlayback, run: () => root.media.togglePlayback() },
        { label: "next", available: player?.canGoNext ?? false, run: () => root.player.next() }
    ]
    property int selectedControl: 1

    visible: active
    focus: active
    clip: true

    function formatTime(seconds: real): string {
        const total = Math.max(0, Math.floor(seconds));
        const hours = Math.floor(total / 3600);
        const minutes = Math.floor(total / 60) % 60;
        const remainder = String(total % 60).padStart(2, "0");
        return hours ? hours + ":" + String(minutes).padStart(2, "0") + ":" + remainder
                     : minutes + ":" + remainder;
    }

    function activateControl(index: int) {
        const control = root.controls[index];
        if (!control.available) return;
        root.selectedControl = index;
        control.run();
    }

    onActiveChanged: {
        if (!active) return;
        selectedControl = 1;
        Qt.callLater(() => {
            if (root.active) root.forceActiveFocus();
        });
    }

    Keys.onEscapePressed: root.closeRequested()
    Keys.onLeftPressed: root.selectedControl = Math.max(0, root.selectedControl - 1)
    Keys.onRightPressed: root.selectedControl = Math.min(root.controls.length - 1, root.selectedControl + 1)
    Keys.onReturnPressed: event => {
        if (!event.isAutoRepeat) root.activateControl(root.selectedControl);
    }
    Keys.onEnterPressed: event => {
        if (!event.isAutoRepeat) root.activateControl(root.selectedControl);
    }
    Keys.onSpacePressed: event => {
        if (!event.isAutoRepeat) root.activateControl(1);
    }

    // Quickshell computes position on read; refresh the binding only while visible.
    Timer {
        interval: 1000
        repeat: true
        triggeredOnStart: true
        running: root.active && root.hasPosition && root.media.isPlaying
        onTriggered: root.player?.positionChanged()
    }

    Text {
        id: header
        width: parent.width
        height: 28
        leftPadding: Theme.spaceMd
        verticalAlignment: Text.AlignVCenter
        text: ":msc"
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeBase
        font.bold: true
        color: Theme.cAccent
    }

    Column {
        anchors {
            top: header.bottom
            left: parent.left
            right: parent.right
            leftMargin: Theme.spaceMd
            rightMargin: Theme.spaceMd
        }
        spacing: Theme.spaceXs

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 88
            height: width
            visible: root.height >= 205 && parent.width >= width
            color: Theme.alpha(Theme.cFg, 0.06)

            Image {
                id: cover
                anchors.fill: parent
                fillMode: Image.PreserveAspectFit
                source: root.active && parent.visible ? root.player?.trackArtUrl ?? "" : ""
                sourceSize.width: 176
                sourceSize.height: 176
                asynchronous: true
            }

            Text {
                anchors.centerIn: parent
                visible: cover.status !== Image.Ready
                text: cover.status === Image.Loading ? "loading…" : "no cover"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSm
                color: Theme.cTextDim
            }
        }

        Text {
            width: parent.width
            text: root.media.trackTitle || "Nothing playing"
            textFormat: Text.PlainText
            color: root.media.showMedia ? Theme.cFg : Theme.cTextMuted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeBase
            font.bold: root.media.showMedia
            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
            maximumLineCount: 2
            elide: Text.ElideRight
        }

        Text {
            width: parent.width
            visible: root.media.trackArtist.length > 0
            text: root.media.trackArtist
            textFormat: Text.PlainText
            color: Theme.cTextMuted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSm
            elide: Text.ElideRight
        }
    }

    Item {
        anchors {
            left: parent.left
            right: parent.right
            leftMargin: Theme.spaceMd
            rightMargin: Theme.spaceMd
            bottom: transport.top
        }
        height: 27

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.duration > 0
                ? (root.hasPosition ? root.formatTime(root.position) : "–:––") + " / " + root.formatTime(root.duration)
                : root.hasPosition ? root.formatTime(root.position) : ""
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSm
            color: Theme.cTextMuted
        }

        Rectangle {
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theme.spaceSm
            width: parent.width
            height: 1
            visible: root.hasPosition && root.duration > 0
            color: Theme.cHairline

            Rectangle {
                width: parent.width * Math.min(1, Math.max(0, root.position / root.duration))
                height: parent.height
                color: Theme.cAccent
            }
        }
    }

    Row {
        id: transport
        anchors.bottom: parent.bottom
        width: parent.width
        height: 32

        Repeater {
            model: root.controls

            Rectangle {
                id: cell
                required property int index
                required property var modelData
                readonly property bool selected: index === root.selectedControl && modelData.available

                width: Math.floor((index + 1) * transport.width / root.controls.length)
                       - Math.floor(index * transport.width / root.controls.length)
                height: transport.height
                color: selected ? Theme.cAccent : mouse.containsMouse ? Theme.alpha(Theme.cFg, 0.08) : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: cell.modelData.label
                    color: cell.selected ? Theme.cBg : cell.modelData.available ? Theme.cFg : Theme.cTextDim
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeBase
                }

                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    enabled: cell.modelData.available
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.activateControl(cell.index)
                }
            }
        }
    }
}
