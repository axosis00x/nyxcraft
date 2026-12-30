import QtQuick
import "../../theme" as Palette

// Blinking dot for something that is running, such as a recording.
Rectangle {
    id: root

    implicitWidth: 8
    implicitHeight: 8
    radius: height / 2
    color: Palette.Theme.errorColor

    SequentialAnimation on opacity {
        running: root.visible
        loops: Animation.Infinite
        NumberAnimation {
            to: 0.25
            duration: 700
            easing.type: Easing.InOutSine
        }
        NumberAnimation {
            to: 1
            duration: 700
            easing.type: Easing.InOutSine
        }
    }
}
