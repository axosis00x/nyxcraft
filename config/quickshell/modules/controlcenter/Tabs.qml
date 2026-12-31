import QtQuick
import "../../components/material"
import "../../theme" as Palette

Item {
    id: root

    property var tabs: []
    property int current: 0
    signal picked(int index)

    implicitHeight: 38
    readonly property real tabContentWidth: {
        var total = 0;
        for (var i = 0; i < repeater.count; i++) {
            var slot = repeater.itemAt(i);
            if (slot)
                total += slot.width;
        }
        return total;
    }
    readonly property real tabGap: Math.max(0, (row.width - tabContentWidth) / (tabs.length + 1))
    function tabContentWidthBefore(index) {
        var total = 0;
        for (var i = 0; i < index; i++) {
            var slot = repeater.itemAt(i);
            if (slot)
                total += slot.width;
        }
        return total;
    }

    Item {
        id: row
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: divider.top

        Repeater {
            id: repeater
            model: root.tabs

            Item {
                id: slot
                required property var modelData
                required property int index
                readonly property alias tab: tab

                x: root.tabGap * (index + 1) + root.tabContentWidthBefore(index)
                width: tab.implicitWidth
                anchors.top: parent.top
                anchors.bottom: parent.bottom

                Item {
                    id: tab
                    readonly property bool selected: slot.index === root.current
                    readonly property color ink: selected ? Palette.Theme.accent : (mouse.containsMouse ? Palette.Theme.textPrimary : Palette.Theme.textMuted)

                    implicitWidth: content.implicitWidth
                    anchors.fill: parent

                    Row {
                        id: content
                        anchors.centerIn: parent
                        spacing: 5

                        Icon {
                            anchors.verticalCenter: parent.verticalCenter
                            text: slot.modelData.icon
                            color: tab.ink
                            font.pixelSize: Palette.Theme.iconSizeSmall

                            Behavior on color {
                                ColorMotion {}
                            }
                        }

                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: slot.modelData.label
                            color: tab.ink
                            font.pixelSize: Palette.Theme.fontSizeSmall
                            font.weight: tab.selected ? Font.DemiBold : Font.Medium

                            Behavior on color {
                                ColorMotion {}
                            }
                        }
                    }

                    MouseArea {
                        id: mouse
                        anchors.fill: parent
                        anchors.margins: -6
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.picked(slot.index)
                    }
                }
            }
        }
    }

    Rectangle {
        id: divider
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 16
        anchors.rightMargin: 16
        anchors.bottom: parent.bottom
        height: 1
        color: Palette.Theme.outlineSoft
    }

    SlidingMarker {
        readonly property Item target: repeater.count > root.current ? repeater.itemAt(root.current) : null

        from: target ? row.x + target.x + target.tab.x : 0
        to: target ? from + target.tab.width : 0
        height: 3
        anchors.bottom: parent.bottom
        anchors.bottomMargin: -1
    }
}
