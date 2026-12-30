import QtQuick
import Quickshell.Wayland
import Quickshell.Widgets
import "../../components/material"
import "../../services"
import "../../theme" as Palette

// One window, drawn where it sits on its workspace.
Item {
    id: root

    required property var modelData
    required property int index
    required property var card
    readonly property var board: card.board

    readonly property var info: modelData.lastIpcObject || {}
    readonly property bool placed: info.at !== undefined && info.size !== undefined && info.size[0] > 0
    readonly property rect screenArea: board.screenArea
    readonly property real factor: parent.width / screenArea.width
    readonly property bool lifted: board.dragged === root

    readonly property string appId: modelData.wayland ? modelData.wayland.appId : ""
    readonly property alias preview: body

    function clamp(value, most) {
        return Math.max(0, Math.min(most, value));
    }

    width: placed ? Math.max(18, Math.min(parent.width, info.size[0] * factor)) : parent.width
    height: placed ? Math.max(14, Math.min(parent.height, info.size[1] * factor)) : parent.height
    x: placed ? clamp((info.at[0] - screenArea.x) * factor, parent.width - width) : 0
    y: placed ? clamp((info.at[1] - screenArea.y) * factor, parent.height - height) : 0
    z: info.floating ? 1 : 0

    // The rest of the workspace glides into place when a window leaves or joins.
    Behavior on x {
        enabled: root.board.settled
        SpringMotion {}
    }
    Behavior on y {
        enabled: root.board.settled
        SpringMotion {}
    }
    Behavior on width {
        enabled: root.board.settled
        SpringMotion {}
    }
    Behavior on height {
        enabled: root.board.settled
        SpringMotion {}
    }

    // The window has a new size, so the old picture no longer fits.
    onInfoChanged: if (board.settled)
        retake.restart()

    Timer {
        id: retake
        interval: 250
        onTriggered: if (picture.captureSource)
            picture.captureFrame()
    }

    opacity: lifted ? 0.25 : 1
    Behavior on opacity {
        FadeMotion {}
    }

    ClippingRectangle {
        id: body
        anchors.fill: parent
        anchors.margins: 1
        radius: Palette.Theme.radiusXs
        color: Palette.Theme.surfaceContainerHighest

        ScreencopyView {
            id: picture
            anchors.fill: parent
            captureSource: root.board.visible ? root.modelData.wayland : null
            live: false
            paintCursor: false
        }

        IconImage {
            readonly property real size: Math.max(12, Math.min(26, Math.min(root.width, root.height) * 0.4))

            anchors.centerIn: parent
            implicitSize: size
            visible: root.appId !== ""
            source: root.appId !== "" ? Icons.path(root.appId) : ""
            smooth: true
            mipmap: true
        }
    }

    StateLayer {
        anchors.margins: 1
        radius: Palette.Theme.radiusXs
        hovered: hover.hovered && !root.board.dragged
        pressed: drag.active
    }

    HoverHandler {
        id: hover
        cursorShape: root.lifted ? Qt.ClosedHandCursor : Qt.PointingHandCursor
    }

    TapHandler {
        onTapped: root.card.activated()
    }

    DragHandler {
        id: drag
        target: null
        onActiveChanged: active ? root.board.lift(root, centroid.scenePressPosition, centroid.pressPosition) : root.board.drop()
        onCentroidChanged: if (active)
            root.board.carry(centroid.scenePosition)
    }
}
