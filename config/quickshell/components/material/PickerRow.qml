import QtQuick
import QtQuick.Layouts
import "../../theme" as Palette

// Row of a PickerList: leading item, title over subtitle, trailing items.
Item {
    id: root

    required property int index
    property string title: ""
    property int titleFormat: Text.PlainText
    property string subtitle: ""
    property color subtitleColor: Palette.Theme.textMuted
    // Shown as the one in use, apart from being selected.
    property bool current: false
    property alias trailing: tail.data
    default property alias leading: head.data

    readonly property ListView view: ListView.view
    readonly property bool selected: view !== null && view.selected === index

    width: view ? view.width : 0
    height: view ? view.itemHeight : 0

    Item {
        anchors.fill: parent
        anchors.leftMargin: 6
        anchors.rightMargin: 6
        anchors.topMargin: 2
        anchors.bottomMargin: 2

        StateLayer {
            radius: Palette.Theme.radiusMedium
            pressed: mouse.pressed
        }
    }

    // Below the content, so the trailing buttons get their own clicks.
    MouseArea {
        id: mouse
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            root.view.selected = root.index;
            root.view.activated(root.index);
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        spacing: 14

        RowLayout {
            id: head
            Layout.alignment: Qt.AlignVCenter
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            StyledText {
                Layout.fillWidth: true
                text: root.title
                textFormat: root.titleFormat
                color: root.current ? Palette.Theme.accent : Palette.Theme.textPrimary
                font.weight: root.current ? Font.DemiBold : Font.Medium
                elide: Text.ElideRight
                maximumLineCount: 1
            }

            StyledText {
                Layout.fillWidth: true
                visible: text !== ""
                text: root.subtitle
                color: root.subtitleColor
                font.pixelSize: Palette.Theme.fontSizeXs
                elide: Text.ElideRight
            }
        }

        RowLayout {
            id: tail
            Layout.alignment: Qt.AlignVCenter
            spacing: 8
        }
    }
}
