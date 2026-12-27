import Quickshell
import QtQuick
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
            clipboard: clipboardService
        }
    }
}
