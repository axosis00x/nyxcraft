import QtQuick
import "../../components/material"
import "../../theme" as Palette

// Base of every desktop widget: the card, dragging and settling. Position comes
// from the layer, which keeps widgets from overlapping.
Item {
    id: root

    required property string widgetId
    required property var board
    property point defaultPosition: Qt.point(0, 0)
    // Whether the widget has anything to show, apart from being switched on.
    property bool ready: true

    readonly property bool shown: ready && board.isOn(widgetId)
    readonly property real footprintWidth: implicitWidth * scale
    readonly property real footprintHeight: implicitHeight * scale
    readonly property bool dragging: drag.active
    property point grabbed: Qt.point(0, 0)
    readonly property point spot: board.placement[widgetId] || defaultPosition

    visible: shown
    width: implicitWidth
    height: implicitHeight
    transformOrigin: Item.TopLeft
    z: dragging ? 1 : 0

    x: dragging ? grabbed.x + drag.activeTranslation.x : spot.x
    y: dragging ? grabbed.y + drag.activeTranslation.y : spot.y

    Behavior on x {
        enabled: !root.dragging && root.board.settled
        SpringMotion {}
    }
    Behavior on y {
        enabled: !root.dragging && root.board.settled
        SpringMotion {}
    }

    Rectangle {
        anchors.fill: parent
        radius: Palette.Theme.radiusLarge
        color: Palette.Theme.widgetSurface
        border.width: 1
        border.color: Palette.Theme.outlineSoft

        layer.enabled: Palette.Theme.widgetOpacity > 0.05
        layer.effect: Shadow {}
    }

    HoverHandler {
        enabled: !Palette.Theme.widgetsLocked
        cursorShape: root.dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor
    }

    DragHandler {
        id: drag
        target: null
        enabled: !Palette.Theme.widgetsLocked
        onActiveChanged: {
            if (active) {
                root.grabbed = root.spot;
                root.board.dragged = root;
            } else {
                root.board.drop(root);
            }
        }
    }
}
