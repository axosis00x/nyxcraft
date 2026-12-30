pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// The one cava process. It runs only while something plays and at least one
// AudioListener is active.
Singleton {
    id: root

    property int listeners: 0
    property var levels: []

    readonly property bool wanted: listeners > 0 && Media.isPlaying
    property bool backoff: false

    onWantedChanged: {
        backoff = false;
        if (!wanted)
            levels = [];
    }

    function parse(line) {
        var next = [];
        var parts = line.split(";");
        for (var i = 0; i < parts.length; i++) {
            var value = parseInt(parts[i]);
            if (!isNaN(value))
                next.push(Math.min(1, value / 100));
        }
        if (next.length > 0)
            levels = next;
    }

    Process {
        command: ["cava", "-p", String(Qt.resolvedUrl("../assets/cava.conf")).replace("file://", "")]
        running: root.wanted && !root.backoff
        onExited: {
            if (root.wanted)
                root.backoff = true;
        }
        stdout: SplitParser {
            onRead: data => root.parse(data)
        }
    }

    Timer {
        interval: 2000
        running: root.backoff
        onTriggered: root.backoff = false
    }
}
