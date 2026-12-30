import Quickshell
import Quickshell.Io
import QtQuick

// One property of a media player, asked from the player itself. Some players
// (Sonora) announce the old value right after the new one, which leaves the
// value Quickshell keeps wrong.
Scope {
    id: root

    property var player: null
    required property string name
    property bool active: true
    property string value: ""

    function refresh() {
        if (active && player)
            settle.restart();
    }

    // Shows the new value at once; the player's answer then has the last word.
    function expect(next) {
        value = next;
        refresh();
    }

    onPlayerChanged: {
        value = "";
        refresh();
    }
    onActiveChanged: refresh()
    Component.onCompleted: refresh()

    Connections {
        target: root.player
        function onShuffleChanged() {
            root.refresh();
        }
        function onLoopStateChanged() {
            root.refresh();
        }
    }

    Timer {
        id: settle
        interval: 150
        onTriggered: if (root.player)
            read.exec(["busctl", "--user", "get-property", root.player.dbusName, "/org/mpris/MediaPlayer2", "org.mpris.MediaPlayer2.Player", root.name])
    }

    Process {
        id: read
        stdout: StdioCollector {
            // Either: b true, or: s "Track"
            onStreamFinished: {
                var match = text.match(/^\w+ "?(\w+)"?/);
                if (match)
                    root.value = match[1];
            }
        }
    }
}
