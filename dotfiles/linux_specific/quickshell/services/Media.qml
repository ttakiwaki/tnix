import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import QtQuick

// MPRIS state and the cava audio visualizer process.
Item {
    id: root

    readonly property MprisPlayer activePlayer: {
        const players = Mpris.players.values;
        const hasTitle = p => p && !!p.trackTitle;

        for (let i = 0; i < players.length; i++)
            if (players[i].playbackState === MprisPlaybackState.Playing && hasTitle(players[i]))
                return players[i];
        for (let i = 0; i < players.length; i++)
            if (players[i].playbackState === MprisPlaybackState.Playing)
                return players[i];
        for (let i = 0; i < players.length; i++)
            if (hasTitle(players[i]))
                return players[i];
        return players.length > 0 ? players[0] : null;
    }

    readonly property bool isPlaying: activePlayer !== null
                                      && activePlayer.playbackState === MprisPlaybackState.Playing

    readonly property string fullTrackText: {
        if (!activePlayer) return "";
        const title = activePlayer.trackTitle || "";
        const artist = activePlayer.trackArtist ? activePlayer.trackArtist + " — " : "";
        return artist + title;
    }

    // Stay visible while a track is loaded, even when paused,
    // so playback can be resumed from the bar.
    readonly property bool showMedia: activePlayer !== null && !!activePlayer.trackTitle

    property var cavaValues: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]

    function togglePlayback() {
        if (activePlayer && activePlayer.canTogglePlaying)
            activePlayer.togglePlaying();
    }

    Process {
        id: cavaProc
        running: root.isPlaying && root.showMedia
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
                root.cavaValues = vals;
            }
        }
    }
}
