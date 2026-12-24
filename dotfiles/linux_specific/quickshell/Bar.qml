import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Effects
import "sections"
import "services"

PanelWindow {
    id: bar

    property var modelData
    required property UiState ui
    required property Media media
    required property Launcher launcher

    readonly property bool launcherSearchOpen: ui.launcherOpen
                                               && ui.focusedScreenName === modelData.name

    screen: modelData

    anchors {
        top: true
        left: true
        right: true
    }

    exclusiveZone: Theme.barHeight
    implicitHeight: Theme.barHeight
    color: "transparent"

    // Grab keyboard focus only while the in-bar search is open
    WlrLayershell.keyboardFocus: launcherSearchOpen
                                 ? WlrKeyboardFocus.Exclusive
                                 : WlrKeyboardFocus.None

    // Bare terminal-style ink that floats directly over the wallpaper.
    Item {
        id: barContent
        anchors.fill: parent
        anchors.leftMargin: Theme.barPaddingX
        anchors.rightMargin: Theme.barPaddingX
        anchors.topMargin: Theme.barPaddingY
        anchors.bottomMargin: Theme.barPaddingY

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
}
