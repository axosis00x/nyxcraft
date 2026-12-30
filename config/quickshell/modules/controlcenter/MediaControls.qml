import QtQuick
import "../../components/material"
import "../../theme" as Palette

// Shuffle and repeat only show when the player has them.
Row {
    id: root

    property var player: null
    readonly property bool playing: player ? player.isPlaying : false

    spacing: 6

    ShuffleButton {
        anchors.verticalCenter: parent.verticalCenter
        visible: supported
        player: root.player
    }

    IconButton {
        anchors.verticalCenter: parent.verticalCenter
        icon: "skip_previous"
        iconColor: Palette.Theme.textPrimary
        enabled: root.player ? root.player.canGoPrevious : false
        onClicked: root.player.previous()
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: 36
        height: 36
        radius: Math.min(height / 2, root.playing ? Palette.Theme.radiusLarge : Palette.Theme.radiusMedium)
        color: Palette.Theme.accent
        scale: playMouse.pressed ? 0.9 : 1

        Behavior on radius {
            SpringMotion {}
        }
        Behavior on scale {
            SpringMotion {
                fast: true
                bouncy: true
            }
        }

        StateLayer {
            radius: parent.radius
            tone: Palette.Theme.accentText
            hovered: playMouse.containsMouse
            pressed: playMouse.pressed
        }

        Icon {
            anchors.centerIn: parent
            text: root.playing ? "pause" : "play_arrow"
            color: Palette.Theme.accentText
            font.pixelSize: Palette.Theme.iconSizeLarge
        }

        MouseArea {
            id: playMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            enabled: root.player ? root.player.canTogglePlaying : false
            onClicked: root.player.togglePlaying()
        }
    }

    IconButton {
        anchors.verticalCenter: parent.verticalCenter
        icon: "skip_next"
        iconColor: Palette.Theme.textPrimary
        enabled: root.player ? root.player.canGoNext : false
        onClicked: root.player.next()
    }

    RepeatButton {
        anchors.verticalCenter: parent.verticalCenter
        visible: supported
        player: root.player
    }
}
