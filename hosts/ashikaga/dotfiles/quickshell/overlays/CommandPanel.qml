import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Services.Pipewire
import QtQuick
import ".."

FocusScope {
    id: root

    required property bool active
    signal closeRequested

    readonly property int rowHeight: 34
    readonly property NetworkDevice wifiDevice: Networking.devices.values.find(device => device.type === DeviceType.Wifi) ?? null
    readonly property Network wifiNetwork: wifiDevice?.networks.values.find(network => network.connected) ?? null
    readonly property bool wifiAvailable: wifiDevice !== null && Networking.wifiHardwareEnabled
    readonly property BluetoothAdapter bluetoothAdapter: Bluetooth.defaultAdapter
    readonly property PwNodeAudio sinkAudio: Pipewire.defaultAudioSink?.ready ? Pipewire.defaultAudioSink.audio : null
    readonly property int brightnessPercent: maxBrightness > 0 ? Math.round(brightnessValue * 100 / maxBrightness) : -1
    readonly property string loginSession: Quickshell.env("XDG_SESSION_ID") ?? ""
    property string backlightSession: ""
    property string backlightDevice: ""
    property int brightnessValue: 0
    property int maxBrightness: 0
    property string brightnessError: ""
    property int selectedIndex: 1

    readonly property var settings: [
        {
            label: "Wi-Fi",
            value: !wifiDevice ? "unavailable" : !wifiAvailable ? "blocked" : Networking.wifiEnabled ? "on" : "off",
            available: wifiAvailable,
            run: () => { Networking.wifiEnabled = !Networking.wifiEnabled; }
        },
        {
            label: "Network",
            value: wifiNetwork?.name || (Networking.wifiEnabled ? "choose…" : "Wi-Fi off"),
            available: wifiAvailable && Networking.wifiEnabled,
            run: () => {
                root.closeRequested();
                Quickshell.execDetached(["foot", "nmtui", "connect"]);
            }
        },
        {
            label: "Bluetooth",
            value: !bluetoothAdapter ? "unavailable"
                : bluetoothAdapter.state === BluetoothAdapterState.Blocked ? "blocked"
                : bluetoothAdapter.enabled ? "on" : "off",
            available: bluetoothAdapter?.state === BluetoothAdapterState.Enabled
                || bluetoothAdapter?.state === BluetoothAdapterState.Disabled,
            run: () => { root.bluetoothAdapter.enabled = !root.bluetoothAdapter.enabled; }
        },
        {
            label: "BT devices",
            value: bluetoothAdapter?.devices.values.find(device => device.connected)?.name || "open…",
            available: bluetoothAdapter !== null,
            run: () => {
                root.closeRequested();
                Quickshell.execDetached(["sh", "-c",
                    "if command -v blueman-manager >/dev/null 2>&1; then exec env GTK_THEME=Adwaita:dark blueman-manager; fi; exec foot --app-id=quickshell-bluetooth bluetoothctl"]);
            }
        },
        {
            label: "Volume",
            value: !sinkAudio ? "unavailable" : sinkAudio.muted ? "muted" : Math.round(sinkAudio.volume * 100) + "%",
            available: sinkAudio !== null,
            run: () => { root.sinkAudio.muted = !root.sinkAudio.muted; },
            adjust: direction => {
                root.sinkAudio.volume = Math.max(0, Math.min(1, root.sinkAudio.volume + direction * 0.05));
            }
        },
        {
            label: "Brightness",
            value: brightnessPercent < 0 ? "unavailable" : brightnessPercent + "%",
            available: brightnessPercent >= 0 && backlightSession !== "",
            adjust: direction => root.adjustBacklight(direction)
        }
    ]

    implicitHeight: header.height + settings.length * rowHeight + footer.height
    visible: active
    focus: active

    function activate(index: int) {
        const setting = settings[index];
        if (!setting.available) return;
        selectedIndex = index;
        if (setting.run) setting.run();
    }

    function adjust(index: int, direction: int) {
        const setting = settings[index];
        if (!setting.available || !setting.adjust) return;
        selectedIndex = index;
        setting.adjust(direction);
    }

    function adjustBacklight(direction: int) {
        if (brightnessWrite.running) return;
        const value = Math.max(2, Math.min(maxBrightness, brightnessValue + direction * Math.round(maxBrightness * 0.05)));
        brightnessError = "";
        brightnessWrite.command = [
            "busctl", "--system", "call", "org.freedesktop.login1", backlightSession,
            "org.freedesktop.login1.Session", "SetBrightness", "ssu", "backlight", backlightDevice, String(value)
        ];
        brightnessWrite.running = true;
    }

    onActiveChanged: {
        if (!active) return;
        selectedIndex = 1;
        brightnessError = "";
        if (loginSession && !backlightSession) sessionLookup.running = true;
        Qt.callLater(() => {
            if (root.active) root.forceActiveFocus();
        });
    }

    Keys.onEscapePressed: root.closeRequested()
    Keys.onUpPressed: root.selectedIndex = Math.max(0, root.selectedIndex - 1)
    Keys.onDownPressed: root.selectedIndex = Math.min(root.settings.length - 1, root.selectedIndex + 1)
    Keys.onLeftPressed: root.adjust(root.selectedIndex, -1)
    Keys.onRightPressed: root.adjust(root.selectedIndex, 1)
    Keys.onReturnPressed: event => {
        if (!event.isAutoRepeat) root.activate(root.selectedIndex);
    }
    Keys.onEnterPressed: event => {
        if (!event.isAutoRepeat) root.activate(root.selectedIndex);
    }

    PwObjectTracker {
        objects: root.active && Pipewire.defaultAudioSink ? [Pipewire.defaultAudioSink] : []
    }

    Timer {
        interval: 2000
        repeat: true
        triggeredOnStart: true
        running: root.active
        onTriggered: {
            if (!brightnessWrite.running) brightnessRead.running = true;
        }
    }

    Process {
        id: sessionLookup
        command: [
            "busctl", "--system", "--json=short", "call", "org.freedesktop.login1", "/org/freedesktop/login1",
            "org.freedesktop.login1.Manager", "GetSession", "s", root.loginSession
        ]
        stdout: SplitParser {
            onRead: line => {
                const session = JSON.parse(line);
                if (session.type === "o") root.backlightSession = session.data[0];
            }
        }
    }

    Process {
        id: brightnessRead
        command: ["brightnessctl", "-m", "-c", "backlight"]
        stdout: SplitParser {
            onRead: line => {
                const fields = line.split(",");
                if (fields.length !== 5 || fields[1] !== "backlight") return;
                root.backlightDevice = fields[0];
                root.brightnessValue = Number(fields[2]);
                root.maxBrightness = Number(fields[4]);
            }
        }
        onExited: exitCode => {
            if (exitCode) root.maxBrightness = 0;
        }
    }

    // Ask logind to set the active seat's backlight rather than writing sysfs directly.
    Process {
        id: brightnessWrite
        onExited: exitCode => {
            if (exitCode) root.brightnessError = "Could not change brightness";
            if (root.active) brightnessRead.running = true;
        }
    }

    Text {
        id: header
        width: parent.width
        height: 34
        leftPadding: Theme.spaceMd
        verticalAlignment: Text.AlignVCenter
        text: ":cmd"
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeBase
        font.bold: true
        color: Theme.cAccent
    }

    ListView {
        id: list
        anchors {
            top: header.bottom
            bottom: footer.top
            left: parent.left
            right: parent.right
        }
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        keyNavigationEnabled: false
        model: root.settings.length
        currentIndex: root.selectedIndex

        delegate: Rectangle {
            id: row
            required property int index
            readonly property var setting: root.settings[index]
            readonly property bool selected: ListView.isCurrentItem

            width: list.width
            height: root.rowHeight
            color: selected ? Theme.cAccent : rowMouse.containsMouse ? Theme.alpha(Theme.cFg, 0.08) : "transparent"

            Text {
                id: label
                anchors.left: parent.left
                anchors.leftMargin: Theme.spaceMd
                anchors.verticalCenter: parent.verticalCenter
                text: row.setting.label
                color: row.selected ? Theme.cBg : Theme.cFg
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeBase
            }

            Text {
                anchors {
                    left: label.right
                    leftMargin: Theme.spaceSm
                    right: adjustments.left
                    rightMargin: Theme.spaceMd
                    verticalCenter: parent.verticalCenter
                }
                horizontalAlignment: Text.AlignRight
                text: row.setting.value
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: row.selected ? Theme.cBg : row.setting.available ? Theme.cTextMuted : Theme.cTextDim
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSm
            }

            MouseArea {
                id: rowMouse
                anchors.fill: parent
                enabled: row.setting.available
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.activate(row.index)
            }

            Row {
                id: adjustments
                anchors.right: parent.right
                anchors.rightMargin: visible ? Theme.spaceSm : 0
                anchors.verticalCenter: parent.verticalCenter
                visible: !!row.setting.adjust && row.setting.available
                width: visible ? implicitWidth : 0
                spacing: Theme.spaceXs

                Repeater {
                    model: [-1, 1]

                    Rectangle {
                        required property int modelData
                        width: 22
                        height: 22
                        color: Theme.alpha(row.selected ? Theme.cBg : Theme.cFg, adjustMouse.containsMouse ? 0.20 : 0.08)

                        Text {
                            anchors.centerIn: parent
                            text: parent.modelData < 0 ? "−" : "+"
                            color: row.selected ? Theme.cBg : Theme.cFg
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeBase
                        }

                        MouseArea {
                            id: adjustMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.adjust(row.index, parent.modelData)
                        }
                    }
                }
            }
        }
    }

    Text {
        id: footer
        anchors.bottom: parent.bottom
        width: parent.width
        height: 31
        leftPadding: Theme.spaceMd
        rightPadding: Theme.spaceMd
        verticalAlignment: Text.AlignVCenter
        text: root.brightnessError || "↑↓ move   ←→ adjust   ↵ run"
        elide: Text.ElideRight
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSm
        color: root.brightnessError ? Theme.cAccent : Theme.cTextMuted
    }
}
