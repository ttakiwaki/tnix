import Quickshell.Services.Mpris
import QtQuick

// MPRIS state for the bar's track title and playback control.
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

    readonly property string trackTitle: (activePlayer?.trackTitle ?? "").replace(/\s+/g, " ").trim()
    readonly property string trackArtist: (activePlayer?.trackArtist ?? "").replace(/\s+/g, " ").trim()
    readonly property bool canTogglePlayback: activePlayer?.canTogglePlaying ?? false

    // Stay visible while a track is loaded, even when paused.
    readonly property bool showMedia: trackTitle.length > 0

    function togglePlayback() {
        if (canTogglePlayback) activePlayer.togglePlaying();
    }
}
