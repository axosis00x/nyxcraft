import QtQuick
import "../../components/material"
import "../../theme" as Palette

// One workspace: its windows, and its number while it has none.
Item {
    id: root

    required property var board
    property var workspace: null
    // What windows are moved to: a number, or "special:name".
    required property var destination
    required property string label
    property bool current: false
    readonly property bool empty: tiles.count === 0
    readonly property bool target: board.dragged !== null && board.dropCard === root
    readonly property bool pointed: hover.hovered && board.pointerMoved && !board.dragged

    signal activated
    signal chosen

    implicitWidth: board.cardWidth
    implicitHeight: board.cardHeight

    onPointedChanged: if (pointed)
        chosen()

    Rectangle {
        anchors.fill: parent
        radius: Palette.Theme.radiusMedium
        color: root.target ? Palette.Theme.accentTonal : Palette.Theme.surfaceContainerHigh
        opacity: root.empty && !root.target ? 0.5 : 1

        Behavior on color {
            ColorMotion {}
        }
        Behavior on opacity {
            FadeMotion {}
        }
    }

    StyledText {
        anchors.centerIn: parent
        visible: root.empty
        text: root.label
        color: root.target ? Palette.Theme.accent : Palette.Theme.textMuted
        font.pixelSize: Palette.Theme.fontSizeTitle
        font.weight: Font.DemiBold
    }

    HoverHandler {
        id: hover
        cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
        onTapped: root.activated()
    }

    Item {
        anchors.fill: parent
        anchors.margins: 6

        Repeater {
            id: tiles
            model: root.workspace ? root.workspace.toplevels : null

            WindowTile {
                card: root
            }
        }
    }

    // The number, once there are windows in the way of the big one.
    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.margins: -5
        visible: !root.empty
        width: Math.max(20, badge.implicitWidth + 10)
        height: 20
        radius: 10
        color: root.current ? Palette.Theme.accent : Palette.Theme.surfaceContainerHighest

        // The theme's own color can be see-through.
        Rectangle {
            anchors.fill: parent
            z: -1
            radius: parent.radius
            color: Palette.Theme.surfaceSolid
        }

        StyledText {
            id: badge
            anchors.centerIn: parent
            text: root.label
            color: root.current ? Palette.Theme.accentText : Palette.Theme.textPrimary
            font.pixelSize: Palette.Theme.fontSizeXs
            font.weight: Font.Bold
        }
    }
}
