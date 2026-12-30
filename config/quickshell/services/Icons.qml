pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// App icons by name. Qt reads the icon folders once at startup and never sees
// icons installed later, so names it can't find are looked up on disk here.
// path() is safe in bindings: they update when the icon turns up.
Singleton {
    id: root

    property var found: ({})
    property int revision: 0
    property var asked: ({})
    property var queue: []

    function path(name, fallback) {
        revision;
        if (name) {
            var known = Quickshell.iconPath(name, true) || found[name];
            if (known)
                return known;
            if (!asked[name] && name.indexOf("/") === -1) {
                asked[name] = true;
                queue.push(name);
                batch.restart();
            }
        }
        return fallback ? Quickshell.iconPath(fallback, true) : "";
    }

    function retry() {
        asked = {};
        revision++;
    }

    Connections {
        target: DesktopEntries
        function onApplicationsChanged(): void {
            root.retry();
            late.restart();
        }
    }

    // Some installers write the icon after the desktop entry.
    Timer {
        id: late
        interval: 4000
        onTriggered: root.retry()
    }

    Timer {
        id: batch
        interval: 50
        onTriggered: {
            if (search.running)
                return restart();
            search.command = ["sh", String(Qt.resolvedUrl("../scripts/icons.sh")).replace("file://", "")].concat(root.queue);
            root.queue = [];
            search.running = true;
        }
    }

    Process {
        id: search
        stdout: StdioCollector {
            onStreamFinished: {
                var next = Object.assign({}, root.found);
                var fresh = false;
                text.split("\n").forEach(line => {
                    var tab = line.indexOf("\t");
                    if (tab > 0) {
                        next[line.slice(0, tab)] = "file://" + line.slice(tab + 1);
                        fresh = true;
                    }
                });
                if (fresh)
                    root.found = next;
            }
        }
    }
}
