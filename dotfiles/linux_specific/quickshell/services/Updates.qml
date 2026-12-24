import Quickshell
import Quickshell.Io
import QtQuick
import ".."

// Package update counter and interactive updater.
Item {
    id: root

    property int updateCount: 0
    property bool checkingUpdates: false
    property bool _pendingRefresh: false

    function refresh() {
        if (checkProc.running) {
            root._pendingRefresh = true;
            return;
        }
        checkProc.running = true;
    }

    function upgrade() {
        if (!upgradeProc.running)
            upgradeProc.running = true;
    }

    Component.onCompleted: refresh()

    Process {
        id: checkProc
        command: ["bash", Theme.updateCheckScript]

        stdout: SplitParser {
            onRead: data => {
                let n = parseInt(data.trim());
                if (!isNaN(n)) root.updateCount = n;
            }
        }

        onRunningChanged: {
            root.checkingUpdates = running;
            if (!running && root._pendingRefresh) {
                root._pendingRefresh = false;
                Qt.callLater(root.refresh);
            }
        }
    }

    // Recheck available updates every 30 minutes
    Timer {
        interval: 1800000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    // Runs interactive updates in a kitty popup and refreshes the badge when finished
    Process {
        id: upgradeProc
        command: [
            "kitty",
            "--class", "sysupdate",
            "--title", "System Upgrade",
            "-e", "sh", "-c",
            "echo ':: Updating Pacman...'; sudo pacman -Syu; echo ''; echo ':: Updating AUR (yay)...'; yay -Sua; echo ''; echo ':: Updating Flatpak...'; flatpak update; echo ''; read -n 1 -s -r -p 'Updates complete! Press any key to close...'"
        ]
        onRunningChanged: {
            if (!running) root.refresh();
        }
    }
}
