import Quickshell
import QtQuick
import "overlays"
import "services"

ShellRoot {
    id: root

    UiState { id: uiState }
    Media { id: mediaService }
    Launcher { id: launcherService }
    Clipboard { id: clipboardService }

    Variants {
        model: Quickshell.screens
        Bar {
            ui: uiState
            media: mediaService
            launcher: launcherService
        }
    }

    // --- Clipboard history dropdown (one per screen, shown on the focused one) ---
    Variants {
        model: Quickshell.screens
        ClipboardPanel {
            ui: uiState
            clipboard: clipboardService
        }
    }
}
