import QtQuick
import "../../components/material"
import "../../theme" as Palette

Item {
    id: root

    required property var dock

    anchors.fill: parent

    readonly property bool menuVisible: dock.visible && dock.menuItem !== null && dock.menuCell !== null
    readonly property alias menuRect: menu

    readonly property point hoverPoint: dock.hoverCell ? dock.hoverCell.mapToItem(root, dock.hoverCell.width / 2, 0) : Qt.point(0, 0)
    readonly property point menuPoint: dock.menuCell ? dock.menuCell.mapToItem(root, dock.menuCell.width / 2, 0) : Qt.point(0, 0)

    component MenuRow: Item {
        id: row

        property string label: ""
        signal triggered

        readonly property bool hovered: rowMouse.containsMouse

        implicitWidth: 168
        implicitHeight: 30

        StateLayer {
            radius: Palette.Theme.radiusSmall
            pressed: rowMouse.pressed
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: 10
            text: row.label
            font.family: Palette.Theme.fontMono
            font.pixelSize: Palette.Theme.fontSizeXs
        }

        MouseArea {
            id: rowMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: row.triggered()
        }
    }

    Rectangle {
        id: tip

        visible: root.dock.visible && root.dock.hoverItem !== null && !root.menuVisible
        width: tipText.implicitWidth + 20
        readonly property real configuredRadius: Palette.Theme.radiusSmall

        height: 26 + Math.max(0, configuredRadius - 13)
        radius: Math.min(configuredRadius, height / 2)
        x: Math.max(6, Math.min(root.width - width - 6, root.hoverPoint.x - width / 2))
        y: root.hoverPoint.y - height - 16
        color: Palette.Theme.surfaceContainer
        border.width: 1
        border.color: Palette.Theme.outlineVariant

        StyledText {
            id: tipText
            anchors.centerIn: parent
            text: root.dock.hoverItem ? root.dock.hoverItem.name : ""
            font.family: Palette.Theme.fontMono
            font.pixelSize: Palette.Theme.fontSizeXs
        }
    }

    Rectangle {
        id: menu

        readonly property var item: root.dock.menuItem

        visible: root.menuVisible
        width: 184
        height: menuColumn.implicitHeight + 16
        radius: Palette.Theme.radiusMedium
        x: Math.max(6, Math.min(root.width - width - 6, root.menuPoint.x - width / 2))
        y: Math.max(4, root.menuPoint.y - height - 16)
        color: Palette.Theme.surfaceContainer
        border.width: 1
        border.color: Palette.Theme.outlineVariant

        property Item hoveredRow: null

        function trackHover(row, on) {
            if (on)
                hoveredRow = row;
            else if (hoveredRow === row)
                hoveredRow = null;
        }

        HoverHandler {
            onHoveredChanged: root.dock.holdMenu(hovered)
        }

        MovingHighlight {
            target: menu.hoveredRow
            radius: Palette.Theme.radiusSmall
            color: Palette.Theme.surfaceContainerHighest
        }

        Column {
            id: menuColumn
            anchors.fill: parent
            anchors.margins: 8
            spacing: 2

            StyledText {
                width: parent.width
                leftPadding: 10
                bottomPadding: 4
                text: menu.item ? menu.item.name : ""
                color: Palette.Theme.textMuted
                font.family: Palette.Theme.fontMono
                font.pixelSize: Palette.Theme.fontSizeXs
                elide: Text.ElideRight
            }

            MenuRow {
                width: parent.width
                onHoveredChanged: menu.trackHover(this, hovered)
                visible: menu.item !== null && menu.item.windows.length > 0 && menu.item.entry !== null
                height: visible ? implicitHeight : 0
                label: "New window"
                onTriggered: {
                    root.dock.launch(menu.item);
                    root.dock.closeMenu();
                }
            }

            MenuRow {
                width: parent.width
                onHoveredChanged: menu.trackHover(this, hovered)
                visible: menu.item !== null && menu.item.id !== ""
                height: visible ? implicitHeight : 0
                label: menu.item && menu.item.pinned ? "Unpin from dock" : "Pin to dock"
                onTriggered: {
                    if (root.dock.widgetsService && menu.item)
                        root.dock.widgetsService.togglePin(menu.item.id);
                    root.dock.closeMenu();
                }
            }

            MenuRow {
                width: parent.width
                onHoveredChanged: menu.trackHover(this, hovered)
                visible: menu.item !== null && menu.item.windows.length > 0
                height: visible ? implicitHeight : 0
                label: menu.item && menu.item.windows.length > 1 ? "Close all windows" : "Close window"
                onTriggered: {
                    if (menu.item) {
                        for (var i = 0; i < menu.item.windows.length; i++)
                            menu.item.windows[i].close();
                    }
                    root.dock.closeMenu();
                }
            }
        }
    }
}
