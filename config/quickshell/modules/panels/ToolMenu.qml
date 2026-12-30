import Quickshell
import QtQuick
import "../../components/material"

PopupPanel {
    id: root

    property var bar: null

    readonly property var actions: [
        {
            name: "Color Picker",
            icon: "",
            command: ["bash", "-lc", "~/.config/quickshell/scripts/screenshot.sh p"]
        },
        {
            name: "Screenshot",
            icon: "",
            command: ["bash", "-lc", "~/.config/quickshell/scripts/screenshot.sh rc"]
        },
        {
            name: "Calendar",
            icon: "",
            command: ["qs", "ipc", "call", "calendar", "toggle"]
        },
        {
            name: "Clipboard",
            icon: "",
            command: ["qs", "ipc", "call", "clipboard", "toggle"]
        },
        {
            name: "Record",
            icon: "\u{e061}",
            command: ["bash", "-lc", "~/.config/quickshell/scripts/record.sh"]
        }
    ]

    ipcTarget: "toolmenu"
    implicitWidth: Math.min(maxWidth - 24, menu.implicitWidth + 16)
    implicitHeight: menu.implicitHeight + 16

    onAboutToOpen: menu.selected = 0
    onOpened: forceActiveFocus()

    function choose(action) {
        close(true);
        launchDelay.command = action.command;
        launchDelay.restart();
    }

    Keys.onPressed: event => {
        event.accepted = true;
        switch (event.key) {
        case Qt.Key_Escape:
            close();
            break;
        case Qt.Key_Left:
            menu.step(-1);
            break;
        case Qt.Key_Right:
            menu.step(1);
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            choose(actions[menu.selected]);
            break;
        default:
            event.accepted = false;
        }
    }

    // Lets the menu leave the screen before a screenshot is taken.
    Timer {
        id: launchDelay
        property var command: []
        interval: 80
        onTriggered: Quickshell.execDetached(command)
    }

    IconMenu {
        id: menu
        anchors.centerIn: parent
        actions: root.actions
        liveAction: root.bar && root.bar.isRecording ? "Record" : ""
        onPicked: action => root.choose(action)
    }
}
