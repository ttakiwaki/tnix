import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import QtQuick

Item {
    id: root

    property color cFg
    property color cAccent
    property color cGrad1
    property color cGrad2
    property color cGrad3

    // Width of the right section; the clock slides left of it when media plays
    property real rightWidth: 0

    // --- CENTER (When Playing): [Gradient Cava] [Marquee Title] [Gradient Cava] ---
    Row {
        id: mediaSection
        anchors.centerIn: parent
        spacing: 10

        property MprisPlayer activePlayer: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null
        property bool isPlaying: activePlayer !== null && activePlayer.playbackState === MprisPlaybackState.Playing
        property var cavaValues: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
        property string fullTrackText: {
            if (!activePlayer) return "";
            let artist = activePlayer.trackArtist ? activePlayer.trackArtist + " — " : "";
            return artist + activePlayer.trackTitle;
        }

        // Stay visible while a track is loaded, even when paused,
        // so playback can be resumed from the bar.
        property bool showMedia: activePlayer !== null && activePlayer.trackTitle !== ""

        opacity: showMedia ? 1.0 : 0.0
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
        }

        Process {
            id: cavaProc
            running: mediaSection.isPlaying
            command: [
                "sh", "-c",
                "printf '[general]\\nbars = 12\\nframerate = 60\\n[output]\\nmethod = raw\\nraw_target = /dev/stdout\\ndata_format = ascii\\nascii_max_range = 16\\n' | cava -p /dev/stdin"
            ]
            stdout: SplitParser {
                onRead: data => {
                    let parts = data.trim().split(";");
                    let vals = [];
                    for (let i = 0; i < 12; i++) {
                        let v = parseInt(parts[i]);
                        vals.push(isNaN(v) ? 0 : v);
                    }
                    mediaSection.cavaValues = vals;
                }
            }
        }

        // Left Cava (Bars 0 to 5, mirrored + Pywal Vertical Gradient)
        Row {
            spacing: 2
            anchors.verticalCenter: parent.verticalCenter

            Repeater {
                model: 6

                Rectangle {
                    required property int index
                    width: 3
                    height: {
                        if (!mediaSection.isPlaying) return 2;
                        let val = mediaSection.cavaValues[5 - index] ?? 0;
                        return Math.max(2, val);
                    }
                    radius: 1.5
                    anchors.verticalCenter: parent.verticalCenter

                    gradient: Gradient {
                        GradientStop { position: 0.0; color: root.cGrad3 }
                        GradientStop { position: 0.5; color: root.cGrad2 }
                        GradientStop { position: 1.0; color: root.cGrad1 }
                    }

                    Behavior on height {
                        NumberAnimation { duration: 50 }
                    }
                }
            }
        }

        // Clickable Marquee Track Title
        Item {
            id: marqueeContainer
            property real maxWidth: 200
            property bool overflow: measureText.implicitWidth > maxWidth

            width: overflow ? maxWidth : measureText.implicitWidth
            height: 22
            clip: true
            anchors.verticalCenter: parent.verticalCenter

            Text {
                id: measureText
                visible: false
                text: mediaSection.fullTrackText
                font.family: "JetBrains Mono"
                font.pixelSize: 12
            }

            Text {
                id: scrollingText
                anchors.verticalCenter: parent.verticalCenter
                text: marqueeContainer.overflow
                      ? mediaSection.fullTrackText + "   •   " + mediaSection.fullTrackText
                      : mediaSection.fullTrackText
                color: mediaSection.isPlaying ? root.cFg : Qt.rgba(root.cFg.r, root.cFg.g, root.cFg.b, 0.5)
                font.family: "JetBrains Mono"
                font.pixelSize: 12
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
                font.family: "JetBrains Mono"
                font.pixelSize: 12
            }

        }

        // Right Cava (Bars 0 to 5 + Pywal Vertical Gradient)
        Row {
            spacing: 2
            anchors.verticalCenter: parent.verticalCenter

            Repeater {
                model: 6

                Rectangle {
                    required property int index
                    width: 3
                    height: {
                        if (!mediaSection.isPlaying) return 2;
                        let val = mediaSection.cavaValues[index] ?? 0;
                        return Math.max(2, val);
                    }
                    radius: 1.5
                    anchors.verticalCenter: parent.verticalCenter

                    gradient: Gradient {
                        GradientStop { position: 0.0; color: root.cGrad3 }
                        GradientStop { position: 0.5; color: root.cGrad2 }
                        GradientStop { position: 1.0; color: root.cGrad1 }
                    }

                    Behavior on height {
                        NumberAnimation { duration: 50 }
                    }
                }
            }
        }
    }

    // --- MEDIA CLICK TARGET: whole widget (cava + title + cava) toggles play/pause ---
    MouseArea {
        anchors.centerIn: parent
        width: mediaSection.width + 16
        height: Math.max(28, mediaSection.height)
        enabled: mediaSection.showMedia
        visible: mediaSection.showMedia
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (mediaSection.activePlayer && mediaSection.activePlayer.canTogglePlaying) {
                mediaSection.activePlayer.togglePlaying();
            }
        }
    }

    // --- DYNAMIC CLOCK: Centered when idle, slides left of rightControls when music plays ---
    Row {
        id: clockSection
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        // Automatically accounts for the exact width of the Updates + Power buttons
        x: mediaSection.showMedia
           ? (parent.width - width - root.rightWidth - 22)
           : (parent.width - width) / 2

        Behavior on x {
            NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
        }

        SystemClock {
            id: clock
            precision: SystemClock.Seconds
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "󰃭  " + Qt.formatDateTime(clock.date, "ddd, MMM dd")
            color: root.cAccent
            font.family: "JetBrains Mono"
            font.pixelSize: 12
            font.bold: true
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "|"
            color: Qt.rgba(root.cFg.r, root.cFg.g, root.cFg.b, 0.25)
            font.family: "JetBrains Mono"
            font.pixelSize: 12
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "󰥔  " + Qt.formatDateTime(clock.date, "hh:mm:ss AP")
            color: root.cFg
            font.family: "JetBrains Mono"
            font.pixelSize: 12
            font.bold: true
        }
    }
}
