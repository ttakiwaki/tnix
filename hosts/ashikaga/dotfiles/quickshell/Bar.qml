import Quickshell
import Quickshell.Wayland
import QtQuick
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

    readonly property string screenOverlay: ui.overlayScreenName === modelData.name ? ui.openOverlay : ""
    readonly property bool launcherSearchOpen: screenOverlay === "launcher"
    readonly property bool clipboardMenuOpen: screenOverlay === "clipboard"
    readonly property bool powerMenuOpen: screenOverlay === "pwr"
    readonly property bool musicMenuOpen: screenOverlay === "msc"
    readonly property bool commandMenuOpen: screenOverlay === "cmd"
    readonly property bool rightMenuOpen: powerMenuOpen || musicMenuOpen || commandMenuOpen

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    PanelWindow {
        screen: root.modelData

        anchors {
            top: true
            left: true
            right: true
        }

        exclusiveZone: Theme.barHeight
        implicitHeight: Theme.barHeight
        color: Theme.cBg

        WlrLayershell.namespace: "quickshell-bar"
        WlrLayershell.keyboardFocus: root.launcherSearchOpen
                                     ? WlrKeyboardFocus.Exclusive
                                     : WlrKeyboardFocus.None

        Item {
            id: barContent
            anchors.fill: parent
            readonly property real modeWidth: modeLabel.visible ? modeLabel.width + Theme.spaceSm : 0

            LeftSection {
                id: leftSection

                anchors {
                    left: parent.left
                    leftMargin: Theme.barPaddingX
                    verticalCenter: parent.verticalCenter
                }

                screenName: root.modelData.name
                maximumWidth: Math.max(0, parent.width - Theme.barPaddingX
                    - barContent.modeWidth - rightSection.width - Theme.spaceSm)
                searchOpen: root.launcherSearchOpen
                slotCommandMatch: root.ui.slotCommandFor(root.launcher.query) !== ""
                launcher: root.launcher
                onCloseRequested: root.ui.closeLauncher()
                onSubmitted: query => {
                    if (root.ui.runSlotCommand(query, root.modelData.name)) return;
                    root.launcher.launchBest();
                    root.ui.closeLauncher();
                }
            }

            Text {
                id: modeLabel
                anchors.left: leftSection.right
                anchors.leftMargin: Theme.spaceSm
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, 120)
                visible: !root.launcherSearchOpen && root.ui.focusedScreenName === root.modelData.name
                    && root.ui.bindingMode !== "" && root.ui.bindingMode !== "default"
                text: ":" + root.ui.bindingMode
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Theme.cAccent
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeBase
            }

            RightSection {
                id: rightSection
                anchors {
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                }

                date: clock.date
                slotCommand: root.ui.slotCommand
                active: root.screenOverlay === root.ui.slotCommand
                onToggleRequested: root.ui.toggleSlot(root.modelData.name)
            }
        }
    }

    // Zero exclusive zone keeps the menu below the bar without retiling windows.
    PanelWindow {
        screen: root.modelData
        visible: root.clipboardMenuOpen || root.rightMenuOpen

        anchors {
            top: true
            left: !root.rightMenuOpen
            right: root.rightMenuOpen
        }

        exclusiveZone: 0
        implicitWidth: Math.min(root.commandMenuOpen ? 248 : root.rightMenuOpen ? 192 : 460, root.modelData.width)
        implicitHeight: Math.min(
            root.commandMenuOpen ? commandPanel.implicitHeight
                : root.rightMenuOpen ? powerPanel.implicitHeight : clipboardPanel.implicitHeight,
            root.modelData.height - Theme.barHeight
        )
        color: Theme.cBg

        WlrLayershell.namespace: "quickshell-menu"
        WlrLayershell.keyboardFocus: visible
                                     ? WlrKeyboardFocus.Exclusive
                                     : WlrKeyboardFocus.None

        ClipboardPanel {
            id: clipboardPanel
            anchors.fill: parent
            active: root.clipboardMenuOpen
            ui: root.ui
            clipboard: root.clipboard
        }

        PowerPanel {
            id: powerPanel
            anchors.fill: parent
            active: root.powerMenuOpen
            ui: root.ui
        }

        MusicPanel {
            anchors.fill: parent
            active: root.musicMenuOpen
            media: root.media
            onCloseRequested: root.ui.closeMusic()
        }

        CommandPanel {
            id: commandPanel
            anchors.fill: parent
            active: root.commandMenuOpen
            onCloseRequested: root.ui.closeCommandCenter()
        }
    }
}
