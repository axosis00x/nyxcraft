import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Networking
import QtQuick
import QtQuick.Layouts
import "../../components/material"
import "../../services"
import "../../theme" as Palette

PopupPanel {
    id: root

    focus: false
    required property var levelsService

    property var notificationCenter
    property var bar

    property var media: null
    property var idleService: null
    property string powerProfile: "balanced"
    property bool powerProfileLoaded: false
    property string detailMode: "none"

    readonly property var wifiDevice: Networking.devices.values.find(d => d.type === DeviceType.Wifi) || null
    readonly property var wiredDevice: Networking.devices.values.find(d => d.type === DeviceType.Wired) || null
    readonly property bool wifiEnabled: Networking.wifiEnabled
    readonly property bool ethernetConnected: wiredDevice ? wiredDevice.connected : false
    readonly property var bluetoothAdapter: Bluetooth.defaultAdapter
    readonly property bool bluetoothLoaded: bluetoothAdapter !== null
    readonly property bool bluetoothEnabled: bluetoothAdapter ? bluetoothAdapter.enabled : false
    readonly property bool wifiScanning: wifiDevice ? wifiDevice.scannerEnabled : false
    readonly property bool bluetoothScanning: bluetoothAdapter ? bluetoothAdapter.discovering : false

    readonly property var wifiNetworks: wifiDevice ? wifiDevice.networks.values.filter(n => n.name !== "").sort((a, b) => wifiRank(b) - wifiRank(a) || b.signalStrength - a.signalStrength) : []

    readonly property var bluetoothDevices: bluetoothAdapter ? bluetoothAdapter.devices.values.filter(d => d.paired || d.connected || d.deviceName !== "").sort((a, b) => bluetoothRank(b) - bluetoothRank(a) || a.name.localeCompare(b.name)) : []

    property var authNetwork: null
    property bool authVisible: false
    property bool authBusy: false
    property string authError: ""

    property var pendingNetwork: null
    property bool pendingWasKnown: false

    property bool pendingQuiet: false
    property var pendingDevice: null
    property bool pendingDeviceConnecting: false
    readonly property bool dndEnabled: toggleState.dnd

    readonly property bool hyprsunsetEnabled: toggleState.hyprsunset

    readonly property int dayTemperature: 3500
    readonly property int dayGamma: 90

    readonly property int nightTemperature: toggleState.nightTemperature
    readonly property int nightGamma: toggleState.nightGamma

    function setNightTone(temperature, gamma) {
        toggleState.nightTemperature = Math.round(Math.max(1900, Math.min(4500, temperature)) / 50) * 50;
        toggleState.nightGamma = Math.round(Math.max(50, Math.min(100, gamma)));

        nightToneApply.restart();
    }

    Timer {
        id: nightToneApply
        interval: 150
        onTriggered: {
            if (root.hyprsunsetEnabled)
                root.applyScreenTone(true);
            toggleStateFile.writeAdapter();
        }
    }

    function applyScreenTone(night) {
        hyprsunsetSet.exec(["sh", "-c", "hyprctl hyprsunset temperature \"$1\" && hyprctl hyprsunset gamma \"$2\"", "hyprsunset", String(night ? nightTemperature : dayTemperature), String(night ? nightGamma : dayGamma)]);
    }
    property string powerProfilePending: ""

    readonly property bool keepAwake: idleService ? idleService.keepAwake : false

    readonly property var notifications: notificationCenter ? notificationCenter.notifications : []
    readonly property int notificationCount: notificationCenter ? notificationCenter.count : 0
    readonly property bool showingDetail: detailMode !== "none"

    readonly property var tabs: [
        {
            id: "overview",
            icon: "dashboard",
            label: "Overview"
        },
        {
            id: "controls",
            icon: "settings_suggest",
            label: "Controls"
        },
        {
            id: "notifications",
            icon: "notifications",
            label: "Notifications"
        },
        {
            id: "performance",
            icon: "speed",
            label: "Performance"
        }
    ]
    property int tab: 0
    // Set while opening on a specific tab, which beats the start-tab setting.
    property bool tabRequested: false
    onVisibleChanged: if (visible)
        overviewPage.reset()

    function openTab(id) {
        var i = tabs.findIndex(t => t.id === id);
        if (i < 0)
            return;
        tab = i;
        if (!visible || closing) {
            tabRequested = true;
            open();
        }
    }

    readonly property real controlsHeight: showingDetail ? Math.max(320, Math.min(maxHeight - 4, 380)) : controlsColumn.implicitHeight + 20
    readonly property real pageHeight: [overviewPage.implicitHeight, controlsHeight, notificationsPage.implicitHeight, performancePage.implicitHeight][tab]

    implicitWidth: Math.max(380, Math.min(maxWidth - 2, Palette.Theme.controlCenterWidth))

    implicitHeight: Math.min(maxHeight - 4, dashTabs.anchors.topMargin + dashTabs.implicitHeight + pageHeight)

    SystemStats {
        id: systemStats
        running: root.visible && (root.tab === 0 || root.tab === 3)
    }

    FileView {
        id: toggleStateFile
        path: Quickshell.cachePath("control-center-toggles.json")
        watchChanges: false
        blockLoading: true
        onLoaded: root.restoreToggles()

        onLoadFailed: root.restoreToggles()

        JsonAdapter {
            id: toggleState
            property bool hyprsunset: false
            property int nightTemperature: 2800
            property int nightGamma: 85
            property bool keepAwake: false
            property bool dnd: false
        }
    }

    Component.onCompleted: readPowerProfile()

    property bool togglesRestored: false
    function restoreToggles() {
        if (togglesRestored)
            return;
        togglesRestored = true;
        if (toggleState.dnd) {
            if (root.notificationCenter)
                root.notificationCenter.setDnd(true);
            setExternalDnd(true);
        }

        root.applyScreenTone(toggleState.hyprsunset);
    }

    IpcHandler {
        target: "controlcenter"
        function toggle(): void {
            root.toggle();
        }
        function open(): void {
            root.open();
        }
        function close(): void {
            root.close();
        }
        function tab(name: string): void {
            root.openTab(name);
        }
        function wifi(): void {
            root.open();
            root.detailMode = "wifi";
        }
        function bluetooth(): void {
            root.open();
            root.detailMode = "bluetooth";
        }
    }

    onAboutToOpen: {
        refreshAll();
        if (!tabRequested && Palette.Theme.dashStart !== "last")
            tab = tabs.findIndex(t => t.id === Palette.Theme.dashStart);
        tabRequested = false;
    }
    onAboutToClose: detailMode = "none"

    function refreshAll() {
        readPowerProfile();
        levelsService.refresh();
        syncDnd();
    }

    function toggleWifi() {
        Networking.wifiEnabled = !Networking.wifiEnabled;
    }

    function toggleNetwork() {
        toggleWifi();
    }

    function openWifiList() {
        detailMode = detailMode === "wifi" ? "none" : "wifi";
    }

    onDetailModeChanged: {
        if (detailMode !== "none")
            tab = 1;
        if (wifiDevice)
            wifiDevice.scannerEnabled = detailMode === "wifi";
        setDiscovering(detailMode === "bluetooth");
        if (detailMode !== "wifi")
            cancelWifiAuth();
    }
    onWifiDeviceChanged: if (wifiDevice)
        wifiDevice.scannerEnabled = detailMode === "wifi"
    onBluetoothEnabledChanged: setDiscovering(detailMode === "bluetooth")

    readonly property var enterpriseSecurity: [WifiSecurityType.Wpa3SuiteB192, WifiSecurityType.Wpa2Eap, WifiSecurityType.WpaEap, WifiSecurityType.DynamicWep, WifiSecurityType.Leap]

    function wifiRank(n) {
        return n.connected ? 2 : (n.known ? 1 : 0);
    }

    function isOpenNetwork(n) {
        return n.security === WifiSecurityType.Open || n.security === WifiSecurityType.Owe;
    }

    function isEnterpriseNetwork(n) {
        return enterpriseSecurity.indexOf(n.security) !== -1;
    }

    function isWepNetwork(n) {
        return n.security === WifiSecurityType.StaticWep;
    }

    function validPassword(n, psk) {
        if (!n)
            return false;
        if (isWepNetwork(n))
            return psk.length === 5 || psk.length === 13 || (/^[0-9a-fA-F]+$/.test(psk) && (psk.length === 10 || psk.length === 26));
        return (psk.length >= 8 && psk.length <= 63) || /^[0-9a-fA-F]{64}$/.test(psk);
    }

    function passwordHint(n) {
        return n && isWepNetwork(n) ? "WEP keys are 5 or 13 characters (10 or 26 hex digits)" : "At least 8 characters";
    }

    function wifiSection(n) {
        return n.connected ? "Connected" : (n.known ? "Saved" : "Available");
    }

    function wifiSignalIcon(n) {
        var s = n.signalStrength;
        return s >= 0.75 ? "signal_wifi_4_bar" : s >= 0.5 ? "network_wifi_3_bar" : s >= 0.25 ? "network_wifi_2_bar" : "network_wifi_1_bar";
    }

    function wifiSubtitle(n) {
        return [isOpenNetwork(n) ? "Open" : WifiSecurityType.toString(n.security), Math.round(n.signalStrength * 100) + "%"].join("  ·  ");
    }

    function wifiAction(n) {
        if (n.stateChanging)
            return n.connected ? "Disconnecting…" : "Connecting…";
        return n.connected ? "Disconnect" : "Connect";
    }

    function activateWifi(n) {
        if (!n || n.stateChanging)
            return;
        if (n.connected) {
            n.disconnect();
            return;
        }

        if (isEnterpriseNetwork(n) && !n.known) {
            Quickshell.execDetached(["kitty", "--class", "nmtui", "-e", "nmtui-connect", n.name]);
            return;
        }
        if (n.known || isOpenNetwork(n)) {
            beginConnect(n);
            n.connect();
            return;
        }
        requestWifiAuth(n, "");
    }

    function beginConnect(n) {
        pendingNetwork = n;
        pendingWasKnown = n.known;
        pendingQuiet = false;
        connectTimeout.restart();
    }

    function requestWifiAuth(n, error) {
        authNetwork = n;
        authError = error;
        authBusy = false;
        authVisible = true;
    }

    function submitWifiAuth(psk) {
        if (!authNetwork || authBusy || !validPassword(authNetwork, psk))
            return;
        authBusy = true;
        authError = "";
        beginConnect(authNetwork);
        authNetwork.connectWithPsk(psk);
    }

    function cancelWifiAuth() {
        if (authBusy)
            pendingQuiet = true;
        authVisible = false;
        authBusy = false;
        authError = "";
        authNetwork = null;
    }

    function connectFailureMessage(reason, wasKnown) {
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

    function finishConnect(ok, reason) {
        connectTimeout.stop();
        var n = pendingNetwork;
        var wasKnown = pendingWasKnown;
        pendingNetwork = null;
        if (!n)
            return;
        if (ok) {
            if (authNetwork === n)
                cancelWifiAuth();
            return;
        }

        if (!wasKnown && n.known)
            n.forget();
        if (isOpenNetwork(n) || pendingQuiet) {
            notify("Wi-Fi", "Couldn't connect to " + n.name + ". " + connectFailureMessage(reason, wasKnown));
            return;
        }
        requestWifiAuth(n, connectFailureMessage(reason, wasKnown));
    }

    function notify(title, body) {
        Quickshell.execDetached(["notify-send", "-a", "Control center", title, body]);
    }

    function setDiscovering(on) {
        var a = bluetoothAdapter;
        if (a && a.enabled && a.discovering !== on)
            a.discovering = on;
    }

    function bluetoothRank(d) {
        return d.connected ? 2 : (d.paired ? 1 : 0);
    }

    function bluetoothSection(d) {
        return d.connected ? "Connected" : (d.paired ? "Paired" : "Available");
    }

    function bluetoothBusy(d) {
        return d.pairing || d.state === BluetoothDeviceState.Connecting || d.state === BluetoothDeviceState.Disconnecting;
    }

    function bluetoothDeviceIcon(d) {
        var map = {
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
        };
        return map[d.icon] || "bluetooth";
    }

    function bluetoothSubtitle(d) {
        if (d.pairing)
            return "Pairing…";
        if (d.state === BluetoothDeviceState.Connecting)
            return "Connecting…";
        if (d.state === BluetoothDeviceState.Disconnecting)
            return "Disconnecting…";
        if (d.connected)
            return "Connected" + (d.batteryAvailable ? "  ·  " + Math.round(d.battery * 100) + "% battery" : "");
        return d.paired ? "Paired" : "Available";
    }

    function bluetoothAction(d) {
        if (bluetoothBusy(d))
            return bluetoothSubtitle(d);
        return d.connected ? "Disconnect" : (d.paired ? "Connect" : "Pair");
    }

    function activateBluetooth(d) {
        if (!d || bluetoothBusy(d))
            return;
        if (d.connected) {
            d.disconnect();
            return;
        }
        pendingDevice = d;
        pendingDeviceConnecting = false;
        bluetoothTimeout.restart();
        if (d.paired)
            d.connect();
        else
            d.pair();
    }

    function finishBluetooth(ok) {
        bluetoothTimeout.stop();
        var d = pendingDevice;
        pendingDevice = null;
        pendingDeviceConnecting = false;
        if (d && !ok)
            notify("Bluetooth", "Couldn't connect to " + d.name);
    }

    function readPowerProfile() {
        powerProfileRead.exec(["powerprofilesctl", "get"]);
    }

    function parsePowerProfile(data) {
        if (powerProfilePending !== "")
            return;
        powerProfile = data.trim() || powerProfile;
        powerProfileLoaded = true;
    }

    function cyclePowerProfile() {
        var next = "balanced";
        if (powerProfile === "balanced")
            next = "power-saver";
        else if (powerProfile === "power-saver")
            next = "performance";
        setPowerProfile(next);
    }

    function setPowerProfile(profile) {
        if (profile === powerProfile && powerProfilePending === "")
            return;
        powerProfile = profile;
        powerProfileLoaded = true;
        powerProfilePending = profile;
        powerProfileSet.exec(["powerprofilesctl", "set", profile]);
    }

    function toggleBluetooth() {
        var a = bluetoothAdapter;
        if (!a)
            return;
        if (a.enabled) {
            a.enabled = false;
            return;
        }

        if (a.state === BluetoothAdapterState.Blocked)
            rfkillUnblock.exec(["rfkill", "unblock", "bluetooth"]);
        else
            a.enabled = true;
    }

    function openBluetoothList() {
        detailMode = detailMode === "bluetooth" ? "none" : "bluetooth";
    }

    function closeDetailWindow(animated) {
        detailMode = "none";
    }

    function openWiremix() {
        wiremixLaunch.exec(["kitty", "--class", "wiremix", "-e", "wiremix"]);
    }

    function micIcon() {
        return root.levelsService.micMuted ? "\ue02b" : "\ue029";
    }

    function wifiIcon() {
        return root.wifiEnabled ? "\ue1ba" : "\ue648";
    }

    function networkIcon() {
        return root.ethernetConnected ? ethernetIcon() : wifiIcon();
    }

    function networkActive() {
        return root.ethernetConnected || root.wifiEnabled;
    }

    function networkSubtitle() {
        var networks = root.wifiDevice ? root.wifiDevice.networks.values : [];
        var current = networks.find(n => n.connected);
        if (root.ethernetConnected)
            return current ? "Wired + " + current.name : "Wired";
        if (!root.wifiEnabled)
            return "Off";
        if (networks.some(n => n.stateChanging && !n.connected))
            return "Connecting…";
        return current ? current.name : "Not connected";
    }

    function gameModeIcon() {
        return "\ue6ec";
    }

    function powerIcon() {
        if (root.powerProfile === "power-saver")
            return "\ue9e4";
        if (root.powerProfile === "performance")
            return "\uea0b";
        return "\ue8d4";
    }

    function powerProfileShapeRadius() {
        if (root.powerProfile === "power-saver")
            return 31;
        if (root.powerProfile === "performance")
            return 4;
        return Palette.Theme.radiusMedium;
    }

    function bluetoothTileSubtitle() {
        if (!root.bluetoothLoaded)
            return "Unavailable";
        if (!root.bluetoothEnabled)
            return "Off";
        if (root.bluetoothDevices.some(d => d.state === BluetoothDeviceState.Connecting))
            return "Connecting…";
        var connected = root.bluetoothDevices.filter(d => d.connected);
        return connected.length === 1 ? connected[0].name : connected.length > 1 ? connected.length + " devices" : "On";
    }

    function bluetoothIcon() {
        return "\ue1a7";
    }

    function syncDnd() {
        if (root.notificationCenter && typeof root.notificationCenter.setDnd === "function")
            root.notificationCenter.setDnd(toggleState.dnd);
    }

    function toggleDnd() {
        toggleState.dnd = !toggleState.dnd;
        toggleStateFile.writeAdapter();
        if (root.notificationCenter && typeof root.notificationCenter.setDnd === "function")
            root.notificationCenter.setDnd(toggleState.dnd);
        setExternalDnd(toggleState.dnd);
    }

    function setExternalDnd(enabled) {
        dndSet.exec(["sh", "-c", enabled ? "command -v makoctl >/dev/null 2>&1 && makoctl mode -a do-not-disturb; command -v swaync-client >/dev/null 2>&1 && swaync-client -dn" : "command -v makoctl >/dev/null 2>&1 && makoctl mode -r do-not-disturb; command -v swaync-client >/dev/null 2>&1 && swaync-client -df"]);
    }

    function clearAllNotifications() {
        if (root.notificationCenter)
            root.notificationCenter.clearAll();
        notificationClear.exec(["sh", "-c", "command -v swaync-client >/dev/null 2>&1 && swaync-client -C"]);
    }

    function toggleHyprsunset() {
        toggleState.hyprsunset = !toggleState.hyprsunset;
        toggleStateFile.writeAdapter();
        if (hyprsunsetEnabled) {
            root.applyScreenTone(true);
        } else {
            root.applyScreenTone(false);
        }
    }

    function hyprsunsetIcon() {
        return "";
    }

    function toggleKeepAwake() {
        if (root.idleService)
            root.idleService.toggleKeepAwake();
    }

    function keepAwakeIcon() {
        return "\uefef";
    }
    function ethernetIcon() {
        return "\ueb2f";
    }

    function volumeIcon() {
        if (root.levelsService.muted || root.levelsService.volume <= 0.01)
            return "\ue04f";
        if (root.levelsService.volume < 0.5)
            return "\ue04d";
        return "\ue050";
    }

    function brightnessIcon() {
        if (root.levelsService.brightness < 0.5)
            return "\ue1ab";
        return "\ue1ac";
    }

    Connections {
        target: root.pendingNetwork
        ignoreUnknownSignals: true
        function onConnectionFailed(reason) {
            root.finishConnect(false, reason);
        }
        function onConnectedChanged() {
            if (root.pendingNetwork && root.pendingNetwork.connected)
                root.finishConnect(true, ConnectionFailReason.Unknown);
        }
    }

    Timer {
        id: connectTimeout
        interval: 45000
        onTriggered: root.finishConnect(false, ConnectionFailReason.WifiAuthTimeout)
    }

    Connections {
        target: root.pendingDevice
        ignoreUnknownSignals: true
        function onPairedChanged() {
            var d = root.pendingDevice;
            if (d && d.paired) {
                d.trusted = true;
                d.connect();
            }
        }
        function onPairingChanged() {
            var d = root.pendingDevice;
            if (d && !d.pairing && !d.paired)
                root.finishBluetooth(false);
        }
        function onStateChanged() {
            var d = root.pendingDevice;
            if (!d)
                return;
            if (d.state === BluetoothDeviceState.Connecting)
                root.pendingDeviceConnecting = true;
            else if (d.state === BluetoothDeviceState.Disconnected && root.pendingDeviceConnecting)
                root.finishBluetooth(false);
        }
        function onConnectedChanged() {
            if (root.pendingDevice && root.pendingDevice.connected)
                root.finishBluetooth(true);
        }
    }

    Timer {
        id: bluetoothTimeout
        interval: 40000
        onTriggered: root.finishBluetooth(false)
    }

    Process {
        id: rfkillUnblock
        onExited: if (root.bluetoothAdapter)
            root.bluetoothAdapter.enabled = true
    }

    Process {
        id: powerProfileRead
        command: ["powerprofilesctl", "get"]

        stdout: SplitParser {
            splitMarker: "\n"
            onRead: data => root.parsePowerProfile(data)
        }
    }

    Process {
        id: powerProfileSet
        onExited: {
            root.powerProfilePending = "";
            root.readPowerProfile();
        }
    }

    Process {
        id: wiremixLaunch
    }

    Process {
        id: dndSet
    }

    Process {
        id: notificationClear
    }

    Process {
        id: hyprsunsetSet
    }

    Tabs {
        id: dashTabs
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: 6
        tabs: root.tabs
        current: root.tab
        onPicked: index => root.tab = index
    }

    Item {
        id: pageArea
        anchors.top: dashTabs.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom

        TabPage {
            anchors.fill: parent
            index: 0
            current: root.tab

            OverviewTab {
                id: overviewPage
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                media: root.media
                stats: systemStats
                active: root.visible && root.tab === 0
            }
        }

        TabPage {
            anchors.fill: parent
            index: 2
            current: root.tab

            NotificationsTab {
                id: notificationsPage
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                center: root
            }
        }

        TabPage {
            anchors.fill: parent
            index: 3
            current: root.tab

            PerformanceTab {
                id: performancePage
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                stats: systemStats
            }
        }
    }

    RowLayout {
        id: controlsPage
        anchors.fill: pageArea
        spacing: 0

        readonly property bool shown: root.tab === 1
        opacity: shown ? 1 : 0
        visible: opacity > 0.01
        enabled: shown

        Behavior on opacity {
            FadeMotion {}
        }

        transform: Translate {
            x: controlsPage.shown ? 0 : (root.tab > 1 ? -28 : 28)

            Behavior on x {
                SpringMotion {}
            }
        }

        Item {
            id: contentArea
            Layout.fillWidth: true
            Layout.fillHeight: true

            Item {
                id: normalView
                anchors.fill: parent
                opacity: root.showingDetail ? 0 : 1
                scale: root.showingDetail ? 0.98 : 1
                transformOrigin: Item.Top
                enabled: !root.showingDetail
                visible: opacity > 0.01

                Behavior on opacity {
                    FadeMotion {
                        fast: false
                    }
                }

                Behavior on scale {
                    SpringMotion {
                        bouncy: true
                    }
                }

                ColumnLayout {
                    id: controlsColumn
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        DotMatrix {
                            visible: Palette.Theme.showGlyph
                            Layout.preferredWidth: connectionRows.implicitHeight
                            Layout.preferredHeight: connectionRows.implicitHeight
                            running: controlsPage.shown && !root.showingDetail && root.visible && Palette.Theme.showGlyph
                        }

                        ColumnLayout {
                            id: connectionRows
                            Layout.fillWidth: true
                            spacing: 10

                            ConnectionPill {
                                Layout.fillWidth: true
                                icon: root.networkIcon()
                                title: "Network"
                                subtitle: root.networkSubtitle()
                                active: root.networkActive()
                                onClicked: root.toggleNetwork()
                                onOpenList: root.openWifiList()
                            }

                            ConnectionPill {
                                Layout.fillWidth: true
                                icon: root.bluetoothIcon()
                                title: "Bluetooth"
                                subtitle: root.bluetoothTileSubtitle()
                                active: root.bluetoothLoaded && root.bluetoothEnabled
                                onClicked: root.toggleBluetooth()
                                onOpenList: root.openBluetoothList()
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Surface {
                            Layout.fillWidth: true
                            Layout.preferredHeight: slidersInner.implicitHeight + 20
                            radius: Palette.Theme.radiusSmall
                            color: Palette.Theme.surfaceContainerLow
                            tintOpacity: 0.025

                            ColumnLayout {
                                id: slidersInner
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 2

                                ControlSlider {
                                    Layout.fillWidth: true
                                    iconGlyph: root.volumeIcon()
                                    accent: Palette.Theme.blue
                                    value: root.levelsService.volume
                                    onIconClicked: root.levelsService.toggleMute()
                                    onIconRightClicked: root.openWiremix()
                                    onValueRequested: value => root.levelsService.setVolume(value)
                                }

                                ControlSlider {
                                    Layout.fillWidth: true
                                    iconGlyph: root.brightnessIcon()
                                    accent: Palette.Theme.yellow
                                    value: root.levelsService.brightness
                                    onValueRequested: value => root.levelsService.setBrightness(value)
                                }

                                ControlSlider {
                                    Layout.fillWidth: true
                                    iconGlyph: root.micIcon()
                                    accent: Palette.Theme.purple
                                    value: root.levelsService.mic
                                    onIconClicked: root.levelsService.toggleMicMute()
                                    onValueRequested: value => root.levelsService.setMic(value)
                                }
                            }
                        }

                        Surface {
                            Layout.preferredHeight: slidersInner.implicitHeight + 20
                            Layout.preferredWidth: slidersInner.implicitHeight + 20
                            radius: Palette.Theme.radiusSmall
                            color: Palette.Theme.surfaceContainerLow
                            tintOpacity: 0.025

                            GridLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                columns: 2
                                columnSpacing: 10
                                rowSpacing: 10

                                Tile {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    iconOnly: true
                                    icon: root.hyprsunsetIcon()
                                    title: "Night"
                                    tint: Palette.Theme.purple
                                    active: root.hyprsunsetEnabled
                                    onClicked: root.toggleHyprsunset()
                                }

                                Tile {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    iconOnly: true
                                    icon: root.gameModeIcon()
                                    title: "Game Mode"
                                    tint: Palette.Theme.blue
                                    active: root.dndEnabled
                                    onClicked: root.toggleDnd()
                                }

                                Tile {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    iconOnly: true
                                    icon: root.keepAwakeIcon()
                                    title: "Keep Awake"
                                    tint: Palette.Theme.green
                                    active: root.keepAwake
                                    onClicked: root.toggleKeepAwake()
                                }

                                Tile {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    iconOnly: true
                                    icon: root.powerIcon()
                                    title: "Power"
                                    tint: Palette.Theme.orange
                                    active: root.powerProfileLoaded
                                    shapeRadius: root.powerProfileShapeRadius()
                                    pulseKey: root.powerProfile
                                    onClicked: root.cyclePowerProfile()
                                }
                            }
                        }
                    }
                }
            }

            Item {
                id: detailView
                anchors.fill: parent
                anchors.margins: 12
                opacity: root.showingDetail ? 1 : 0
                scale: root.showingDetail ? 1 : 0.98
                transformOrigin: Item.Top
                enabled: root.showingDetail

                visible: opacity > 0.01

                Behavior on opacity {
                    FadeMotion {
                        fast: false
                    }
                }

                Behavior on scale {
                    SpringMotion {
                        bouncy: true
                    }
                }

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        IconButton {
                            icon: "\ue5c4"
                            implicitWidth: 28
                            implicitHeight: 28
                            onClicked: root.closeDetailWindow(true)
                        }

                        StyledText {
                            text: root.detailMode === "wifi" ? "Wi-Fi" : "Bluetooth"
                            font.weight: Font.DemiBold
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        ToggleSwitch {
                            Layout.alignment: Qt.AlignVCenter
                            checked: root.detailMode === "wifi" ? root.wifiEnabled : root.bluetoothEnabled
                            onToggled: {
                                if (root.detailMode === "wifi")
                                    root.toggleWifi();
                                else
                                    root.toggleBluetooth();
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        StyledText {
                            anchors.centerIn: parent
                            text: root.detailMode === "wifi" ? (!root.wifiEnabled ? "Wi-Fi is off" : root.wifiScanning ? "Scanning…" : "No networks") : (!root.bluetoothEnabled ? "Bluetooth is off" : root.bluetoothScanning ? "Looking for devices…" : "No devices")
                            color: Palette.Theme.textMuted
                            font.pixelSize: Palette.Theme.fontSizeSmall
                            visible: detailList.count === 0
                        }

                        ListView {
                            id: detailList

                            anchors.fill: parent
                            clip: true
                            spacing: 0

                            model: root.detailMode === "wifi" ? root.wifiNetworks : root.bluetoothDevices
                            cacheBuffer: 240
                            boundsBehavior: Flickable.StopAtBounds
                            acceptedButtons: Qt.NoButton

                            WheelScroll {
                                view: detailList
                            }

                            currentIndex: -1

                            HoverHandler {
                                id: detailHover
                            }

                            highlightFollowsCurrentItem: false
                            highlight: MovingHighlight {
                                target: detailHover.hovered && detailList.currentItem ? detailList.currentItem.row : null
                                radius: Palette.Theme.radiusSmall
                            }

                            delegate: Column {
                                id: entry

                                required property var modelData
                                required property int index

                                readonly property bool wifi: root.detailMode === "wifi"
                                readonly property string section: wifi ? root.wifiSection(modelData) : root.bluetoothSection(modelData)
                                readonly property var previous: index > 0 ? ListView.view.model[index - 1] : null
                                readonly property bool firstOfSection: !previous || section !== (wifi ? root.wifiSection(previous) : root.bluetoothSection(previous))

                                property alias row: deviceRow

                                width: ListView.view.width

                                StyledText {
                                    visible: entry.firstOfSection
                                    text: entry.section
                                    color: Palette.Theme.textMuted
                                    font.family: Palette.Theme.fontMono
                                    font.pixelSize: Palette.Theme.fontSizeXs
                                    font.weight: Font.DemiBold
                                    topPadding: 10
                                    bottomPadding: 4
                                    leftPadding: 4
                                }

                                DeviceRow {
                                    id: deviceRow
                                    width: parent.width
                                    onHoveredChanged: if (hovered)
                                        entry.ListView.view.currentIndex = entry.index
                                    iconGlyph: entry.wifi ? root.wifiSignalIcon(entry.modelData) : root.bluetoothDeviceIcon(entry.modelData)
                                    title: entry.modelData.name
                                    subtitle: entry.wifi ? root.wifiSubtitle(entry.modelData) : root.bluetoothSubtitle(entry.modelData)
                                    active: entry.modelData.connected
                                    actionLabel: entry.wifi ? root.wifiAction(entry.modelData) : root.bluetoothAction(entry.modelData)
                                    onActionClicked: {
                                        if (entry.wifi)
                                            root.activateWifi(entry.modelData);
                                        else
                                            root.activateBluetooth(entry.modelData);
                                    }
                                }
                            }
                        }
                    }
                }

                Item {
                    id: authLayer

                    property bool reveal: false
                    readonly property bool hasError: root.authError !== ""
                    readonly property bool valid: root.validPassword(root.authNetwork, authPasswordInput.text)

                    anchors.fill: parent
                    z: 10
                    opacity: root.authVisible ? 1 : 0
                    visible: opacity > 0.01

                    Behavior on opacity {
                        FadeMotion {}
                    }

                    Connections {
                        target: root

                        function onAuthVisibleChanged() {
                            if (!root.authVisible)
                                return;
                            authPasswordInput.text = "";
                            authLayer.reveal = false;
                            authPasswordInput.forceActiveFocus();
                        }

                        function onAuthErrorChanged() {
                            if (root.authError === "")
                                return;
                            authPasswordInput.forceActiveFocus();
                            authPasswordInput.selectAll();
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: Palette.Theme.radiusLarge
                        color: Qt.rgba(0, 0, 0, 0.55)
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: root.cancelWifiAuth()
                    }

                    Rectangle {
                        id: authCard
                        anchors.centerIn: parent
                        width: Math.min(320, parent.width - 32)
                        implicitHeight: authColumn.implicitHeight + 40
                        radius: Palette.Theme.radiusLarge
                        color: Palette.Theme.surfaceContainerHigh
                        scale: root.authVisible ? 1 : 0.92

                        Behavior on scale {
                            SpringMotion {}
                        }

                        MouseArea {
                            anchors.fill: parent
                        }

                        ColumnLayout {
                            id: authColumn
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 20
                            spacing: 14

                            Rectangle {
                                Layout.alignment: Qt.AlignHCenter
                                implicitWidth: 48
                                implicitHeight: 48
                                radius: 24
                                color: authLayer.hasError ? Qt.alpha(Palette.Theme.errorColor, 0.16) : Palette.Theme.accentTonal

                                Behavior on color {
                                    ColorMotion {}
                                }

                                Icon {
                                    anchors.centerIn: parent
                                    text: "wifi_password"
                                    color: authLayer.hasError ? Palette.Theme.errorColor : Palette.Theme.accent
                                    font.pixelSize: Palette.Theme.iconSizeLarge
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 4

                                StyledText {
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    text: root.authNetwork ? root.authNetwork.name : ""
                                    font.pixelSize: Palette.Theme.fontSizeTitle
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }

                                StyledText {
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    text: root.authNetwork ? "Enter the password for this " + WifiSecurityType.toString(root.authNetwork.security) + " network" : ""
                                    color: Palette.Theme.textMuted
                                    font.pixelSize: Palette.Theme.fontSizeXs
                                    wrapMode: Text.WordWrap
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 44
                                radius: Palette.Theme.radiusMedium
                                color: Palette.Theme.surfaceContainerHighest
                                border.width: authPasswordInput.activeFocus || authLayer.hasError ? 2 : 0
                                border.color: authLayer.hasError ? Palette.Theme.errorColor : Palette.Theme.accent

                                Behavior on border.color {
                                    ColorMotion {}
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 14
                                    anchors.rightMargin: 6
                                    spacing: 10

                                    Icon {
                                        text: "lock"
                                        color: Palette.Theme.textMuted
                                        font.pixelSize: Palette.Theme.iconSizeSmall
                                    }

                                    Item {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true

                                        TextInput {
                                            id: authPasswordInput
                                            anchors.fill: parent
                                            verticalAlignment: TextInput.AlignVCenter
                                            echoMode: authLayer.reveal ? TextInput.Normal : TextInput.Password
                                            color: Palette.Theme.textPrimary
                                            selectionColor: Palette.Theme.accent
                                            selectedTextColor: Palette.Theme.accentText
                                            font.family: Palette.Theme.fontSans
                                            font.pixelSize: Palette.Theme.fontSizeBody
                                            selectByMouse: true
                                            readOnly: root.authBusy
                                            clip: true

                                            Keys.onEscapePressed: root.cancelWifiAuth()
                                            onAccepted: root.submitWifiAuth(text)
                                        }

                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            visible: authPasswordInput.text.length === 0
                                            text: "Password"
                                            color: Palette.Theme.textMuted
                                            font: authPasswordInput.font
                                        }
                                    }

                                    IconButton {
                                        icon: authLayer.reveal ? "visibility_off" : "visibility"
                                        implicitWidth: 32
                                        implicitHeight: 32
                                        onClicked: authLayer.reveal = !authLayer.reveal
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Icon {
                                    Layout.alignment: Qt.AlignTop
                                    text: root.authBusy ? "progress_activity" : (authLayer.hasError ? "error" : "info")
                                    color: authLayer.hasError ? Palette.Theme.errorColor : (root.authBusy ? Palette.Theme.accent : Palette.Theme.textMuted)
                                    font.pixelSize: Palette.Theme.iconSizeSmall

                                    RotationAnimator on rotation {
                                        running: root.authBusy
                                        from: 0
                                        to: 360
                                        duration: 900
                                        loops: Animation.Infinite
                                        onRunningChanged: if (!running)
                                            target.rotation = 0
                                    }
                                }

                                StyledText {
                                    Layout.fillWidth: true
                                    text: root.authBusy ? "Connecting…" : (authLayer.hasError ? root.authError : root.passwordHint(root.authNetwork))
                                    color: authLayer.hasError ? Palette.Theme.errorColor : Palette.Theme.textMuted
                                    font.pixelSize: Palette.Theme.fontSizeXs
                                    wrapMode: Text.WordWrap
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                Item {
                                    Layout.fillWidth: true
                                }

                                Chip {
                                    label: "Cancel"
                                    chipHeight: 34
                                    horizontalPadding: 32
                                    fontPixelSize: Palette.Theme.fontSizeSmall
                                    onClicked: root.cancelWifiAuth()
                                }

                                Chip {
                                    label: root.authBusy ? "Connecting…" : "Connect"
                                    active: true
                                    chipHeight: 34
                                    horizontalPadding: 32
                                    fontPixelSize: Palette.Theme.fontSizeSmall
                                    enabled: authLayer.valid && !root.authBusy
                                    opacity: enabled ? 1 : 0.45
                                    onClicked: root.submitWifiAuth(authPasswordInput.text)

                                    Behavior on opacity {
                                        FadeMotion {}
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
