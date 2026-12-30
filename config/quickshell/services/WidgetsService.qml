import Quickshell
import Quickshell.Io
import QtQuick

Item {
    id: root
    visible: false

    // What /widgets in the launcher lists. The dock is also switched here, but
    // from the settings.
    readonly property var widgets: [
        {
            id: "clock",
            label: "Clock Widget",
            icon: "schedule"
        },
        {
            id: "weather",
            label: "Weather Widget",
            icon: "partly_cloudy_day"
        },
        {
            id: "cava",
            label: "Audio Wave Widget",
            icon: "graphic_eq"
        },
        {
            id: "bongo",
            label: "Bongo Cat",
            icon: "pets"
        }
    ]

    readonly property var dockPinned: state.dockPinned

    function setPinOrder(ids) {
        state.dockPinned = ids;
        stateFile.writeAdapter();
    }

    function togglePin(appId) {
        if (!appId)
            return;
        var next = state.dockPinned.slice();
        var i = next.indexOf(appId);
        if (i === -1)
            next.push(appId);
        else
            next.splice(i, 1);
        state.dockPinned = next;
        stateFile.writeAdapter();
    }

    readonly property var placeable: ["clock", "weather", "cava"]

    function isEnabled(widgetId) {
        return state[widgetId + "Enabled"] === true;
    }

    function toggle(widgetId) {
        state[widgetId + "Enabled"] = !isEnabled(widgetId);
        stateFile.writeAdapter();
    }

    // The saved position, or null while the widget sits at its default spot.
    function position(widgetId) {
        var x = state[widgetId + "X"], y = state[widgetId + "Y"];
        return x >= 0 && y >= 0 ? Qt.point(x, y) : null;
    }

    function setPositions(positions) {
        for (var id in positions) {
            state[id + "X"] = positions[id].x;
            state[id + "Y"] = positions[id].y;
        }
        stateFile.writeAdapter();
    }

    function resetPositions() {
        var out = {};
        placeable.forEach(id => out[id] = Qt.point(-1, -1));
        setPositions(out);
    }

    FileView {
        id: stateFile
        path: Quickshell.cachePath("desktop-widgets.json")
        watchChanges: false
        printErrors: false
        blockLoading: true

        JsonAdapter {
            id: state
            property bool clockEnabled: true
            property bool weatherEnabled: true
            property bool cavaEnabled: true
            property bool dockEnabled: true
            property bool bongoEnabled: true
            property var dockPinned: ["kitty", "zen-twilight", "org.gnome.Nautilus", "dev.zed.Zed", "spotify"]
            property real clockX: -1
            property real clockY: -1
            property real weatherX: -1
            property real weatherY: -1
            property real cavaX: -1
            property real cavaY: -1
        }
    }
}
