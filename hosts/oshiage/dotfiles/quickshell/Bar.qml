import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Effects
import "overlays"
import "sections"
import "services"

Scope {
    id: root

    property var modelData
    required property UiState ui
    required property Media media
    required property Launcher launcher
    required property Clipboard clipboard

    readonly property bool launcherSearchOpen: ui.launcherOpen
                                               && ui.focusedScreenName === modelData.name
    readonly property bool clipboardDrawerOpen: ui.clipboardOpen
                                                && ui.focusedScreenName === modelData.name
    readonly property bool powerDrawerOpen: ui.powerOpen
                                            && ui.focusedScreenName === modelData.name
    readonly property bool anyDrawerOpen: clipboardDrawerOpen || powerDrawerOpen
    readonly property int drawerHeight: 96

    // Fixed-height bar surface: never resizes when a drawer opens or closes,
    // so the bar ink stays completely stationary with zero bounce.
    PanelWindow {
        id: bar

        screen: root.modelData

        anchors {
            top: true
            left: true
            right: true
        }

        exclusiveZone: Theme.barHeight
        implicitHeight: Theme.barHeight
        color: "transparent"

        WlrLayershell.keyboardFocus: root.launcherSearchOpen
                                     ? WlrKeyboardFocus.Exclusive
                                     : WlrKeyboardFocus.None

        // Bare terminal-style ink that floats directly over the wallpaper.
        Item {
            id: barContent
            anchors {
                fill: parent
                leftMargin: Theme.barPaddingX
                rightMargin: Theme.barPaddingX
                topMargin: Theme.barPaddingY
                bottomMargin: Theme.barPaddingY
            }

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

                screenName: root.modelData.name
                searchOpen: root.launcherSearchOpen
                launcher: root.launcher
                onCloseRequested: root.ui.closeLauncher()
            }

            // Spans the full bar so its contents anchor to the true screen center.
            CenterSection {
                anchors.fill: parent
                rightWidth: rightSection.width
                media: root.media
            }

            RightSection {
                id: rightSection

                anchors {
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                }

                active: root.powerDrawerOpen
                onToggleRequested: root.ui.togglePower()
            }
        }
    }

    // Separate fixed-height drawer surface below the bar.
    // Respects the bar's exclusive zone so it sits cleanly at y = Theme.barHeight.
    PanelWindow {
        id: drawer

        screen: root.modelData
        visible: root.anyDrawerOpen

        anchors {
            top: true
            left: true
            right: true
        }

        exclusionMode: ExclusionMode.Normal
        exclusiveZone: root.anyDrawerOpen ? root.drawerHeight : 0
        implicitHeight: root.drawerHeight
        color: "transparent"

        WlrLayershell.namespace: "quickshell-drawer"
        WlrLayershell.keyboardFocus: root.anyDrawerOpen
                                     ? WlrKeyboardFocus.Exclusive
                                     : WlrKeyboardFocus.None

        ClipboardPanel {
            id: clipboardPanel
            anchors.fill: parent
            active: root.clipboardDrawerOpen
            ui: root.ui
            clipboard: root.clipboard
        }

        PowerPanel {
            id: powerPanel
            anchors.fill: parent
            active: root.powerDrawerOpen
            ui: root.ui
        }
    }
}
