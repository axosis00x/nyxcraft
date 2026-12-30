import QtQuick
import QtQuick.Layouts
import "../../theme" as Palette

// One-line search box. Extra children line up at its right end.
Rectangle {
    id: root

    property alias text: input.text
    property alias cursorPosition: input.cursorPosition
    property string icon: "search"
    property color iconColor: Palette.Theme.textMuted
    property string placeholder: ""
    default property alias trailing: tail.data

    signal keyPressed(var event)

    function grab() {
        input.forceActiveFocus();
    }

    implicitHeight: 46
    radius: Palette.Theme.radiusMedium
    color: Palette.Theme.surfaceContainerHigh

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 8
        spacing: 12

        Icon {
            Layout.alignment: Qt.AlignVCenter
            text: root.icon
            color: root.iconColor

            Behavior on color {
                ColorMotion {}
            }
        }

        TextInput {
            id: input
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            color: Palette.Theme.textPrimary
            selectionColor: Palette.Theme.accent
            selectedTextColor: Palette.Theme.accentText
            font.family: Palette.Theme.fontSans
            font.pixelSize: Palette.Theme.fontSizeBody
            verticalAlignment: TextInput.AlignVCenter
            selectByMouse: true
            clip: true
            cursorVisible: text !== ""
            Keys.onPressed: event => root.keyPressed(event)

            StyledText {
                anchors.fill: parent
                verticalAlignment: Text.AlignVCenter
                visible: input.text === ""
                text: root.placeholder
                color: Palette.Theme.textMuted
                elide: Text.ElideRight
            }
        }

        RowLayout {
            id: tail
            Layout.alignment: Qt.AlignVCenter
            spacing: 12
        }
    }
}
