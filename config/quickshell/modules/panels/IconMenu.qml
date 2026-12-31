pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "../../components/material"
import "../../theme" as Palette

// Row of square icon buttons, moved through with the pointer or step().
// Actions are { name, icon, dangerous }.
RowLayout {
    id: root

    property var actions: []
    property int selected: 0
    // Name of the action that shows the blinking dot, if any.
    property string liveAction: ""

    signal picked(var action)

    function step(delta) {
        selected = (selected + delta + actions.length) % actions.length;
    }

    spacing: 8

    Repeater {
        model: root.actions

        delegate: Rectangle {
            id: button

            required property var modelData
            required property int index
            readonly property bool selected: root.selected === index
            readonly property color ink: modelData.dangerous ? Palette.Theme.errorColor : (selected ? Palette.Theme.accentText : Palette.Theme.textPrimary)

            implicitWidth: 48
            implicitHeight: 48
            radius: Palette.Theme.radiusMedium
            color: modelData.dangerous ? Qt.alpha(Palette.Theme.errorColor, selected ? 0.22 : 0.09) : (selected ? Palette.Theme.accent : Palette.Theme.surfaceContainerHigh)
            scale: mouse.pressed ? 0.94 : 1

            Behavior on scale {
                SpringMotion {
                    fast: true
                    bouncy: true
                }
            }
            Behavior on color {
                ColorMotion {
                    fast: false
                }
            }

            StateLayer {
                radius: button.radius
                tone: button.ink
                hovered: mouse.containsMouse
                pressed: mouse.pressed
            }

            Icon {
                anchors.centerIn: parent
                text: button.modelData.icon
                color: button.ink

                Behavior on color {
                    ColorMotion {}
                }
            }

            PulseDot {
                visible: button.modelData.name === root.liveAction
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 3
            }

            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: root.selected = button.index
                onClicked: root.picked(button.modelData)
            }
        }
    }
}
