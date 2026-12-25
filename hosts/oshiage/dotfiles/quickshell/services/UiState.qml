import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick

// Shared overlay state and the single place IPC calls are handled.
Item {
    id: root

    property bool launcherOpen: false
    property bool clipboardOpen: false
    property bool powerOpen: false
    property string _overlayToplevelAddress: ""

    readonly property string focusedScreenName: Hyprland.focusedMonitor?.name ?? ""

    function _closeOverlays() {
        root.launcherOpen = false;
        root.clipboardOpen = false;
        root.powerOpen = false;
        root._overlayToplevelAddress = "";
    }

    function openLauncher() {
        if (!Hyprland.focusedMonitor) return;
        root.clipboardOpen = false;
        root.powerOpen = false;
        root._overlayToplevelAddress = Hyprland.activeToplevel?.address ?? "";
        root.launcherOpen = true;
    }

    function closeLauncher() {
        root.launcherOpen = false;
        root._overlayToplevelAddress = "";
    }

    function toggleLauncher() {
        if (root.launcherOpen) root.closeLauncher();
        else root.openLauncher();
    }

    function openClipboard() {
        if (!Hyprland.focusedMonitor) return;
        root.launcherOpen = false;
        root.powerOpen = false;
        root._overlayToplevelAddress = Hyprland.activeToplevel?.address ?? "";
        root.clipboardOpen = true;
    }

    function closeClipboard() {
        root.clipboardOpen = false;
        root._overlayToplevelAddress = "";
    }

    function toggleClipboard() {
        if (root.clipboardOpen) root.closeClipboard();
        else root.openClipboard();
    }

    function openPower() {
        if (!Hyprland.focusedMonitor) return;
        root.launcherOpen = false;
        root.clipboardOpen = false;
        root._overlayToplevelAddress = Hyprland.activeToplevel?.address ?? "";
        root.powerOpen = true;
    }

    function closePower() {
        root.powerOpen = false;
        root._overlayToplevelAddress = "";
    }

    function togglePower() {
        if (root.powerOpen) root.closePower();
        else root.openPower();
    }

    IpcHandler {
        target: "launcher"
        function toggle() { root.toggleLauncher(); }
        function open() { root.openLauncher(); }
        function close() { root.closeLauncher(); }
    }

    IpcHandler {
        target: "clipboard"
        function toggle() { root.toggleClipboard(); }
        function open() { root.openClipboard(); }
        function close() { root.closeClipboard(); }
    }

    IpcHandler {
        target: "power"
        function toggle() { root.togglePower(); }
        function open() { root.openPower(); }
        function close() { root.closePower(); }
    }

    // Close an open overlay when another window, workspace or monitor takes focus.
    Connections {
        target: Hyprland

        function onActiveToplevelChanged() {
            if (!root.launcherOpen && !root.clipboardOpen && !root.powerOpen) return;
            const currentAddress = Hyprland.activeToplevel?.address ?? "";
            if (currentAddress !== root._overlayToplevelAddress)
                root._closeOverlays();
        }

        function onFocusedWorkspaceChanged() {
            if (root.launcherOpen || root.clipboardOpen || root.powerOpen)
                root._closeOverlays();
        }

        function onFocusedMonitorChanged() {
            if (root.launcherOpen || root.clipboardOpen || root.powerOpen)
                root._closeOverlays();
        }
    }
}
