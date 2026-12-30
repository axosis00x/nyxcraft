import QtQuick
import "../../theme" as Palette

// Small labelled button. active fills it with the accent, danger colours it as a
// destructive action.
Rectangle {
    id: root

    required property string label
    property string icon: ""
    property bool active: false
    property bool danger: false
    property color idleColor: Palette.Theme.surfaceContainerHighest
    property real chipHeight: 28
    property int fontPixelSize: Palette.Theme.fontSizeXs
    property int horizontalPadding: 18
    readonly property alias hovered: actionMouse.containsMouse
    readonly property color ink: danger ? Palette.Theme.errorColor : (active ? Palette.Theme.accentText : Palette.Theme.textPrimary)
    signal clicked

    implicitHeight: root.chipHeight
    implicitWidth: content.implicitWidth + root.horizontalPadding
    opacity: enabled ? 1 : 0.45

    radius: Math.min(height / 2, Palette.Theme.radiusSmall)

    color: danger ? Qt.alpha(Palette.Theme.errorColor, active ? 0.28 : Palette.Theme.stateSelected) : (active ? Palette.Theme.accent : idleColor)

    Behavior on opacity {
        FadeMotion {}
    }
    Behavior on radius {
        SpringMotion {}
    }
    Behavior on color {
        ColorMotion {}
    }

    scale: actionMouse.pressed ? 0.94 : 1
    Behavior on scale {
        SpringMotion {
            fast: true
            bouncy: true
        }
    }

    StateLayer {
        radius: parent.radius
        tone: root.ink
        hovered: actionMouse.containsMouse
        pressed: actionMouse.pressed
    }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 6

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            visible: text !== ""
            text: root.icon
            color: root.ink
            font.pixelSize: Palette.Theme.iconSizeSmall
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: root.label
            color: root.ink
            font.pixelSize: root.fontPixelSize
            font.weight: root.active || root.danger ? Font.DemiBold : Font.Medium

            Behavior on color {
                ColorMotion {}
            }
        }
    }

    MouseArea {
        id: actionMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
