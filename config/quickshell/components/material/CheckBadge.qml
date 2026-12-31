import QtQuick
import "../../theme" as Palette

// Marks the picture that is in use.
Rectangle {
    implicitWidth: 22
    implicitHeight: 22
    radius: height / 2
    color: Palette.Theme.accent

    Icon {
        anchors.centerIn: parent
        text: "check"
        color: Palette.Theme.accentText
        font.pixelSize: 16
    }
}
