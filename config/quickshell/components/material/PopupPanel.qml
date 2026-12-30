import Quickshell.Io
import QtQuick
import "../../theme" as Palette

// Base of every panel that opens on a stage: opening, closing with its delay,
// and the toggle/open/close IPC calls when ipcTarget is set.
Item {
    id: panel

    property string ipcTarget: ""
    property real maxWidth: 4000
    property real maxHeight: 4000
    readonly property bool closing: closeTimer.running

    signal aboutToOpen
    signal opened
    signal aboutToClose

    visible: false
    focus: visible

    function open() {
        if (visible && !closing)
            return;
        closeTimer.stop();
        aboutToOpen();
        visible = true;
        opened();
    }

    function close(immediate) {
        if (!visible)
            return;
        if (!closing) {
            closeTimer.start();
            aboutToClose();
        }
        if (immediate) {
            closeTimer.stop();
            visible = false;
        }
    }

    function toggle() {
        if (visible && !closing)
            close();
        else
            open();
    }

    Timer {
        id: closeTimer
        interval: Palette.Theme.motionFast
        onTriggered: panel.visible = false
    }

    IpcHandler {
        target: panel.ipcTarget
        enabled: panel.ipcTarget !== ""
        function toggle(): void {
            panel.toggle();
        }
        function open(): void {
            panel.open();
        }
        function close(): void {
            panel.close();
        }
    }
}
