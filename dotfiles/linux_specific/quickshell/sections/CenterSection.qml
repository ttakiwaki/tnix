import Quickshell
import QtQuick
import ".."
import "../services"

Item {
    id: root

    required property Media media

    // Width of the right side; the clock slides over beside it while media is active.
    property real rightWidth: 0

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }

    // --- MEDIA: minimal visualizer + marquee title ---
    Row {
        id: mediaSection
        anchors.centerIn: parent
        spacing: 10

        readonly property bool isPlaying: root.media.isPlaying
        readonly property string fullTrackText: root.media.fullTrackText
        readonly property bool showMedia: root.media.showMedia

        opacity: showMedia ? 1.0 : 0.0
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation { duration: Theme.motionBase; easing.type: Easing.OutCubic }
        }

        // --- Visualizer: bass-to-treble pulse wing, mirrored on both sides ---
        Visualizer {
            bands: root.media.bands
            reverse: true
        }

        // Clickable Marquee Track Title
        Item {
            id: marqueeContainer
            property real maxWidth: 180
            property bool overflow: measureText.implicitWidth > maxWidth

            width: overflow ? maxWidth : measureText.implicitWidth
            height: 22
            clip: true
            anchors.verticalCenter: parent.verticalCenter

            Text {
                id: measureText
                visible: false
                text: mediaSection.fullTrackText
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeBase
            }

            Text {
                id: scrollingText
                anchors.verticalCenter: parent.verticalCenter
                text: marqueeContainer.overflow
                      ? mediaSection.fullTrackText + "   •   " + mediaSection.fullTrackText
                      : mediaSection.fullTrackText
                color: mediaSection.isPlaying ? Theme.cFg : Theme.cTextMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeBase
                x: 0

                onTextChanged: {
                    x = 0;
                    if (marqueeContainer.overflow) {
                        marqueeAnim.restart();
                    }
                }

                NumberAnimation on x {
                    id: marqueeAnim
                    from: 0
                    to: -(measureText.implicitWidth + measureSpacer.implicitWidth)
                    duration: Math.max(4000, (measureText.implicitWidth + measureSpacer.implicitWidth) * 28)
                    loops: Animation.Infinite
                    running: marqueeContainer.overflow && mediaSection.showMedia
                }
            }

            Text {
                id: measureSpacer
                visible: false
                text: "   •   "
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeBase
            }
        }

        Visualizer {
            bands: root.media.bands
        }
    }

    // --- MEDIA CLICK TARGET: whole widget toggles play/pause ---
    MouseArea {
        anchors.centerIn: parent
        width: mediaSection.width + 16
        height: Math.max(28, mediaSection.height)
        enabled: mediaSection.showMedia
        visible: mediaSection.showMedia
        cursorShape: Qt.PointingHandCursor
        onClicked: root.media.togglePlayback()
    }

    // --- CLOCK: centered when idle, slides beside the power glyph while media is active ---
    Row {
        id: clockSection
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spaceSm

        x: mediaSection.showMedia
           ? (parent.width - width - root.rightWidth - Theme.spaceLg)
           : (parent.width - width) / 2

        Behavior on x {
            NumberAnimation { duration: Theme.motionSlow; easing.type: Easing.OutCubic }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatDateTime(clock.date, "ddd, MMM dd").toLowerCase()
            color: Theme.cAccent
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeBase
            font.bold: true
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "//"
            color: Theme.cHairline
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeBase
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatDateTime(clock.date, "hh:mm:ss AP").toLowerCase()
            color: Theme.cFg
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeBase
            font.bold: true
        }
    }
}
