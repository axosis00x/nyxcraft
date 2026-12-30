import Quickshell
import QtQuick
import QtQuick.Layouts
import "../../components/material"
import "../../theme" as Palette

PopupPanel {
    id: root

    // Action waiting for a yes, if any.
    property var pending: null
    property bool confirmSelected: false

    readonly property var actions: [
        {
            name: "Lock",
            icon: "\ue897",
            command: ["qs", "ipc", "call", "lockscreen", "lock"]
        },
        {
            name: "Sleep",
            icon: "\ue51c",
            command: ["systemctl", "suspend"]
        },
        {
            name: "Logout",
            icon: "\ue9ba",
            command: ["uwsm", "stop"]
        },
        {
            name: "Reboot",
            icon: "\ue5d5",
            command: ["systemctl", "reboot"],
            dangerous: true
        },
        {
            name: "Shutdown",
            icon: "\ue8ac",
            command: ["systemctl", "poweroff"],
            dangerous: true
        }
    ]

    ipcTarget: "powermenu"
    implicitWidth: Math.min(maxWidth - 24, pending ? 240 : 288)
    implicitHeight: content.implicitHeight + 16

    onAboutToOpen: {
        menu.selected = 0;
        pending = null;
    }
    onOpened: forceActiveFocus()

    function choose(action) {
        if (action.dangerous) {
            confirmSelected = false;
            pending = action;
        } else {
            run(action);
        }
    }

    function run(action) {
        close(true);
        Quickshell.execDetached(action.command);
    }

    Keys.onPressed: event => {
        event.accepted = true;
        switch (event.key) {
        case Qt.Key_Escape:
            if (pending)
                pending = null;
            else
                close();
            break;
        case Qt.Key_Left:
        case Qt.Key_Right:
            if (pending)
                confirmSelected = !confirmSelected;
            else
                menu.step(event.key === Qt.Key_Left ? -1 : 1);
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            if (!pending)
                choose(actions[menu.selected]);
            else if (confirmSelected)
                run(pending);
            else
                pending = null;
            break;
        default:
            event.accepted = false;
        }
    }

    ColumnLayout {
        id: content
        anchors.fill: parent
        anchors.margins: 8

        IconMenu {
            id: menu
            Layout.alignment: Qt.AlignHCenter
            visible: !root.pending
            actions: root.actions
            onPicked: action => root.choose(action)
        }

        RowLayout {
            visible: root.pending !== null
            spacing: 8

            DialogButton {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                chipHeight: 48
                label: root.pending ? root.pending.name : ""
                icon: "check"
                danger: true
                active: root.confirmSelected
                onHoveredChanged: if (hovered)
                    root.confirmSelected = true
                onClicked: root.run(root.pending)
            }

            DialogButton {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                chipHeight: 48
                label: "Cancel"
                icon: "close"
                active: !root.confirmSelected
                onHoveredChanged: if (hovered)
                    root.confirmSelected = false
                onClicked: root.pending = null
            }
        }
    }
}
