import QtQuick
import "../../theme" as Palette

// Shuffle and repeat. Bare while off, so it doesn't read as another skip button;
// on, it turns into a tonal circle with a dot under the icon.
Item {
    id: root

    required property string icon
    property bool on: false
    signal clicked

    implicitWidth: 28
    implicitHeight: 28
    scale: mouse.pressed ? 0.88 : 1

    Behavior on scale {
        SpringMotion {
            fast: true
            bouncy: true
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Palette.Theme.accentTonal
        opacity: root.on ? 1 : 0
        scale: root.on ? 1 : 0.6

        Behavior on opacity {
            FadeMotion {}
        }
        Behavior on scale {
            SpringMotion {}
        }
    }

    StateLayer {
        radius: height / 2
        hovered: mouse.containsMouse
        pressed: mouse.pressed
    }

    Icon {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: root.on ? -2 : 0
        text: root.icon
        color: root.on ? Palette.Theme.accent : Palette.Theme.textMuted
        font.pixelSize: Palette.Theme.iconSizeSmall

        Behavior on anchors.verticalCenterOffset {
            SpringMotion {}
        }
        Behavior on color {
            ColorMotion {}
        }
    }

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 4
        width: 3
        height: 3
        radius: 1.5
        color: Palette.Theme.accent
        scale: root.on ? 1 : 0

        Behavior on scale {
            SpringMotion {}
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
