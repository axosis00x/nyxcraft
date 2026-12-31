import QtQuick
import QtQuick.Layouts
import "../../components/material"
import "../../theme" as Palette

// One network or device. A click connects it; what is connected or saved also
// offers to disconnect and to forget. Children open below the row.
Item {
    id: root

    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property bool connected: false
    property bool busy: false
    property bool locked: false
    property bool removable: false
    property bool open: false
    // Asking whether to really forget it.
    property bool asking: false

    readonly property bool hovered: hover.hovered
    default property alias drawer: drawerContent.data

    signal clicked
    signal disconnectClicked
    signal removeClicked

    implicitHeight: head.height + drawer.height

    onHoveredChanged: if (!hovered)
        asking = false

    HoverHandler {
        id: hover
    }

    Rectangle {
        anchors.fill: parent
        radius: Palette.Theme.radiusMedium
        color: root.connected ? Palette.Theme.accentTonal : Palette.Theme.surfaceContainerHigh
        opacity: root.connected || root.open ? 1 : 0

        Behavior on opacity {
            FadeMotion {}
        }
    }

    Item {
        id: head
        width: parent.width
        height: 52

        StateLayer {
            radius: Palette.Theme.radiusMedium
            pressed: mouse.pressed && !root.connected
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            cursorShape: root.connected || root.busy ? Qt.ArrowCursor : Qt.PointingHandCursor
            onClicked: root.clicked()
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            spacing: 10

            Rectangle {
                Layout.preferredWidth: 36
                Layout.preferredHeight: 36
                radius: root.connected ? width / 2 : Palette.Theme.radiusSmall
                color: root.connected ? Palette.Theme.accent : Palette.Theme.surfaceContainerHighest

                Behavior on radius {
                    SpringMotion {}
                }
                Behavior on color {
                    ColorMotion {}
                }

                Icon {
                    anchors.centerIn: parent
                    visible: !root.busy
                    text: root.icon
                    color: root.connected ? Palette.Theme.accentText : Palette.Theme.textSecondary
                }

                Spinner {
                    anchors.centerIn: parent
                    visible: root.busy
                    color: root.connected ? Palette.Theme.accentText : Palette.Theme.accent
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                StyledText {
                    Layout.fillWidth: true
                    text: root.title
                    font.weight: root.connected ? Font.DemiBold : Font.Medium
                    elide: Text.ElideRight
                }

                StyledText {
                    Layout.fillWidth: true
                    text: root.subtitle
                    color: root.connected ? Palette.Theme.accent : Palette.Theme.textMuted
                    font.pixelSize: Palette.Theme.fontSizeXs
                    elide: Text.ElideRight
                }
            }

            Icon {
                visible: root.locked
                Layout.rightMargin: 6
                text: "lock"
                color: Palette.Theme.textMuted
                font.pixelSize: Palette.Theme.iconSizeSmall
            }

            IconButton {
                visible: root.removable && !root.asking && !root.busy
                opacity: root.hovered ? 1 : 0
                icon: "delete_outline"
                implicitWidth: 32
                implicitHeight: 32
                iconSize: Palette.Theme.iconSizeSmall
                onClicked: root.asking = true

                Behavior on opacity {
                    FadeMotion {}
                }
            }

            Chip {
                visible: root.asking
                label: "Forget"
                danger: true
                onClicked: {
                    root.asking = false;
                    root.removeClicked();
                }
            }

            Chip {
                visible: root.asking
                label: "Keep"
                onClicked: root.asking = false
            }

            Chip {
                visible: root.connected && !root.busy && !root.asking
                label: "Disconnect"
                onClicked: root.disconnectClicked()
            }
        }
    }

    Item {
        id: drawer
        anchors.top: head.bottom
        width: parent.width
        height: root.open ? drawerContent.childrenRect.height : 0
        clip: true
        visible: height > 0

        Behavior on height {
            FadeMotion {
                fast: false
            }
        }

        Item {
            id: drawerContent
            width: parent.width
            height: childrenRect.height
        }
    }
}
