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

    // Six normalized 0..1 bands: bass to treble, smoothed over time.
    property var bands: [0, 0, 0, 0, 0, 0]

    onIsPlayingChanged: {
        if (!root.isPlaying)
            root.bands = [0, 0, 0, 0, 0, 0];
    }

    function togglePlayback() {
        if (activePlayer && activePlayer.canTogglePlaying)
            activePlayer.togglePlaying();
    }

    function updateBands(vals) {
        const prev = root.bands;
        const next = [];

        // Fold the 12 cava bands into 6 full-spectrum groups.
        for (let g = 0; g < 6; g++) {
            let max = 0;
            let sum = 0;
            for (let i = g * 2; i < g * 2 + 2; i++) {
                const v = vals[i] ?? 0;
                max = Math.max(max, v);
                sum += v;
            }
            const target = Math.min(1, ((max + sum / 2) / 2) / 16);
            const p = prev[g] ?? 0;

            // Fast attack, slow release so bars rise with transients and glide down.
            const factor = target > p ? 0.45 : 0.12;
            next.push(p + (target - p) * factor);
        }
        root.bands = next;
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
                const parts = data.trim().split(";");
                const vals = [];
                for (let i = 0; i < 12; i++) {
                    const v = parseInt(parts[i]);
                    vals.push(isNaN(v) ? 0 : v);
                }
                root.updateBands(vals);
            }
        }
    }
}
