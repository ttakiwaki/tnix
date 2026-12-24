import Quickshell
import Quickshell.Wayland
import QtQuick
import "sections"
import "services"

PanelWindow {
    id: bar

    property var modelData
    required property UiState ui
    required property Updates updates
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

    exclusiveZone: 40
    implicitHeight: 40
    color: "transparent"

    // Grab keyboard focus only while the in-bar search is open
    WlrLayershell.keyboardFocus: launcherSearchOpen
                                 ? WlrKeyboardFocus.Exclusive
                                 : WlrKeyboardFocus.None

    // Translucent Pywal Bar
    Rectangle {
        id: barBg
        anchors {
            fill: parent
            topMargin: 6
            leftMargin: 10
            rightMargin: 10
        }
        color: Theme.alpha(Theme.cBg, 0.75)
        radius: Theme.barRadius
        border.color: Theme.alpha(Theme.cAccent, 0.3)
        border.width: 1

        Behavior on color { ColorAnimation { duration: 250 } }
        Behavior on border.color { ColorAnimation { duration: 250 } }

        LeftSection {
            anchors {
                left: parent.left
                leftMargin: 10
                verticalCenter: parent.verticalCenter
            }

            screenName: bar.modelData.name
            searchOpen: bar.launcherSearchOpen
            launcher: bar.launcher
            onCloseRequested: bar.ui.closeLauncher()
        }

        CenterSection {
            anchors.fill: parent
            rightWidth: rightSection.width
            media: bar.media
        }

        RightSection {
            id: rightSection

            anchors {
                right: parent.right
                rightMargin: 10
                verticalCenter: parent.verticalCenter
            }

            updates: bar.updates
        }
    }
}
