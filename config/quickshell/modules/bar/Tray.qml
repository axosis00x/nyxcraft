import Quickshell.Services.SystemTray
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../../components/material"
import "../../theme" as Palette

GridLayout {
    id: root

    property bool vertical: false
    property real cellSize: 24
    property real cellRadius: Palette.Theme.radiusSmall - 3

    columns: vertical ? 1 : 999
    rowSpacing: 0
    columnSpacing: 0

    TrayMenu {
        id: trayMenu
        vertical: root.vertical
    }

    Repeater {
        model: SystemTray.items

        delegate: Item {
            id: trayIcon
            required property SystemTrayItem modelData
            readonly property bool menuOpen: trayMenu.shown && trayMenu.icon === trayIcon

            implicitWidth: root.cellSize
            implicitHeight: root.cellSize
            Layout.alignment: Qt.AlignCenter

            IconImage {
                anchors.centerIn: parent
                implicitSize: 16
                source: trayIcon.modelData.icon
                smooth: true
                mipmap: true
            }

            StateLayer {
                radius: root.cellRadius
                hovered: ma.containsMouse || trayIcon.menuOpen
                pressed: ma.pressed
            }

            MouseArea {
                id: ma
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton

                onClicked: mouse => {
                    var item = trayIcon.modelData;
                    if (mouse.button === Qt.MiddleButton)
                        item.secondaryActivate();
                    else if (item.hasMenu && (mouse.button === Qt.RightButton || item.onlyMenu))
                        trayMenu.toggle(trayIcon, item);
                    else if (mouse.button === Qt.LeftButton)
                        item.activate();
                }
            }

            ToolTip {
                visible: ma.containsMouse && !trayIcon.menuOpen && trayIcon.modelData.tooltipTitle !== ""
                text: {
                    var t = trayIcon.modelData.tooltipTitle;
                    var d = trayIcon.modelData.tooltipDescription;
                    return d !== "" ? t + "\n" + d : t;
                }
                delay: 600
                font.family: Palette.Theme.fontMono
                font.pixelSize: Palette.Theme.fontSizeXs
            }
        }
    }
}
