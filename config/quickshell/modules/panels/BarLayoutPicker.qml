pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "../../components/material"
import "../../theme" as Palette

PickerPanel {
    id: root

    required property var service

    readonly property var allOptions: [
        {
            value: "top",
            label: "Top",
            desc: "Horizontal strip along the top edge"
        },
        {
            value: "compact",
            label: "Compact",
            desc: "Everything gathered in the top centre"
        },
        {
            value: "left",
            label: "Left",
            desc: "Vertical bar along the left edge"
        }
    ]

    ipcTarget: "barlayout"
    icon: "view_quilt"
    iconColor: Palette.Theme.accent
    placeholder: "Search bar styles"
    emptyText: "No bar styles match '" + query + "'"
    itemKey: "value"
    items: {
        var q = query.trim().toLowerCase();
        if (q === "")
            return allOptions;
        return allOptions.filter(o => o.label.toLowerCase().includes(q) || o.desc.toLowerCase().includes(q)).sort((a, b) => b.label.toLowerCase().startsWith(q) - a.label.toLowerCase().startsWith(q));
    }

    onOpened: selected = Math.max(0, items.findIndex(o => o.value === service.style))
    onPicked: index => {
        service.setStyle(items[index].value);
        close();
    }

    row: PickerRow {
        id: row

        required property var modelData

        current: modelData.value === root.service.style
        title: modelData.label
        subtitle: current ? "active" : modelData.desc

        LayoutPreview {
            style: row.modelData.value
            active: row.current
        }
    }

    StyledText {
        text: root.service.style
        color: Palette.Theme.textMuted
        font.family: Palette.Theme.fontMono
        font.pixelSize: Palette.Theme.fontSizeXs
        Layout.rightMargin: 8
    }

    component LayoutPreview: Item {
        id: preview

        property string style: "top"
        property bool active: false

        implicitWidth: 40
        implicitHeight: 30

        Rectangle {
            anchors.fill: parent
            radius: Palette.Theme.radiusXs + 2
            color: "transparent"
            border.width: preview.active ? 2 : 0
            border.color: Palette.Theme.accent
        }

        Rectangle {
            id: screen
            anchors.fill: parent
            anchors.margins: preview.active ? 3 : 0
            radius: Palette.Theme.radiusXs
            color: Palette.Theme.surfaceContainerHighest

            Behavior on anchors.margins {
                SpringMotion {
                    fast: true
                }
            }

            Rectangle {
                color: Palette.Theme.accent
                radius: 1.5
                x: preview.style === "left" ? 3 : (preview.style === "compact" ? parent.width * 0.3 : 3)
                y: 3
                width: preview.style === "left" ? 4 : (preview.style === "compact" ? parent.width * 0.4 : parent.width - 6)
                height: preview.style === "left" ? parent.height - 6 : 4
            }
        }
    }

    Timer {
        id: closeTimer
        interval: Palette.Theme.motionFast
        onTriggered: root.visible = false
    }
    Keys.onPressed: event => root.handleKey(event)
}
