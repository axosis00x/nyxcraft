import Quickshell
import Quickshell.Io
import QtQuick
import "../theme"


Item {
    id: root
    visible: false

    readonly property int radius: Theme.radiusSmall
    readonly property string font: Theme.fontSans

    onRadiusChanged: applyTimer.restart()
    onFontChanged: applyTimer.restart()

    Timer {
        id: applyTimer
        interval: 400
        running: true
        onTriggered: toolkit.exec([Quickshell.env("HOME") + "/.config/quickshell/scripts/apply-toolkit.sh", "active", String(root.radius), root.font])
    }

    Process {
        id: toolkit
    }
}
