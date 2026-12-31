import QtQuick
import Quickshell.Widgets
import "../../components/material"
import "../../theme" as Palette

// One slanted card of the wallpaper picker. The picture keeps its size while the
// card opens and closes around it, so nothing is decoded or scaled again.
Item {
    id: root

    required property url preview
    required property bool selected
    required property bool active
    // 0 when this card is in the middle, 1 or more when it is folded.
    required property real distance
    required property real openWidth
    property real slant: -0.18

    signal clicked

    readonly property matrix4x4 skew: Qt.matrix4x4(1, slant, 0, -slant * height / 2, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)
    readonly property matrix4x4 unskew: Qt.matrix4x4(1, -slant, 0, slant * height / 2, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)

    ClippingRectangle {
        id: card
        anchors.fill: parent
        radius: Palette.Theme.radiusLarge
        color: Palette.Theme.surfaceContainerHigh
        antialiasing: true
        transform: Matrix4x4 {
            matrix: root.skew
        }

        Image {
            anchors.centerIn: parent
            width: root.openWidth + Math.abs(root.slant) * height
            height: root.height
            source: root.preview
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            opacity: status === Image.Ready ? 1 : 0
            transform: Matrix4x4 {
                matrix: root.unskew
            }

            Behavior on opacity {
                FadeMotion {
                    fast: false
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            color: Palette.Theme.surfaceSolid
            opacity: 0.45 * Math.min(1, root.distance)
        }

        StateLayer {
            hovered: mouse.containsMouse
            pressed: mouse.pressed
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: card.radius
        color: "transparent"
        antialiasing: true
        border.width: 2
        border.color: Palette.Theme.accent
        opacity: root.selected ? 1 : 0
        transform: Matrix4x4 {
            matrix: root.skew
        }

        Behavior on opacity {
            FadeMotion {}
        }
    }

    CheckBadge {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Palette.Theme.spacingSmall
        visible: root.active
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
