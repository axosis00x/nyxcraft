import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import QtQuick

// Bluetooth devices: searching, pairing, connecting. DeviceList shows it; it has
// the same properties and functions as WifiService.
Scope {
    id: root

    readonly property string title: "Bluetooth"
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null
    readonly property bool powered: adapter ? adapter.enabled : false
    readonly property var connectedDevices: items.filter(d => d.connected)
    readonly property var items: powered ? adapter.devices.values.filter(d => d.paired || d.connected || d.deviceName !== "").sort((a, b) => rank(b) - rank(a) || a.name.localeCompare(b.name)) : []

    readonly property string emptyIcon: powered ? "bluetooth_searching" : "bluetooth_disabled"
    readonly property string emptyText: !available ? "No Bluetooth adapter" : !powered ? "Bluetooth is off" : scanning ? "Looking for devices…" : "No devices found"
    readonly property string summary: {
        if (!available)
            return "Unavailable";
        if (!powered)
            return "Off";
        if (items.some(d => d.state === BluetoothDeviceState.Connecting))
            return "Connecting…";
        var on = connectedDevices;
        if (on.length === 1)
            return on[0].name;
        return on.length > 1 ? on.length + " devices" : "On";
    }

    // Set while the list is open.
    property bool listening: false
    readonly property bool scanning: listening && powered && scanWindow.running

    property var pending: null
    property bool pendingConnecting: false

    signal failed(string message)

    onListeningChanged: rescan()
    onPoweredChanged: rescan()

    function rescan() {
        if (!adapter || !adapter.enabled)
            return;
        if (adapter.discovering !== listening)
            adapter.discovering = listening;
        if (listening)
            scanWindow.restart();
    }

    function toggle() {
        if (!adapter)
            return;
        if (!adapter.enabled && adapter.state === BluetoothAdapterState.Blocked)
            unblock.exec(["rfkill", "unblock", "bluetooth"]);
        else
            adapter.enabled = !adapter.enabled;
    }

    function rank(d) {
        return d.connected ? 2 : (d.paired ? 1 : 0);
    }

    function percent(d) {
        return Math.round(d.battery * 100) + "%";
    }

    function section(d) {
        return !d || d.connected ? "" : (d.paired ? "Paired" : "Available");
    }

    function icon(d) {
        return d && ({
                "audio-headset": "headset_mic",
                "audio-headphones": "headphones",
                "audio-card": "speaker",
                "input-keyboard": "keyboard",
                "input-mouse": "mouse",
                "input-gaming": "sports_esports",
                "input-tablet": "stylus",
                "phone": "smartphone",
                "computer": "computer",
                "video-display": "tv"
            })[d.icon] || "bluetooth";
    }

    function subtitle(d) {
        if (!d)
            return "";
        if (d.pairing)
            return "Pairing…";
        if (d.state === BluetoothDeviceState.Connecting)
            return "Connecting…";
        if (d.state === BluetoothDeviceState.Disconnecting)
            return "Disconnecting…";
        if (d.connected)
            return "Connected" + (d.batteryAvailable ? "  ·  " + percent(d) + " battery" : "");
        return d.paired ? "Not connected" : "Tap to pair";
    }

    function busy(d) {
        return d ? d.pairing || d.state === BluetoothDeviceState.Connecting || d.state === BluetoothDeviceState.Disconnecting : false;
    }

    function locked(d) {
        return false;
    }

    function removable(d) {
        return d ? d.paired : false;
    }

    function remove(d) {
        d.forget();
    }

    function disconnect(d) {
        d.disconnect();
    }

    function activate(d) {
        if (!d || busy(d) || d.connected)
            return;
        pending = d;
        pendingConnecting = false;
        timeout.restart();
        if (d.paired)
            d.connect();
        else
            d.pair();
    }

    function finish(ok) {
        timeout.stop();
        var d = pending;
        pending = null;
        pendingConnecting = false;
        if (d && !ok)
            failed("Couldn't connect to " + d.name);
    }

    Connections {
        target: root.pending
        ignoreUnknownSignals: true
        function onPairedChanged() {
            var d = root.pending;
            if (d && d.paired) {
                d.trusted = true;
                d.connect();
            }
        }
        function onPairingChanged() {
            var d = root.pending;
            if (d && !d.pairing && !d.paired)
                root.finish(false);
        }
        function onStateChanged() {
            var d = root.pending;
            if (!d)
                return;
            if (d.state === BluetoothDeviceState.Connecting)
                root.pendingConnecting = true;
            else if (d.state === BluetoothDeviceState.Disconnected && root.pendingConnecting)
                root.finish(false);
        }
        function onConnectedChanged() {
            if (root.pending && root.pending.connected)
                root.finish(true);
        }
    }

    Timer {
        id: timeout
        interval: 40000
        onTriggered: root.finish(false)
    }

    Timer {
        id: scanWindow
        interval: 12000
    }

    Process {
        id: unblock
        onExited: if (root.adapter)
            root.adapter.enabled = true
    }
}
