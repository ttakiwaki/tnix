import Quickshell
import Quickshell.I3
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

// Shared overlay state and the single place IPC calls are handled.
Item {
    id: root

    property string openOverlay: ""
    property string overlayScreenName: ""
    property string slotCommand: "pwr"
    property string bindingMode: ""
    property Toplevel _lastActiveToplevel: null

    readonly property string focusedScreenName: I3.focusedMonitor?.name ?? ""

    function _closeOverlays() {
        root.openOverlay = "";
        root.overlayScreenName = "";
    }

    function _openOverlay(name: string, screenName: string) {
        if (!screenName) return;
        root.overlayScreenName = screenName;
        root.openOverlay = name;
    }

    function _toggleOverlay(name: string, screenName: string) {
        if (root.openOverlay === name && root.overlayScreenName === screenName)
            root._closeOverlays();
        else
            root._openOverlay(name, screenName);
    }

    function openLauncher() {
        root._openOverlay("launcher", root.focusedScreenName);
    }

    function closeLauncher() {
        if (root.openOverlay === "launcher") root._closeOverlays();
    }

    function toggleLauncher() {
        root._toggleOverlay("launcher", root.focusedScreenName);
    }

    function openClipboard() {
        root._openOverlay("clipboard", root.focusedScreenName);
    }

    function closeClipboard() {
        if (root.openOverlay === "clipboard") root._closeOverlays();
    }

    function toggleClipboard() {
        root._toggleOverlay("clipboard", root.focusedScreenName);
    }

    function openPower(screenName: string) {
        root._openOverlay("pwr", screenName);
    }

    function closePower() {
        if (root.openOverlay === "pwr") root._closeOverlays();
    }

    function togglePower(screenName: string) {
        root._toggleOverlay("pwr", screenName);
    }

    function closeMusic() {
        if (root.openOverlay === "msc") root._closeOverlays();
    }

    function closeCommandCenter() {
        if (root.openOverlay === "cmd") root._closeOverlays();
    }

    function toggleSlot(screenName: string) {
        root._toggleOverlay(root.slotCommand, screenName);
    }

    function slotCommandFor(query: string): string {
        const command = query.trim().toLowerCase();
        return command === "pwr" || command === "msc" || command === "cmd" ? command : "";
    }

    function runSlotCommand(query: string, screenName: string): bool {
        const command = root.slotCommandFor(query);
        if (!command) return false;
        root.slotCommand = command;
        root._openOverlay(command, screenName);
        return true;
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
        function toggle() { root.togglePower(root.focusedScreenName); }
        function open() { root.openPower(root.focusedScreenName); }
        function close() { root.closePower(); }
    }

    I3IpcListener {
        subscriptions: ["mode"]
        onIpcEvent: event => {
            const mode = JSON.parse(event.data).change;
            if (typeof mode === "string") root.bindingMode = mode;
        }
    }

    Process {
        running: true
        command: ["swaymsg", "-r", "-t", "get_binding_state"]
        stdout: StdioCollector {
            onStreamFinished: {
                // If a mode event already arrived, keep the newer state.
                if (root.bindingMode || !text.trim()) return;
                const mode = JSON.parse(text).name;
                if (typeof mode === "string") root.bindingMode = mode;
            }
        }
    }

    // Close an open overlay when another window, workspace or monitor takes focus.
    Connections {
        target: I3

        function onFocusedWorkspaceChanged() {
            if (root.overlayScreenName) root._closeOverlays();
        }

        function onFocusedMonitorChanged() {
            if (root.overlayScreenName) root._closeOverlays();
        }
    }

    Component.onCompleted: root._lastActiveToplevel = ToplevelManager.activeToplevel

    Connections {
        target: ToplevelManager

        function onActiveToplevelChanged() {
            const current = ToplevelManager.activeToplevel;
            // Layer-shell focus can temporarily leave no active app while switching menus.
            if (!current || current === root._lastActiveToplevel) return;
            if (root.overlayScreenName)
                root._closeOverlays();
            root._lastActiveToplevel = current;
        }
    }
}
