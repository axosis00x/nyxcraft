import QtQuick
import QtQuick.Layouts
import "../../components/material"
import "../../theme" as Palette

Item {
    id: root

    property string iconSource: ""
    property string iconGlyph: ""
    property string title: ""
    property string subtitle: ""
    property bool active: false

    property string actionLabel: ""
    signal actionClicked

    readonly property bool hovered: rowMouse.containsMouse

    implicitWidth: 1
    implicitHeight: 46

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 10

        Rectangle {
            implicitWidth: 32
            implicitHeight: 32
            radius: Math.min(width / 2, Palette.Theme.radiusLarge)
            color: root.active ? Palette.Theme.surfaceContainerHighest : Palette.Theme.surfaceContainerHigh
            Layout.alignment: Qt.AlignVCenter

            Image {
                anchors.centerIn: parent
                width: 16
                height: 16
                source: root.iconSource
                visible: root.iconSource !== ""
                fillMode: Image.PreserveAspectFit
                smooth: true
                mipmap: true
            }

            Icon {
                anchors.centerIn: parent
                visible: root.iconSource === "" && root.iconGlyph !== ""
                text: root.iconGlyph
                color: root.active ? Palette.Theme.accent : Palette.Theme.textSecondary
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            Layout.alignment: Qt.AlignVCenter

            StyledText {
                text: root.title
                font.weight: Font.Medium
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            StyledText {
                text: root.subtitle
                color: Palette.Theme.textMuted
                font.pixelSize: Palette.Theme.fontSizeXs
                elide: Text.ElideRight
                Layout.fillWidth: true
                visible: text !== ""
            }
        }

        Chip {
            visible: root.actionLabel !== ""
            label: root.actionLabel
            active: root.active
            Layout.alignment: Qt.AlignVCenter
            onClicked: root.actionClicked()
        }
    }

    MouseArea {
        id: rowMouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
    }
}
