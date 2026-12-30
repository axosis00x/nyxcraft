pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "../../components/material"
import "../../theme" as Palette

PickerPanel {
    id: root

    required property var service

    ipcTarget: "theme"
    icon: "palette"
    iconColor: Palette.Theme.accent
    placeholder: "Search themes"
    emptyText: "No themes match '" + query + "'"
    items: {
        var q = query.trim().toLowerCase();
        if (q === "")
            return service.themes;
        return service.themes.filter(n => n.toLowerCase().includes(q)).sort((a, b) => b.toLowerCase().startsWith(q) - a.toLowerCase().startsWith(q) || a.localeCompare(b));
    }

    onOpened: {
        service.refresh();
        selected = Math.max(0, items.indexOf(service.activeTheme));
    }
    onPicked: index => {
        service.apply(items[index]);
        close();
    }

    function kindOf(name) {
        return ({
                dynamic: "from wallpaper",
                transparent: "translucent"
            })[name] || "static";
    }

    row: PickerRow {
        id: row

        required property string modelData
        readonly property var palette: root.service.palettes[modelData] || ({})
        readonly property color base: palette.bg || Palette.Theme.surfaceContainerHighest
        readonly property color accent: palette.accent || Palette.Theme.accent

        current: modelData === root.service.activeTheme
        title: modelData
        subtitle: current ? "active" : root.kindOf(modelData)

        Item {
            Layout.preferredWidth: 30
            Layout.preferredHeight: 30
            Layout.alignment: Qt.AlignVCenter

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: "transparent"
                border.width: row.current ? 2 : 0
                border.color: row.accent
            }

            Item {
                anchors.fill: parent
                anchors.margins: row.current ? 3 : 0

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: row.base
                }

                Item {
                    x: parent.width / 2
                    width: parent.width / 2
                    height: parent.height
                    clip: true

                    Rectangle {
                        x: -parent.width
                        width: parent.width * 2
                        height: parent.height
                        radius: width / 2
                        color: row.accent
                    }
                }
            }
        }
    }

    StyledText {
        text: root.service.activeTheme
        color: Palette.Theme.textMuted
        font.family: Palette.Theme.fontMono
        font.pixelSize: Palette.Theme.fontSizeXs
        Layout.rightMargin: 8
    }
}
