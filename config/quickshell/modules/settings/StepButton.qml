import QtQuick
import "../../components/material"
import "../../theme" as Palette

// The - and + at the ends of a settings slider. Repeats while held.
Item {
    id: root

    property string icon: "add"
    signal step

    implicitWidth: 28
    implicitHeight: 28
    opacity: enabled ? 1 : 0.38

    StateLayer {
        radius: root.height / 2
        hovered: root.enabled && mouse.containsMouse
        pressed: mouse.pressed
    }

    Icon {
        anchors.centerIn: parent
        text: root.icon
        color: Palette.Theme.textSecondary
        font.pixelSize: Palette.Theme.iconSize
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: {
            root.step();
            repeat.interval = 400;
            repeat.restart();
        }
    }

    Timer {
        id: repeat
        running: false
        onTriggered: {
            if (!mouse.pressed || !root.enabled)
                return;
            root.step();
            interval = 70;
            restart();
        }
    }
}
