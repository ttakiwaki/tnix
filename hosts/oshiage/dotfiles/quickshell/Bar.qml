import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Effects
import "overlays"
import "sections"
import "services"

PanelWindow {
    id: bar

    property var modelData
    required property UiState ui
    required property Media media
    required property Launcher launcher
    required property Clipboard clipboard

    readonly property bool launcherSearchOpen: ui.launcherOpen
                                               && ui.focusedScreenName === modelData.name
    readonly property bool clipboardDrawerOpen: ui.clipboardOpen
                                                && ui.focusedScreenName === modelData.name
    readonly property int clipboardHeight: 132

    screen: modelData

    anchors {
        top: true
        left: true
        right: true
    }

    // Expanding this single layer surface pushes tiled window tops down,
    // revealing clean wallpaper directly beneath the bar for bare-ink clipboard content.
    exclusiveZone: implicitHeight
    implicitHeight: Theme.barHeight + (clipboardDrawerOpen ? clipboardHeight : 0)
    color: "transparent"

    // Grab keyboard focus while either the launcher prompt or clipboard drawer is open.
    WlrLayershell.keyboardFocus: (launcherSearchOpen || clipboardDrawerOpen)
                                 ? WlrKeyboardFocus.Exclusive
                                 : WlrKeyboardFocus.None

    // Bare terminal-style ink that floats directly over the wallpaper.
    Item {
        id: barContent
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            leftMargin: Theme.barPaddingX
            rightMargin: Theme.barPaddingX
            topMargin: Theme.barPaddingY
        }
        height: Theme.barHeight - Theme.barPaddingY * 2

        // Soft pywal-tinted halo keeps the text readable on any wallpaper.
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Theme.cInkShadow
            shadowBlur: Theme.inkShadowBlur
            shadowHorizontalOffset: 0
            shadowVerticalOffset: Theme.inkShadowOffsetY
        }

        LeftSection {
            id: leftSection

            anchors {
                left: parent.left
                verticalCenter: parent.verticalCenter
            }

            screenName: bar.modelData.name
            searchOpen: bar.launcherSearchOpen
            launcher: bar.launcher
            onCloseRequested: bar.ui.closeLauncher()
        }

        // Spans the full bar so its contents anchor to the true screen center.
        CenterSection {
            anchors.fill: parent
            rightWidth: rightSection.width
            media: bar.media
        }

        RightSection {
            id: rightSection

            anchors {
                right: parent.right
                verticalCenter: parent.verticalCenter
            }
        }
    }

    // --- Clipboard history drawer, occupying the reserved space right below the bar ---
    ClipboardPanel {
        id: clipboardPanel
        anchors {
            top: parent.top
            topMargin: Theme.barHeight
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }
        active: bar.clipboardDrawerOpen
        ui: bar.ui
        clipboard: bar.clipboard
    }
}
