import QtQuick
import "../../theme" as Palette

Item {
    id: root

    property real value: 0
    property string icon: ""
    property string valueText: ""
    property bool interactive: true
    property real minimum: 0
    property bool showValue: true
    property int trackHeight: 16
    property color accent: Palette.Theme.accent
    property color trackColor: Palette.Theme.surfaceContainerHighest
    signal moved(real value)

    readonly property bool pressed: dragging
    property bool dragging: false
    property real dragValue: 0
    property real settledValue: value
    Behavior on settledValue {
        enabled: !root.dragging
        SpringMotion {}
    }

    readonly property real shown: Math.max(minimum, Math.min(1, dragging ? dragValue : settledValue))
    readonly property real progress: (shown - minimum) / Math.max(0.0001, 1 - minimum)

    readonly property real handleGap: interactive ? 5 : 0
    readonly property real handleWidth: interactive ? (dragging ? 2 : 4) : 0
    readonly property real handleSpan: handleWidth + handleGap * 2
    readonly property real innerRadius: 3
    readonly property real endRadius: Math.min(trackHeight / 2, Palette.Theme.radiusSmall)
    readonly property real iconZone: icon !== "" ? trackHeight + 4 : 0

    implicitWidth: 200
    implicitHeight: interactive ? trackHeight + 14 : trackHeight

    readonly property real handleX: iconZone + handleSpan / 2 + (width - iconZone - handleSpan) * progress

    Rectangle {
        id: active
        anchors.verticalCenter: parent.verticalCenter
        x: 0
        width: Math.max(0, root.handleX - root.handleSpan / 2)
        height: root.trackHeight
        topLeftRadius: root.endRadius
        bottomLeftRadius: root.endRadius
        topRightRadius: root.interactive ? root.innerRadius : root.endRadius
        bottomRightRadius: topRightRadius
        color: root.accent
        visible: width > 0.5
    }

    Rectangle {
        id: inactive
        anchors.verticalCenter: parent.verticalCenter
        x: root.handleX + root.handleSpan / 2
        width: Math.max(0, root.width - x)
        height: root.trackHeight
        topRightRadius: root.endRadius
        bottomRightRadius: root.endRadius
        topLeftRadius: root.interactive ? root.innerRadius : 0
        bottomLeftRadius: topLeftRadius
        color: root.trackColor
        visible: width > 0.5
    }

    Icon {
        id: iconText
        visible: root.icon !== ""
        anchors.verticalCenter: parent.verticalCenter
        x: (root.trackHeight - width) / 2 + 2
        readonly property bool onActive: active.width >= root.iconZone - 1
        text: root.icon
        color: onActive ? Palette.Theme.accentText : Palette.Theme.textMuted
        font.pixelSize: Math.min(Palette.Theme.iconSize, root.trackHeight - 4)

        Behavior on color {
            ColorMotion {}
        }
    }

    Rectangle {
        id: handle
        visible: root.interactive
        anchors.verticalCenter: parent.verticalCenter
        x: root.handleX - width / 2
        width: root.handleWidth
        height: root.trackHeight + 12
        radius: width / 2
        color: root.accent

        Behavior on width {
            SpringMotion {
                fast: true
            }
        }
    }

    Rectangle {
        id: bubble
        visible: root.interactive && root.showValue
        width: bubbleText.implicitWidth + 16
        height: 26
        radius: height / 2
        x: root.handleX - width / 2
        y: -height - 6
        color: Palette.Theme.textPrimary
        opacity: root.dragging ? 1 : 0
        scale: root.dragging ? 1 : 0.6
        transformOrigin: Item.Bottom

        Behavior on opacity {
            FadeMotion {}
        }
        Behavior on scale {
            SpringMotion {
                fast: true
                bouncy: true
            }
        }

        StyledText {
            id: bubbleText
            anchors.centerIn: parent
            text: root.valueText !== "" ? root.valueText : Math.round(root.shown * 100) + "%"
            color: Palette.Theme.surfaceSolid
            font.pixelSize: Palette.Theme.fontSizeSmall
            font.weight: Font.DemiBold
        }
    }

    MouseArea {
        id: mouse
        enabled: root.interactive
        anchors.fill: parent
        anchors.topMargin: -6
        anchors.bottomMargin: -6
        cursorShape: Qt.PointingHandCursor
        preventStealing: true

        function apply(px) {
            var p = Math.max(0, Math.min(1, (px - root.iconZone - root.handleSpan / 2) / Math.max(1, root.width - root.iconZone - root.handleSpan)));
            root.dragValue = root.minimum + p * (1 - root.minimum);
            root.moved(root.dragValue);
        }

        onPressed: event => {
            apply(event.x);
            root.dragging = true;
        }
        onPositionChanged: event => {
            if (root.dragging)
                apply(event.x);
        }
        onReleased: root.dragging = false
        onCanceled: root.dragging = false
    }
}
