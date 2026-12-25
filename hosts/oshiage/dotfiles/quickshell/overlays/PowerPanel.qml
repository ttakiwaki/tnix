import Quickshell
import QtQuick
import QtQuick.Effects
import ".."
import "../services"

// --- POWER MENU: full-width bare-ink action strip (mirrors ClipboardPanel.qml) ---
FocusScope {
    id: root

    required property bool active
    required property UiState ui

    readonly property int verticalPad: 10
    readonly property int colSpacing: 12
    readonly property int tileBottomGap: 6
    readonly property real innerWidth: Math.max(0, root.width - Theme.barPaddingX * 2)
    readonly property real colWidth: actions.length > 0
                                     ? Math.max(80, Math.floor((innerWidth - colSpacing * (actions.length - 1)) / actions.length))
                                     : 0

    property int selectedIndex: 0

    readonly property var actions: [
        { label: "lock",      icon: "󰌾", cmd: ["sh", "-c", "pidof hyprlock || hyprlock --grace 0"] },
        { label: "suspend",   icon: "󰤄", cmd: ["systemctl", "suspend"] },
        { label: "hibernate", icon: "󰒲", cmd: ["systemctl", "hibernate"] },
        { label: "logout",    icon: "󰍃", cmd: ["sh", "-c", '[ -n "$XDG_SESSION_ID" ] && loginctl terminate-session "$XDG_SESSION_ID" || hyprctl dispatch exit'] },
        { label: "reboot",    icon: "󰑓", cmd: ["systemctl", "reboot"] },
        { label: "shutdown",  icon: "󰐥", cmd: ["systemctl", "poweroff"] }
    ]

    function moveSelection(delta) {
        const maxIdx = root.actions.length - 1;
        if (maxIdx < 0) return;
        let i = root.selectedIndex + delta;
        if (i < 0) i = maxIdx;
        if (i > maxIdx) i = 0;
        root.selectedIndex = i;
    }

    function runAction(index) {
        if (index < 0 || index >= root.actions.length) return;
        const cmd = root.actions[index].cmd;
        root.ui.closePower();
        Quickshell.execDetached(cmd);
    }

    visible: active
    opacity: 1.0
    focus: active

    onActiveChanged: {
        if (!active) return;
        root.selectedIndex = 0;
        openAnim.restart();
        Qt.callLater(function () {
            if (root.active) root.forceActiveFocus();
        });
    }

    Keys.onEscapePressed: root.ui.closePower()
    Keys.onReturnPressed: root.runAction(root.selectedIndex)
    Keys.onEnterPressed: root.runAction(root.selectedIndex)
    Keys.onRightPressed: root.moveSelection(1)
    Keys.onLeftPressed: root.moveSelection(-1)
    Keys.onDownPressed: root.moveSelection(1)
    Keys.onUpPressed: root.moveSelection(-1)
    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_L || event.key === Qt.Key_J) {
            root.moveSelection(1);
            event.accepted = true;
        } else if (event.key === Qt.Key_H || event.key === Qt.Key_K) {
            root.moveSelection(-1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Home) {
            root.selectedIndex = 0;
            event.accepted = true;
        } else if (event.key === Qt.Key_End) {
            root.selectedIndex = root.actions.length - 1;
            event.accepted = true;
        }
    }

    NumberAnimation {
        id: openAnim
        target: root
        property: "opacity"
        from: 0.0
        to: 1.0
        duration: Theme.motionFast
        easing.type: Easing.OutCubic
    }

    WheelHandler {
        onWheel: function (event) {
            const delta = event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x;
            if (delta < 0) root.moveSelection(1);
            else if (delta > 0) root.moveSelection(-1);
        }
    }

    // --- Ink layer: edge-to-edge action tiles with Bar.qml's soft pywal halo ---
    Item {
        id: inkLayer
        anchors.fill: parent
        anchors.leftMargin: Theme.barPaddingX
        anchors.rightMargin: Theme.barPaddingX
        anchors.topMargin: root.verticalPad
        anchors.bottomMargin: root.verticalPad

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Theme.cInkShadow
            shadowBlur: Theme.inkShadowBlur
            shadowHorizontalOffset: 0
            shadowVerticalOffset: Theme.inkShadowOffsetY
        }

        Row {
            anchors.fill: parent
            spacing: root.colSpacing

            Repeater {
                model: root.actions

                Item {
                    id: tile
                    required property var modelData
                    required property int index

                    readonly property bool isCurrent: index === root.selectedIndex
                    readonly property bool isHovered: tileHover.hovered

                    width: root.colWidth
                    height: parent.height

                    HoverHandler {
                        id: tileHover
                    }

                    // Soft surface wash matching ClipboardPanel.qml
                    Rectangle {
                        anchors {
                            top: parent.top
                            left: parent.left
                            right: parent.right
                            bottom: parent.bottom
                            bottomMargin: root.tileBottomGap
                        }
                        color: tile.isCurrent
                               ? Theme.alpha(Theme.cAccent, 0.10)
                               : (tile.isHovered ? Theme.alpha(Theme.cFg, 0.06) : Theme.alpha(Theme.cFg, 0.03))

                        Behavior on color { ColorAnimation { duration: Theme.motionFast } }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.runAction(tile.index)
                    }

                    Column {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -root.tileBottomGap / 2
                        spacing: Theme.spaceXs

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: tile.modelData.icon
                            color: tile.isCurrent || tile.isHovered ? Theme.cAccent : Theme.cTextMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeXl

                            Behavior on color { ColorAnimation { duration: Theme.motionFast } }
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: tile.modelData.label
                            color: tile.isCurrent || tile.isHovered ? Theme.cFg : Theme.cTextMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSm

                            Behavior on color { ColorAnimation { duration: Theme.motionFast } }
                        }
                    }

                    // Full-width bottom active marker (echoes Bar.qml / ClipboardPanel.qml)
                    Rectangle {
                        anchors {
                            left: parent.left
                            right: parent.right
                            bottom: parent.bottom
                        }
                        height: 2
                        radius: Theme.radiusHairline
                        color: Theme.cAccent
                        opacity: tile.isCurrent ? 1.0 : 0.0

                        Behavior on opacity { NumberAnimation { duration: Theme.motionFast } }
                    }
                }
            }
        }
    }
}
