import QtQuick
import ".."

// Hairline capsules growing symmetrically around the vertical centerline.
// Slots have fixed width so the title never shifts as the bars animate.
Row {
    id: root

    required property var bands
    property bool reverse: false

    readonly property int bandCount: 6

    spacing: 3
    height: 22
    anchors.verticalCenter: parent.verticalCenter

    function levelAt(index) {
        const i = reverse ? bandCount - 1 - index : index;
        return bands[i] ?? 0;
    }

    Repeater {
        model: root.bandCount

        Item {
            required property int index

            width: 2
            height: root.height

            readonly property real level: root.levelAt(index)

            Rectangle {
                anchors.centerIn: parent
                width: 2
                height: 2 + parent.level * 19
                radius: 1
                color: Theme.cAccent
                opacity: 0.25 + parent.level * 0.75

                Behavior on height { NumberAnimation { duration: Theme.motionCava } }
                Behavior on opacity { NumberAnimation { duration: Theme.motionCava } }
            }
        }
    }
}
