pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import "../../components/material"
import "../../services"
import "../../lib/settings-pages.js" as Pages
import "../../theme" as Palette

FloatingWindow {
    id: root

    property var controlCenter: null
    required property var levelsService
    property var widgetsService: null
    property var themeService: null
    property var barLayout: null
    property var shellSettings: null

    property string page: "overview"
    property string query: ""

    readonly property string activePage: query.trim() !== "" ? "search" : page

    property bool shown: false

    signal aboutToOpen

    readonly property alias displayService: displayService

    DisplayService {
        id: displayService
    }

    readonly property real cardWidth: 860
    readonly property real cardHeight: 560

    title: "nyxcraft-settings"
    visible: shown
    color: "transparent"
    BackgroundEffect.blurRegion: Palette.Theme.panelBlur ? cardBlur : null
    readonly property Region cardBlur: Region {
        item: card
    }
    implicitWidth: cardWidth
    implicitHeight: cardHeight

    minimumSize: Qt.size(640, 420)

    onVisibleChanged: {
        if (!visible)
            shown = false;
    }

    Component.onCompleted: aboutProcess.running = true

    readonly property var categories: Pages.categories
    readonly property var pageSections: Pages.pages
    readonly property var pageIds: categories.map(c => c.id).concat(["search"])

    IpcHandler {
        target: "settings"
        function toggle(): void {
            root.shown ? root.close() : root.open();
        }
        function open(): void {
            root.open();
        }
        function close(): void {
            root.close();
        }
        function openPage(name: string): void {
            root.openPage(name);
        }
    }

    function open() {
        if (shown)
            return;
        query = "";
        aboutToOpen();
        shown = true;

        restoreFloatingTimer.restart();
        if (controlCenter)
            controlCenter.refreshAll();
        if (themeService)
            themeService.refresh();
        aboutProcess.running = true;
        searchInput.forceActiveFocus();
    }

    function restoreFloating() {
        floatWindowProcess.exec(["hyprctl", "eval", "hl.dispatch(hl.dsp.window.float({window = \"title:nyxcraft-settings\", action = \"on\"})); hl.dispatch(hl.dsp.window.center({window = \"title:nyxcraft-settings\"}))"]);
    }

    Timer {
        id: restoreFloatingTimer
        interval: 100
        repeat: false
        onTriggered: root.restoreFloating()
    }

    Process {
        id: floatWindowProcess
    }

    function openPage(name) {
        open();
        if (name === "bar" || name === "dock")
            name = "appearance";
        if (pageIds.indexOf(name) !== -1 && name !== "search")
            page = name;
    }

    function close() {
        shown = false;
        searchInput.text = "";
    }

    function stepPage(delta) {
        var i = 0;
        for (var k = 0; k < categories.length; k++) {
            if (categories[k].id === page)
                i = k;
        }
        searchInput.text = "";
        page = categories[(i + delta + categories.length) % categories.length].id;
    }

    function back() {
        if (searchInput.text !== "")
            searchInput.text = "";
        else
            close();
    }

    // System controls. Everything else is a plain preference in ShellSettings.
    readonly property var switches: {
        var c = controlCenter, out = {
            island: {
                get: () => barLayout.island,
                set: on => barLayout.setIsland(on)
            },
            mirror: {
                get: () => displayService.mirror,
                set: on => displayService.setMirror(on)
            }
        };
        ["dock", "clock", "weather", "cava", "bongo"].forEach(id => out[id] = {
                get: () => widgetsService.isEnabled(id),
                set: () => widgetsService.toggle(id)
            });
        if (!c)
            return out;
        return Object.assign(out, {
            wifi: {
                get: () => c.wifiEnabled,
                set: () => c.toggleWifi()
            },
            bluetooth: {
                get: () => c.bluetoothEnabled,
                set: () => c.toggleBluetooth()
            },
            airplane: {
                get: () => !c.wifiEnabled && !c.bluetoothEnabled,
                set: on => {
                    if (c.wifiEnabled === on)
                        c.toggleWifi();
                    if (on && c.bluetoothEnabled)
                        c.toggleBluetooth();
                }
            },
            dnd: {
                get: () => c.dndEnabled,
                set: () => c.toggleDnd()
            },
            nightlight: {
                get: () => c.hyprsunsetEnabled,
                set: () => c.toggleHyprsunset()
            },
            keepawake: {
                get: () => c.keepAwake,
                set: () => c.toggleKeepAwake()
            },
            mute: {
                get: () => levelsService.muted,
                set: () => levelsService.toggleMute()
            },
            micmute: {
                get: () => levelsService.micMuted,
                set: () => levelsService.toggleMicMute()
            }
        });
    }

    // Sliders run 0..1.
    readonly property var levels: {
        var c = controlCenter;
        if (!c)
            return {};
        return {
            volume: {
                get: () => levelsService.volume,
                set: v => levelsService.setVolume(v)
            },
            brightness: {
                get: () => levelsService.brightness,
                set: v => levelsService.setBrightness(v)
            },
            mic: {
                get: () => levelsService.mic,
                set: v => levelsService.setMic(v)
            },
            nightwarmth: {
                get: () => (4500 - c.nightTemperature) / 2600,
                set: v => c.setNightTone(4500 - v * 2600, c.nightGamma),
                text: () => c.nightTemperature + " K"
            },
            nightgamma: {
                get: () => (c.nightGamma - 50) / 50,
                set: v => c.setNightTone(c.nightTemperature, 50 + v * 50),
                text: () => c.nightGamma + "%"
            }
        };
    }

    readonly property var choices: ({
            powerprofile: {
                get: () => controlCenter ? controlCenter.powerProfile : "",
                set: id => controlCenter.setPowerProfile(id)
            },
            barstyle: {
                get: () => barLayout.style,
                set: id => barLayout.setStyle(id)
            }
        })

    function flag(key) {
        return shellSettings.has(key) ? shellSettings.get(key) : (switches[key] ? switches[key].get() : false);
    }

    function setFlag(key, on) {
        if (flag(key) === on)
            return;
        if (shellSettings.has(key))
            setPreference(key, on);
        else if (switches[key])
            switches[key].set(on);
    }

    function choice(key) {
        return shellSettings.has(key) ? shellSettings.get(key) : choices[key].get();
    }

    function setChoice(key, id) {
        if (choice(key) === id)
            return;
        if (shellSettings.has(key))
            return setPreference(key, id);
        choices[key].set(id);
    }

    function level(key) {
        if (shellSettings.has(key))
            return shellSettings.fraction(key, shellSettings.get(key));
        return levels[key] ? levels[key].get() : 0;
    }

    function setLevel(key, value) {
        if (Math.abs(level(key) - value) < 0.001)
            return;
        if (shellSettings.has(key))
            setPreference(key, shellSettings.fromFraction(key, value));
        else if (levels[key])
            levels[key].set(value);
    }

    function levelText(key) {
        if (shellSettings.has(key))
            return shellSettings.display(key);
        return levels[key] && levels[key].text ? levels[key].text() : "";
    }

    // The - and + of a slider: about a twentieth of the range, in whole steps.
    function stepLevel(key, direction) {
        var size = 0.05;
        if (shellSettings.has(key)) {
            var rule = shellSettings.schema[key];
            var unit = rule.step || 1 / rule.show;
            size = Math.max(1, Math.round((rule.max - rule.min) / 20 / unit)) * unit / (rule.max - rule.min);
        }
        setLevel(key, Math.max(0, Math.min(1, level(key) + direction * size)));
    }

    // Changes apply at once; the notice offers to take the last one back.
    property var undoValues: null
    property string undoKey: ""

    property string promptText: ""
    property string promptAction: ""
    property var promptCallback: null
    property string noteText: ""
    readonly property string noticeText: promptText !== "" ? promptText : noteText

    function remember(text, key) {
        // One drag of a slider is one undo step.
        if (!key || key !== undoKey || !noteTimer.running)
            undoValues = Object.assign({}, shellSettings.values);
        undoKey = key || "";
        noteText = text;
        noteTimer.restart();
    }

    function setPreference(key, value) {
        remember("", key);
        shellSettings.set(key, value);
        var row = rowFor(key);
        var shown = shellSettings.schema[key].show ? shellSettings.display(key) : (typeof value === "boolean" ? (value ? "on" : "off") : value);
        noteText = (row ? row.title : key) + ": " + shown;
    }

    function undo() {
        shellSettings.restore(undoValues);
        noteTimer.stop();
        clearNote();
    }

    function clearNote() {
        noteText = "";
        undoValues = null;
        undoKey = "";
    }

    function ask(text, action, callback) {
        promptText = text;
        promptAction = action;
        promptCallback = callback;
    }

    Timer {
        id: noteTimer
        interval: 5000
        onTriggered: root.clearNote()
    }

    function rowFor(key) {
        for (var id in pageSections) {
            for (var section of pageSections[id]) {
                var row = section.rows.find(r => r.key === key);
                if (row)
                    return row;
            }
        }
        return null;
    }

    readonly property int batteryPercent: about.battery !== undefined && about.battery !== "" ? parseInt(about.battery) : -1
    readonly property bool batteryCharging: about.batstatus === "Charging"

    readonly property var profileNames: ({
            "power-saver": "Power saver",
            "balanced": "Balanced",
            "performance": "Performance"
        })

    function pct(v) {
        return Math.round(v * 100) + "%";
    }

    function subtitleFor(key) {
        switch (key) {
        case "appearance":
            return "Style, motion, bar and dock";
        case "dashboard":
            return "What the control center shows";
        case "windows":
            return "How Alt + Tab looks and behaves";
        case "notifications":
            return flag("dnd") ? "Do not disturb is on" : "Popups and on-screen display";
        case "widgets":
            return ["clock", "weather", "cava", "bongo"].filter(k => flag(k)).length + " of 4 widgets on";
        case "network":
            return "Wi-Fi " + (flag("wifi") ? "on" : "off") + "  ·  Bluetooth " + (flag("bluetooth") ? "on" : "off");
        case "display":
            return "Brightness " + pct(level("brightness")) + (flag("nightlight") ? "  ·  Night light on" : "");
        case "sound":
            return flag("mute") ? "Muted" : "Volume " + pct(level("volume"));
        case "power":
            return (batteryPercent >= 0 ? batteryPercent + "%" + (batteryCharging ? " charging" : "") + "  ·  " : "") + (profileNames[choice("powerprofile")] || "");
        case "themes":
            return themeService && themeService.activeTheme ? "Theme: " + themeService.activeTheme : "Theme and wallpaper";
        case "about":
            return about.host || "This device";
        case "mirror":
            if (!displayService.external)
                return "Applies when a second display is connected";
            return displayService.mirror ? "Built-in display shows " + displayService.mirrorSource : "Extend the desktop across both";
        default:
            return "";
        }
    }

    property var about: ({})

    function infoFor(key) {
        switch (key) {
        case "cpu":
            return stats.cpuThreads > 0 ? stats.cpuThreads + " threads" : "";
        case "ram":
            return stats.memoryTotal > 0 ? stats.gib(stats.memoryUsed) + " of " + stats.gib(stats.memoryTotal) + " GiB" : "";
        case "battery":
            return batteryPercent >= 0 ? batteryPercent + "%" + (batteryCharging ? " · charging" : "") : "No battery";
        default:
            return about[key] || "…";
        }
    }

    SystemStats {
        id: systemStats
        running: root.shown && root.page === "power"
    }
    property alias stats: systemStats

    Process {
        id: aboutProcess
        command: ["sh", "-c", "echo host=$(hostname); echo os=$(. /etc/os-release; echo \"$PRETTY_NAME\"); echo kernel=$(uname -r); echo uptime=$(awk '{d=int($1/86400); h=int(($1%86400)/3600); m=int(($1%3600)/60); s=\"\"; if(d>0) s=d \"d \"; if(h>0||d>0) s=s h \"h \"; printf \"%s%dm\", s, m}' /proc/uptime); echo user=$USER; echo battery=$(cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -n1); echo batstatus=$(cat /sys/class/power_supply/BAT*/status 2>/dev/null | head -n1)"]
        stdout: StdioCollector {
            onStreamFinished: {
                var out = {};
                text.split("\n").forEach(line => {
                    var i = line.indexOf("=");
                    if (i > 0)
                        out[line.slice(0, i)] = line.slice(i + 1);
                });
                root.about = out;
            }
        }
    }

    function activate(spec) {
        if (spec.page) {
            searchInput.text = "";
            page = spec.page;
            return;
        }
        if (spec.act === "pfp" || spec.act === "pfpreset") {
            Quickshell.execDetached([Quickshell.env("HOME") + "/.config/quickshell/scripts/avatar.sh", spec.act === "pfp" ? "pick" : "reset"]);
            return;
        }
        if (spec.act === "resetcustom" && shellSettings) {
            ask("Reset all preferences to their defaults?", "Reset", () => {
                remember("Preferences reset");
                shellSettings.reset();
            });
            return;
        }
        if (spec.act === "tidywidgets") {
            widgetsService.resetPositions();
            return;
        }
        var c = controlCenter;
        if (spec.act === "clearnotifs" && c)
            c.clearAllNotifications();
        else if (spec.act === "mixer" && c)
            c.openWiremix();
    }

    function titleOf(id) {
        var c = categories.find(x => x.id === id);
        return c ? c.title : "Search results";
    }

    function pageSummary(id) {
        if (id === "overview")
            return about.os ? about.os + (about.host ? "  ·  " + about.host : "") : "Quick settings and levels";
        if (id === "search")
            return sectionsFor("search").length ? "Matching settings from every page" : "Nothing matches your search";
        return subtitleFor(id);
    }

    function sectionsFor(id) {
        if (id !== "search")
            return pageSections[id] || [];
        var q = query.trim().toLowerCase();
        var hits = [];
        for (var p in pageSections) {
            if (p === "overview")
                continue;
            pageSections[p].forEach(sec => sec.rows.forEach(r => {
                    if (r.title.toLowerCase().indexOf(q) !== -1 || (r.subtitle || "").toLowerCase().indexOf(q) !== -1)
                        hits.push(Object.assign({}, r, {
                            sub: undefined,
                            subtitle: titleOf(p)
                        }));
                }));
        }
        return hits.length ? [
            {
                title: "Results",
                rows: hits
            }
        ] : [];
    }

    Item {
        id: card

        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: event => {
            root.back();
            event.accepted = true;
        }
        Keys.onUpPressed: event => {
            root.stepPage(-1);
            event.accepted = true;
        }
        Keys.onDownPressed: event => {
            root.stepPage(1);
            event.accepted = true;
        }

        Rectangle {
            id: cardBg
            anchors.fill: parent

            radius: 0
            color: Palette.Theme.panelSurface
        }

        RowLayout {
            anchors.fill: parent
            anchors.margins: 1
            spacing: 0

            ColumnLayout {
                Layout.preferredWidth: 224
                Layout.maximumWidth: 224
                Layout.fillWidth: false
                Layout.fillHeight: true
                Layout.margins: 14
                spacing: 12

                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 6
                    Layout.leftMargin: 6
                    spacing: 10

                    Avatar {
                        Layout.preferredWidth: 34
                        Layout.preferredHeight: 34

                        scale: avatarMouse.pressed ? 0.9 : 1
                        Behavior on scale {
                            SpringMotion {
                                fast: true
                                bouncy: true
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            color: Qt.rgba(0, 0, 0, 0.45)
                            opacity: avatarMouse.containsMouse ? 1 : 0

                            Behavior on opacity {
                                FadeMotion {}
                            }

                            Icon {
                                anchors.centerIn: parent
                                text: "edit"
                                color: "white"
                                font.pixelSize: Palette.Theme.iconSizeSmall
                            }
                        }

                        MouseArea {
                            id: avatarMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.activate({
                                act: "pfp"
                            })
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        StyledText {
                            Layout.fillWidth: true
                            text: root.about.user || Quickshell.env("USER")
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: root.about.host || ""
                            color: Palette.Theme.textMuted
                            font.pixelSize: Palette.Theme.fontSizeXs
                            elide: Text.ElideRight
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 36
                    radius: Palette.Theme.radiusSmall
                    color: Palette.Theme.surfaceContainerHigh
                    border.width: searchInput.activeFocus ? 1 : 0
                    border.color: Palette.Theme.accent

                    Behavior on radius {
                        SpringMotion {}
                    }
                    Behavior on border.color {
                        ColorMotion {}
                    }

                    Icon {
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: "search"
                        color: Palette.Theme.textMuted
                        font.pixelSize: Palette.Theme.iconSizeSmall
                    }

                    TextInput {
                        id: searchInput
                        anchors.fill: parent
                        anchors.leftMargin: 34
                        anchors.rightMargin: 32
                        verticalAlignment: TextInput.AlignVCenter
                        color: Palette.Theme.textPrimary
                        font.family: Palette.Theme.fontSans
                        font.pixelSize: Palette.Theme.fontSizeSmall
                        selectByMouse: true
                        clip: true
                        onTextChanged: root.query = text

                        Keys.onEscapePressed: event => {
                            root.back();
                            event.accepted = true;
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: searchInput.text === ""
                            text: "Search"
                            color: Palette.Theme.textMuted
                            font: searchInput.font
                        }
                    }

                    IconButton {
                        anchors.right: parent.right
                        anchors.rightMargin: 4
                        anchors.verticalCenter: parent.verticalCenter
                        icon: "close"
                        implicitWidth: 24
                        implicitHeight: 24
                        visible: searchInput.text !== ""
                        onClicked: {
                            searchInput.text = "";
                            searchInput.forceActiveFocus();
                        }
                    }
                }

                ScrollArea {
                    id: navScroll
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentHeight: navColumn.implicitHeight + 8

                    MovingHighlight {
                        target: {
                            if (navRepeater.count === 0)
                                return null;

                            for (var h = 0; h < navRepeater.count; h++) {
                                var item = navRepeater.itemAt(h);
                                if (item && item.hovered)
                                    return item;
                            }
                            for (var i = 0; i < root.categories.length; i++) {
                                if (root.categories[i].id === root.activePage)
                                    return navRepeater.itemAt(i);
                            }
                            return null;
                        }
                        radius: Palette.Theme.radiusSmall
                        color: Palette.Theme.accentTonal
                    }

                    Column {
                        id: navColumn
                        width: parent.width
                        spacing: 2

                        Repeater {
                            id: navRepeater
                            model: root.categories

                            delegate: NavItem {
                                required property var modelData

                                width: parent.width
                                icon: modelData.icon
                                label: modelData.title
                                selected: root.activePage === modelData.id
                                hue: Palette.Theme[modelData.hue]
                                onClicked: {
                                    searchInput.text = "";
                                    root.page = modelData.id;
                                }
                            }
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.leftMargin: 28
                Layout.rightMargin: 20
                Layout.topMargin: 20
                spacing: 18

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        StyledText {
                            Layout.fillWidth: true
                            text: root.titleOf(root.activePage)
                            font.pixelSize: Palette.Theme.fontSizeHeadline
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: root.pageSummary(root.activePage)
                            color: Palette.Theme.textMuted
                            font.pixelSize: Palette.Theme.fontSizeSmall
                            elide: Text.ElideRight
                        }
                    }

                    IconButton {
                        Layout.alignment: Qt.AlignTop
                        icon: "close"
                        implicitWidth: 30
                        implicitHeight: 30
                        onClicked: root.close()
                    }
                }

                Item {
                    id: pages
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.rightMargin: 8
                    clip: true

                    Repeater {
                        model: root.pageIds

                        // A page is built when first visited, a little per frame, then kept.
                        delegate: Loader {
                            id: pageView

                            required property string modelData
                            readonly property bool current: root.activePage === modelData
                            readonly property bool wanted: root.shown && current
                            property bool visited: false
                            onWantedChanged: visited = visited || wanted

                            width: pages.width
                            height: pages.height
                            asynchronous: true
                            active: wanted || visited
                            y: current ? 0 : 24
                            opacity: current && status === Loader.Ready ? 1 : 0
                            visible: opacity > 0.01
                            enabled: current

                            Behavior on y {
                                SpringMotion {}
                            }
                            Behavior on opacity {
                                FadeMotion {
                                    fast: false
                                }
                            }

                            sourceComponent: SettingsPage {
                                panel: root
                                sections: root.sectionsFor(pageView.modelData)

                                StyledText {
                                    anchors.centerIn: parent
                                    visible: pageView.modelData === "search" && root.sectionsFor("search").length === 0
                                    text: "No settings match “" + root.query + "”"
                                    color: Palette.Theme.textMuted
                                }
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            id: notice
            readonly property bool asking: root.promptText !== ""
            readonly property bool undoable: !asking && root.undoValues !== null
            readonly property bool shown: root.noticeText !== ""
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: shown ? 18 : 4
            width: Math.min(parent.width - 48, noticeRow.implicitWidth + 28)
            height: 48
            radius: Math.min(height / 2, Palette.Theme.radiusLarge)
            color: Palette.Theme.surfaceContainerHigh
            opacity: shown ? 1 : 0
            visible: opacity > 0

            Behavior on opacity {
                FadeMotion {}
            }
            Behavior on anchors.bottomMargin {
                SpringMotion {
                    fast: true
                }
            }

            RowLayout {
                id: noticeRow
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 8
                spacing: 10

                Icon {
                    text: notice.asking ? "help" : "check_circle"
                    color: Palette.Theme.accent
                }

                StyledText {
                    Layout.fillWidth: true
                    text: root.noticeText
                    font.pixelSize: Palette.Theme.fontSizeSmall
                    elide: Text.ElideRight
                }

                DialogButton {
                    idleColor: "transparent"
                    chipHeight: 32
                    visible: notice.asking
                    label: "Cancel"
                    onClicked: root.promptText = ""
                }

                DialogButton {
                    idleColor: "transparent"
                    chipHeight: 32
                    visible: notice.asking || notice.undoable
                    label: notice.asking ? root.promptAction : "Undo"
                    active: notice.asking
                    onClicked: {
                        if (!notice.asking)
                            return root.undo();
                        root.promptText = "";
                        root.promptCallback();
                    }
                }
            }
        }
    }
}
