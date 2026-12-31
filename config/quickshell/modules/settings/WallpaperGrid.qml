pragma ComponentBehavior: Bound

import Quickshell.Widgets
import QtQuick
import "../../components/material"
import "../../theme" as Palette

Item {
    id: root

    required property var service

    readonly property string dir: service ? service.wallpaperDir : ""
    readonly property var wallpapers: service ? service.wallpapers : []

    readonly property int columns: 3
    readonly property real thumbWidth: (width - grid.spacing * (columns - 1)) / columns

    implicitHeight: wallpapers.length > 0 ? grid.implicitHeight : 48

    Component.onCompleted: {
        service.readWallpapers();
        service.refreshWallpaper();
    }

    StyledText {
        anchors.centerIn: parent
        visible: root.wallpapers.length === 0
        text: root.dir === "" ? "No active theme" : "No wallpapers in " + root.dir
        color: Palette.Theme.textMuted
        font.pixelSize: Palette.Theme.fontSizeSmall
    }

    Grid {
        id: grid
        width: parent.width
        columns: root.columns
        spacing: Palette.Theme.spacingSmall

        Repeater {
            model: root.wallpapers

            delegate: Item {
                id: thumb

                required property string modelData

                readonly property bool active: modelData === root.service.currentWallpaper

                width: root.thumbWidth
                height: Math.round(width * 9 / 16)
                scale: mouse.pressed ? 0.95 : 1

                Behavior on scale {
                    SpringMotion {
                        fast: true
                    }
                }

                ClippingRectangle {
                    id: frame
                    anchors.fill: parent
                    radius: thumb.active ? Palette.Theme.radiusLarge : Palette.Theme.radiusMedium
                    color: Palette.Theme.surfaceContainer

                    Behavior on radius {
                        SpringMotion {}
                    }

                    Image {
                        anchors.fill: parent
                        source: root.service.previewOf(thumb.modelData)
                        sourceSize.width: 360
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        smooth: true
                        cache: true
                    }

                    StateLayer {
                        radius: frame.radius
                        hovered: mouse.containsMouse
                        pressed: mouse.pressed
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: frame.radius
                    color: "transparent"
                    border.width: thumb.active ? 2 : 0
                    border.color: Palette.Theme.accent

                    Behavior on border.width {
                        FadeMotion {}
                    }
                }

                CheckBadge {
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: 8
                    visible: thumb.active
                }

                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.service.setWallpaper(thumb.modelData)
                }
            }
        }
    }
}
