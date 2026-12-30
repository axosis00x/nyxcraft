import QtQuick
import "../../components/material"
import "../../theme" as Palette

Capsule {
    id: root

    required property var bar

    implicitWidth: 30
    implicitHeight: 30

    scale: launcherButtonHover.pressed ? 0.88 : 1
    Behavior on scale {
        SpringMotion {
            fast: true
        }
    }

    StateLayer {
        radius: root.radius
        hovered: launcherButtonHover.containsMouse
        pressed: launcherButtonHover.pressed
    }

    Logo {
        anchors.centerIn: parent
    }

    MouseArea {
        id: launcherButtonHover
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.bar.launcher.toggle()
    }
}
