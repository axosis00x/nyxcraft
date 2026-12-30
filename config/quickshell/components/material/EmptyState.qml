import QtQuick
import "../../theme" as Palette

Column {
    id: root

    property string icon: ""
    property string text: ""

    spacing: 6

    Icon {
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.icon
        color: Palette.Theme.textMuted
        font.pixelSize: Palette.Theme.iconSizeLarge * 1.4
    }

    StyledText {
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.text
        color: Palette.Theme.textMuted
        font.pixelSize: Palette.Theme.fontSizeSmall
    }
}
