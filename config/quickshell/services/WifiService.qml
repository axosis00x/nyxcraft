import Quickshell
import Quickshell.Networking
import QtQuick

// Wi-Fi networks: scanning, connecting, passwords. DeviceList shows it; it has
// the same properties and functions as BluetoothService.
Scope {
    id: root

    readonly property string title: "Wi-Fi"
    readonly property var device: Networking.devices.values.find(d => d.type === DeviceType.Wifi) || null
    readonly property var wired: Networking.devices.values.find(d => d.type === DeviceType.Wired) || null
    readonly property bool wiredConnected: wired ? wired.connected : false
    readonly property bool available: device !== null
    readonly property bool powered: Networking.wifiEnabled
    readonly property var networks: device ? device.networks.values : []
    readonly property var current: networks.find(n => n.connected) || null

    // Sorted by whole signal bars, so rows don't swap places on every reading.
    readonly property var items: powered ? networks.filter(n => n.name !== "").sort((a, b) => rank(b) - rank(a) || bars(b) - bars(a) || a.name.localeCompare(b.name)) : []

    readonly property string emptyIcon: powered ? "wifi_find" : "wifi_off"
    readonly property string emptyText: !available ? "No Wi-Fi adapter" : !powered ? "Wi-Fi is off" : scanning ? "Looking for networks…" : "No networks found"
    readonly property string summary: {
        if (wiredConnected)
            return current ? "Wired + " + current.name : "Wired";
        if (!powered)
            return "Off";
        if (networks.some(n => n.stateChanging && !n.connected))
            return "Connecting…";
        return current ? current.name : "Not connected";
    }

    // Set while the list is open.
    property bool listening: false
    readonly property bool scanning: listening && powered && scanWindow.running

    // The network whose password is being asked for.
    property var authNetwork: null
    property bool authBusy: false
    property string authError: ""

    property var pending: null
    property bool pendingWasKnown: false
    property bool pendingQuiet: false

    signal failed(string message)

    onListeningChanged: {
        rescan();
        if (!listening)
            cancelAuth();
    }
    onDeviceChanged: rescan()
    onPoweredChanged: rescan()

    function rescan() {
        if (!device)
            return;
        device.scannerEnabled = false;
        if (listening && powered) {
            device.scannerEnabled = true;
            scanWindow.restart();
        }
    }

    function toggle() {
        Networking.wifiEnabled = !Networking.wifiEnabled;
    }

    function rank(n) {
        return n.connected ? 2 : (n.known ? 1 : 0);
    }

    function bars(n) {
        return Math.max(1, Math.min(4, Math.floor(n.signalStrength * 4) + 1));
    }

    function isOpen(n) {
        return n.security === WifiSecurityType.Open || n.security === WifiSecurityType.Owe;
    }

    function isEnterprise(n) {
        return [WifiSecurityType.Wpa3SuiteB192, WifiSecurityType.Wpa2Eap, WifiSecurityType.WpaEap, WifiSecurityType.DynamicWep, WifiSecurityType.Leap].indexOf(n.security) !== -1;
    }

    function section(n) {
        return !n || n.connected ? "" : (n.known ? "Saved" : "Available");
    }

    function icon(n) {
        return n ? ["network_wifi_1_bar", "network_wifi_2_bar", "network_wifi_3_bar", "signal_wifi_4_bar"][bars(n) - 1] : "";
    }

    function subtitle(n) {
        if (!n)
            return "";
        if (n.stateChanging)
            return n.connected ? "Disconnecting…" : "Connecting…";
        return [n.connected ? "Connected" : "", isOpen(n) ? "Open" : WifiSecurityType.toString(n.security), Math.round(n.signalStrength * 100) + "%"].filter(s => s !== "").join("  ·  ");
    }

    function busy(n) {
        return n ? n.stateChanging : false;
    }

    function locked(n) {
        return n ? !n.known && !isOpen(n) : false;
    }

    function removable(n) {
        return n ? n.known : false;
    }

    function remove(n) {
        n.forget();
    }

    function disconnect(n) {
        n.disconnect();
    }

    function activate(n) {
        if (!n || n.stateChanging || n.connected)
            return;
        if (isEnterprise(n) && !n.known) {
            Quickshell.execDetached(["kitty", "--class", "nmtui", "-e", "nmtui-connect", n.name]);
            return;
        }
        if (n.known || isOpen(n)) {
            cancelAuth();
            begin(n);
            n.connect();
            return;
        }
        if (authNetwork === n)
            cancelAuth();
        else
            askPassword(n, "");
    }

    function begin(n) {
        pending = n;
        pendingWasKnown = n.known;
        pendingQuiet = false;
        timeout.restart();
    }

    function askPassword(n, error) {
        if (authNetwork !== n)
            cancelAuth();
        authBusy = false;
        authError = error;
        authNetwork = n;
    }

    function cancelAuth() {
        if (authBusy)
            pendingQuiet = true;
        authNetwork = null;
        authBusy = false;
        authError = "";
    }

    function isWep(n) {
        return n ? n.security === WifiSecurityType.StaticWep : false;
    }

    function validPassword(psk) {
        if (!authNetwork)
            return false;
        if (isWep(authNetwork))
            return psk.length === 5 || psk.length === 13 || (/^[0-9a-fA-F]+$/.test(psk) && (psk.length === 10 || psk.length === 26));
        return (psk.length >= 8 && psk.length <= 63) || /^[0-9a-fA-F]{64}$/.test(psk);
    }

    readonly property string passwordHint: isWep(authNetwork) ? "WEP keys are 5 or 13 characters (10 or 26 hex digits)" : "At least 8 characters"

    function submitPassword(psk) {
        if (authBusy || !validPassword(psk))
            return;
        authBusy = true;
        authError = "";
        begin(authNetwork);
        authNetwork.connectWithPsk(psk);
    }

    function failureMessage(reason, wasKnown) {
        switch (reason) {
        case ConnectionFailReason.NoSecrets:
            return wasKnown ? "The saved password didn't work. Enter the current one." : "Wrong password. Check it and try again.";
        case ConnectionFailReason.WifiAuthTimeout:
            return "The network didn't answer in time. Try again.";
        case ConnectionFailReason.WifiNetworkLost:
            return "Lost the network. Move closer and try again.";
        default:
            return "Couldn't connect to this network.";
        }
    }

    function finish(ok, reason) {
        timeout.stop();
        var n = pending;
        var wasKnown = pendingWasKnown;
        pending = null;
        if (!n)
            return;
        if (ok) {
            if (authNetwork === n)
                cancelAuth();
            return;
        }
        // Don't keep a profile that never worked.
        if (!wasKnown && n.known)
            n.forget();
        if (isOpen(n) || pendingQuiet || !listening)
            failed("Couldn't connect to " + n.name + ". " + failureMessage(reason, wasKnown));
        else
            askPassword(n, failureMessage(reason, wasKnown));
    }

    Connections {
        target: root.pending
        ignoreUnknownSignals: true
        function onConnectionFailed(reason) {
            root.finish(false, reason);
        }
        function onConnectedChanged() {
            if (root.pending && root.pending.connected)
                root.finish(true, ConnectionFailReason.Unknown);
        }
    }

    Timer {
        id: timeout
        interval: 45000
        onTriggered: root.finish(false, ConnectionFailReason.WifiAuthTimeout)
    }

    Timer {
        id: scanWindow
        interval: 8000
    }
}
