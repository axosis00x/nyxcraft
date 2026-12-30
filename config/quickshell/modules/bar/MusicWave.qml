import QtQuick
import "../../services"
import "../../theme" as Palette

Item {
    id: root

    property bool active: true
    property int barCount: 14

    implicitWidth: 110
    implicitHeight: 18

    AudioListener {
        id: feed
        active: root.active
    }

    Row {
        id: barRow
        anchors.centerIn: parent
        spacing: 3

        Repeater {
            model: root.barCount

            Item {
                id: slot
                required property int index

                // Whole steps, so a bar that barely moves causes no repaint.
                readonly property real level: Math.round((feed.levels[Math.floor(index * feed.levels.length / root.barCount)] || 0.05) * 9) / 9

                width: Math.max(2, (root.width - barRow.spacing * (root.barCount - 1)) / root.barCount)
                height: root.height

                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width
                    height: Math.max(3, slot.level * root.height)
                    radius: width / 2
                    color: Palette.Theme.accent
                    opacity: 0.45 + slot.level * 0.55
                }
            }
        }
    }
}
