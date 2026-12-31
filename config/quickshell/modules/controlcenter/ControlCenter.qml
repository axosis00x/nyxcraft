import Quickshell
import Quickshell.Io
import QtQuick
import "../../components/material"
import "../../services"
import "../../theme" as Palette

PopupPanel {
    id: root

    focus: false
    required property var levelsService
    required property var wifi
    required property var bluetooth

    property var notificationCenter

    property var media: null
    property var idleService: null
    property string powerProfile: "balanced"
    property bool powerProfileLoaded: false
    property string detailMode: "none"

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

    // The network and Bluetooth lists are as tall as the overview.
    readonly property real controlsHeight: showingDetail ? overviewPage.implicitHeight : controlsPage.implicitHeight
    // Notifications are as tall as the controls; longer lists scroll.
    readonly property real pageHeight: [overviewPage.implicitHeight, controlsHeight, controlsPage.implicitHeight, performancePage.implicitHeight][tab]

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
            property bool dnd: false
        }
    }

    Component.onCompleted: readPowerProfile()

    property bool togglesRestored: false
    function restoreToggles() {
        if (togglesRestored)
            return;
        togglesRestored = true;
        syncDnd();
        if (toggleState.dnd)
            setExternalDnd(true);

        applyScreenTone(toggleState.hyprsunset);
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

    onDetailModeChanged: if (detailMode !== "none")
        tab = 1

    Binding {
        target: root.wifi
        property: "listening"
        value: root.visible && root.detailMode === "wifi"
    }
    Binding {
        target: root.bluetooth
        property: "listening"
        value: root.visible && root.detailMode === "bluetooth"
    }
    Connections {
        target: root.wifi
        function onFailed(message) {
            root.notify("Wi-Fi", message);
        }
    }
    Connections {
        target: root.bluetooth
        function onFailed(message) {
            root.notify("Bluetooth", message);
        }
    }

    function notify(title, body) {
        Quickshell.execDetached(["notify-send", "-a", "Control center", title, body]);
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

    function openWiremix() {
        wiremixLaunch.exec(["kitty", "--class", "wiremix", "-e", "wiremix"]);
    }

    function syncDnd() {
        if (notificationCenter)
            notificationCenter.setDnd(toggleState.dnd);
    }

    function toggleDnd() {
        toggleState.dnd = !toggleState.dnd;
        toggleStateFile.writeAdapter();
        syncDnd();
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
        applyScreenTone(toggleState.hyprsunset);
    }

    function toggleKeepAwake() {
        if (root.idleService)
            root.idleService.toggleKeepAwake();
    }

    Process {
        id: powerProfileRead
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
            index: 1
            current: root.tab

            ControlsTab {
                id: controlsPage
                anchors.fill: parent
                center: root
                active: root.visible && root.tab === 1
            }
        }

        TabPage {
            anchors.fill: parent
            index: 2
            current: root.tab

            NotificationsTab {
                anchors.fill: parent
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
}
