import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import Quickshell.Widgets
import "../../components/material"
import "../../services"
import "../../theme" as Palette

PanelWindow {
    id: bar

    property var barLayout: null
    property var widgetService: null
    readonly property bool vertical: barLayout ? barLayout.vertical : false
    readonly property bool island: barLayout ? barLayout.island : false
    readonly property real islandGap: 4
    readonly property real capsuleRadius: Palette.Theme.radiusSmall
    readonly property real verticalReserve: Palette.Theme.barThickness + (island ? islandGap : 0)
    readonly property bool compact: barLayout ? barLayout.compact : false

    anchors {
        top: true
        left: true
        right: !bar.vertical
        bottom: bar.vertical
    }
    margins {
        top: 0
        right: 0
        left: 0
        bottom: 0
    }
    readonly property real frameInset: island ? 0 : Palette.Theme.screenFrameBorder
    implicitHeight: Palette.Theme.barHeight + frameInset
    implicitWidth: verticalReserve + verticalBar.filletSize
    exclusiveZone: bar.vertical ? verticalReserve : implicitHeight
    mask: bar.vertical ? verticalMask : null

    property Region verticalMask: Region {
        x: 0
        y: 0
        width: bar.verticalReserve
        height: bar.height
    }
    color: "transparent"

    property string centerMode: "normal"
    property bool centerActivitySuppressed: false
    property bool centerActivityVisible: false
    // A see-through panel is open over the capsule, which would show through it.
    property bool centerCovered: false
    Timer {
        id: centerActivityResume
        interval: 1200
        onTriggered: bar.centerActivitySuppressed = false
    }

    property var centerModules: ["apps", "clock", "cava"]
    property int centerModuleIndex: 0
    property var compactCenterModules: ["compact", "apps", "clock", "cava"]
    property int compactCenterModuleIndex: 0
    property int previousCenterModuleIndex: 0
    property int previousCompactCenterModuleIndex: 0
    property bool isRecording: false
    property var launcher: null
    property var controlCenter: null
    property var powerMenu: null
    property var mediaPanel: null
    property var toolMenu: null
    property var workspacesService: null
    property var toggleSettings: function () {}

    readonly property real centerCapsuleSlabWidth: centerCapsule ? centerCapsule.slabWidth : 120

    function scrollCenterModule(deltaY) {
        if (centerMode !== "normal" || deltaY === 0)
            return;
        centerActivitySuppressed = true;
        centerActivityResume.restart();
        if (compact) {
            var compactLength = compactCenterModules.length;
            if (compactLength < 1)
                return;
            var compactDirection = deltaY > 0 ? 1 : -1;
            compactCenterModuleIndex = (compactCenterModuleIndex + compactDirection + compactLength) % compactLength;
            return;
        }
        var len = centerModules.length;
        if (len < 1)
            return;
        var dir = deltaY > 0 ? 1 : -1;
        centerModuleIndex = (centerModuleIndex + dir + len) % len;
    }

    property string appClass: ""
    property string appTitle: "Desktop"

    readonly property var player: Media.current
    readonly property bool mediaPlaying: Media.isPlaying

    onMediaPlayingChanged: {
        if (compact) {
            var compactCavaIdx = compactCenterModules.indexOf("cava");
            if (compactCavaIdx < 0)
                return;
            if (mediaPlaying) {
                if (compactCenterModuleIndex !== compactCavaIdx) {
                    previousCompactCenterModuleIndex = compactCenterModuleIndex;
                    compactCenterModuleIndex = compactCavaIdx;
                }
            } else if (compactCenterModuleIndex === compactCavaIdx) {
                compactCenterModuleIndex = previousCompactCenterModuleIndex;
            }
            return;
        }

        var cavaIdx = centerModules.indexOf("cava");
        if (cavaIdx < 0)
            return;
        if (mediaPlaying) {
            if (centerModuleIndex !== cavaIdx) {
                previousCenterModuleIndex = centerModuleIndex;
                centerModuleIndex = cavaIdx;
            }
        } else if (centerModuleIndex === cavaIdx) {
            centerModuleIndex = previousCenterModuleIndex;
        }
    }

    property int batteryPercent: 0
    property bool batteryCharging: false
    property bool batteryAvailable: false

    function checkRecording() {
        recordingCheck.exec(["pgrep", "-x", "wf-recorder"]);
    }

    Process {
        id: recordingCheck
        onExited: exitCode => {
            bar.isRecording = (exitCode === 0);
        }
    }

    // record.sh reports starts and stops; the timer only notices a crash.
    IpcHandler {
        target: "recording"
        function refresh(): void {
            bar.checkRecording();
        }
    }

    Timer {
        id: recordingTimer
        interval: 3000
        running: bar.isRecording
        repeat: true
        onTriggered: bar.checkRecording()
    }

    Component.onCompleted: {
        readBattery();
        checkRecording();
    }

    function readBattery() {
        batteryRead.exec(["sh", "-c", "cat /sys/class/power_supply/BAT*/capacity 2>/dev/null || echo ''"]);
    }

    function readBatteryStatus() {
        batteryStatusRead.exec(["sh", "-c", "cat /sys/class/power_supply/BAT*/status 2>/dev/null || echo 'None'"]);
    }

    function iconForClass(cls) {
        var entry = cls ? DesktopEntries.heuristicLookup(cls) : null;
        return Icons.path(entry && entry.icon ? entry.icon : cls);
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "activewindow")
                return;
            var idx = event.data.indexOf(",");
            if (idx <= 0) {
                bar.appClass = "";
                bar.appTitle = "Desktop";
            } else {
                bar.appClass = event.data.substring(0, idx);
                bar.appTitle = event.data.substring(idx + 1);
            }
        }
    }

    Process {
        id: batteryRead
        command: ["sh", "-c", "cat /sys/class/power_supply/BAT*/capacity 2>/dev/null || echo ''"]
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: data => {
                var pct = parseInt(data.trim());
                if (!isNaN(pct)) {
                    bar.batteryAvailable = true;
                    bar.batteryPercent = pct;
                }
            }
        }
        onExited: {
            if (bar.batteryAvailable)
                bar.readBatteryStatus();
        }
    }

    Process {
        id: batteryStatusRead
        command: ["sh", "-c", "cat /sys/class/power_supply/BAT*/status 2>/dev/null || echo 'None'"]
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: data => bar.batteryCharging = data.trim() === "Charging"
        }
    }

    Timer {
        id: batteryTimer
        interval: 60000
        running: true
        repeat: true
        onTriggered: bar.readBattery()
    }

    Process {
        id: powerSupplyWatcher
        command: ["udevadm", "monitor", "--udev", "--subsystem-match=power_supply"]
        running: true
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: data => bar.readBattery()
        }
    }

    Item {
        id: barRow
        visible: !bar.vertical && opacity > 0.01
        opacity: bar.compact ? 0 : 1
        Behavior on opacity {
            FadeMotion {}
        }
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            topMargin: 4 + bar.frameInset
            leftMargin: bar.frameInset
            rightMargin: bar.frameInset
        }
        height: 30

        LauncherButton {
            id: launcherIsland
            radius: bar.capsuleRadius
            anchors.left: parent.left
            anchors.leftMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            bar: bar
        }

        Capsule {
            id: workspacesCapsule
            radius: bar.capsuleRadius
            anchors.left: launcherIsland.right
            anchors.leftMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: Math.max(workspaces.implicitWidth + 24, 185)

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (bar.workspacesService)
                        bar.workspacesService.step(1);
                }
            }

            Workspaces {
                id: workspaces
                anchors.centerIn: parent
                service: bar.workspacesService
            }
        }

        Capsule {
            id: weatherCapsule
            radius: bar.capsuleRadius
            anchors.left: workspacesCapsule.right
            anchors.leftMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: weather.implicitWidth + 24
            visible: !bar.vertical && weather.available

            Weather {
                id: weather
                anchors.centerIn: parent
            }
        }

        Capsule {
            id: batteryCapsule
            radius: bar.capsuleRadius
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: batteryContent.implicitWidth + 24
            visible: bar.batteryAvailable

            anchors.right: rightCapsule.left
            anchors.rightMargin: 6

            Battery {
                id: batteryContent
                anchors.centerIn: parent
                bar: bar
            }
        }

        Capsule {
            id: bongoCapsule
            radius: bar.capsuleRadius
            anchors.right: bar.batteryAvailable ? batteryCapsule.left : rightCapsule.left
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: bongoCat.implicitWidth + 20
            visible: !bar.vertical && bar.widgetService && bar.widgetService.isEnabled("bongo")

            BongoCat {
                id: bongoCat
                anchors.centerIn: parent
                active: bongoCapsule.visible && !bar.compact
            }
        }

        Capsule {
            id: rightCapsule
            radius: bar.capsuleRadius
            anchors.right: powerCapsule.left
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            readonly property real buttonInset: 3
            implicitWidth: rightRow.implicitWidth + buttonInset * 2

            RowLayout {
                id: rightRow
                anchors.left: parent.left
                anchors.leftMargin: rightCapsule.buttonInset
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                Tray {
                    cellSize: rightCapsule.height - rightCapsule.buttonInset * 2
                    cellRadius: rightCapsule.radius - rightCapsule.buttonInset
                }

                Divider {
                    vertical: true
                    Layout.alignment: Qt.AlignVCenter
                }

                IconButton {
                    icon: "\ue8b8"
                    implicitWidth: rightCapsule.height - rightCapsule.buttonInset * 2
                    implicitHeight: implicitWidth
                    stateRadius: rightCapsule.radius - rightCapsule.buttonInset
                    Layout.alignment: Qt.AlignVCenter
                    onClicked: {
                        bar.toggleSettings();
                    }
                }
            }
        }

        Capsule {
            id: powerCapsule
            anchors.right: parent.right
            anchors.rightMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            implicitWidth: 30
            implicitHeight: 30
            radius: bar.capsuleRadius
            Icon {
                anchors.centerIn: parent
                text: "\ue8ac"
            }

            StateLayer {
                radius: parent.radius
                hovered: powerMouse.containsMouse
                pressed: powerMouse.pressed
            }

            MouseArea {
                id: powerMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    bar.powerMenu.toggle();
                }
            }
        }
    }

    VerticalBar {
        id: verticalBar
        visible: bar.vertical
        anchors.fill: parent
        bar: bar
        thickness: Palette.Theme.barThickness
    }

    Notch {
        id: centerCapsule
        visible: !bar.vertical
        opacity: bar.centerCovered ? 0 : 1
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        island: bar.island
        islandGap: bar.islandGap
        slabWidth: centerContentWidth + 24
        slabRadius: bar.capsuleRadius
        clipContent: false

        anchors.topMargin: bar.island ? 0 : Palette.Theme.screenFrameBorder
        wingSize: bar.island ? 9 : Palette.Theme.screenFrameRadius
        color: Palette.Theme.bg
        tintOpacity: bar.island ? Palette.Theme.surfaceTintOpacity : 0

        Behavior on color {
            ColorMotion {}
        }

        readonly property string activeCenterModule: bar.compact ? bar.compactCenterModules[bar.compactCenterModuleIndex] : bar.centerModules[bar.centerModuleIndex]

        readonly property real idleContentWidth: Math.max(desktopContent.implicitWidth, clockContent.implicitWidth)

        readonly property real centerContentWidth: {
            switch (centerCapsule.activeCenterModule) {
            case "compact":
                return compactContent.implicitWidth;
            case "cava":
                return cavaContent.implicitWidth;
            case "clock":
                return centerCapsule.idleContentWidth;
            default:
                return bar.appClass !== "" ? appsContent.implicitWidth : centerCapsule.idleContentWidth;
            }
        }

        readonly property real restHeight: bar.height - (bar.island ? bar.islandGap : Palette.Theme.screenFrameBorder)
        slabHeight: 0

        Behavior on slabHeight {
            enabled: !dropInAnim.running
            SpringMotion {}
        }

        Component.onCompleted: dropInAnim.start()

        NumberAnimation {
            id: dropInAnim
            target: centerCapsule
            property: "slabHeight"
            to: centerCapsule.restHeight
            duration: Palette.Theme.motionSlow
            easing.type: Easing.OutBack
            easing.overshoot: 1.0
            onStopped: centerCapsule.slabHeight = Qt.binding(() => centerCapsule.restHeight)
        }

        Behavior on slabWidth {
            SpringMotion {
                fast: true
            }
        }

        Behavior on opacity {
            FadeMotion {}
        }

        RowLayout {
            id: appsContent
            anchors.centerIn: parent
            spacing: 7
            visible: centerCapsule.activeCenterModule === "apps" && bar.appClass !== "" && !bar.centerActivityVisible
            opacity: bar.centerMode === "normal" && centerCapsule.activeCenterModule === "apps" && bar.appClass !== "" && !bar.centerActivityVisible ? 1 : 0
            Behavior on opacity {
                FadeMotion {}
            }

            IconImage {
                implicitSize: 14
                source: bar.iconForClass(bar.appClass)
                visible: source !== ""
                smooth: true
                mipmap: true
                Layout.alignment: Qt.AlignVCenter
            }

            StyledText {
                text: bar.appTitle
                font.family: Palette.Theme.fontMono
                font.pixelSize: Palette.Theme.fontSizeSmall
                font.weight: Font.DemiBold
                elide: Text.ElideRight
                Layout.maximumWidth: 200
                Layout.alignment: Qt.AlignVCenter
            }
        }

        RowLayout {
            id: desktopContent
            anchors.centerIn: parent
            spacing: 7
            visible: centerCapsule.activeCenterModule === "apps" && bar.appClass === "" && !bar.centerActivityVisible
            opacity: bar.centerMode === "normal" && centerCapsule.activeCenterModule === "apps" && bar.appClass === "" && !bar.centerActivityVisible ? 1 : 0
            Behavior on opacity {
                FadeMotion {}
            }

            Icon {
                text: "desktop_windows"
                color: Palette.Theme.textMuted
                font.pixelSize: 14
                Layout.alignment: Qt.AlignVCenter
            }

            StyledText {
                text: "Desktop"
                font.family: Palette.Theme.fontMono
                font.pixelSize: Palette.Theme.fontSizeSmall
                font.weight: Font.DemiBold
                Layout.alignment: Qt.AlignVCenter
            }
        }

        Item {
            id: cavaContent
            anchors.centerIn: parent
            implicitWidth: bar.mediaPlaying ? cavaVisualizer.implicitWidth : silenceText.implicitWidth
            implicitHeight: Math.max(cavaVisualizer.implicitHeight, silenceText.implicitHeight)
            visible: centerCapsule.activeCenterModule === "cava" && !bar.centerActivityVisible
            opacity: bar.centerMode === "normal" && centerCapsule.activeCenterModule === "cava" && !bar.centerActivityVisible ? 1 : 0
            Behavior on opacity {
                FadeMotion {}
            }

            MusicWave {
                id: cavaVisualizer
                anchors.centerIn: parent
                active: bar.mediaPlaying && cavaContent.visible && !bar.vertical
                visible: bar.mediaPlaying
                opacity: bar.mediaPlaying ? 1 : 0
                Behavior on opacity {
                    FadeMotion {}
                }
            }

            StyledText {
                id: silenceText
                anchors.centerIn: parent
                text: "Enjoy Silence"
                visible: !bar.mediaPlaying
                opacity: !bar.mediaPlaying ? 1 : 0
                color: Palette.Theme.textMuted
                font.family: Palette.Theme.fontMono
                font.pixelSize: Palette.Theme.fontSizeSmall
                Behavior on opacity {
                    FadeMotion {}
                }
            }
        }
        RowLayout {
            id: compactContent
            anchors.centerIn: parent
            spacing: 12
            visible: centerCapsule.activeCenterModule === "compact" && !bar.centerActivityVisible
            opacity: visible ? 1 : 0
            Behavior on opacity {
                FadeMotion {}
            }

            Workspaces {
                id: compactWorkspaces
                Layout.alignment: Qt.AlignVCenter
                service: bar.workspacesService
                trimToUsed: true
                dotSize: 7
                activeLength: 18
                gap: 4
            }

            StyledText {
                Layout.alignment: Qt.AlignVCenter
                text: Qt.formatDateTime(compactClock.date, "hh:mm")
                font.weight: Font.DemiBold

                SystemClock {
                    id: compactClock
                    precision: SystemClock.Minutes
                }
            }

            NetworkIcon {
                Layout.alignment: Qt.AlignVCenter
            }

            BatteryPill {
                Layout.alignment: Qt.AlignVCenter
                bar: bar
            }
        }

        RowLayout {
            id: clockContent
            anchors.centerIn: parent
            spacing: 8
            visible: centerCapsule.activeCenterModule === "clock" && !bar.centerActivityVisible
            opacity: bar.centerMode === "normal" && centerCapsule.activeCenterModule === "clock" && !bar.centerActivityVisible ? 1 : 0
            Behavior on opacity {
                FadeMotion {}
            }

            Clock {}
        }

        MouseArea {
            id: centerScrollArea
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor

            property bool wheelLocked: false

            Timer {
                id: wheelUnlock
                interval: 260
                onTriggered: centerScrollArea.wheelLocked = false
            }

            onWheel: wheel => {
                wheel.accepted = true;
                if (wheelLocked)
                    return;
                bar.scrollCenterModule(wheel.angleDelta.y);
                wheelLocked = true;
                wheelUnlock.restart();
            }
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) {
                    bar.mediaPanel.toggle();
                    return;
                }
                if (bar.compact && centerCapsule.activeCenterModule === "compact") {
                    var p = mapToItem(compactWorkspaces, mouse.x, mouse.y);
                    if (p.x >= -6 && p.x <= compactWorkspaces.width + 6) {
                        compactWorkspaces.openAtPosition(p.x, p.y);
                        return;
                    }
                }

                bar.controlCenter.toggle();
            }
        }

        Connections {
            target: bar.controlCenter
            enabled: bar.controlCenter !== null
            function onAboutToOpen() {
                bar.centerMode = "controlCenter";
            }
            function onAboutToClose() {
                bar.centerMode = "normal";
            }
        }

        Connections {
            target: bar.powerMenu
            enabled: bar.powerMenu !== null
            function onAboutToOpen() {
                bar.centerMode = "powerMenu";
            }
            function onAboutToClose() {
                bar.centerMode = "normal";
            }
        }

        Connections {
            target: bar.mediaPanel
            enabled: bar.mediaPanel !== null
            function onAboutToOpen() {
                bar.centerMode = "mediaPanel";
            }
            function onAboutToClose() {
                bar.centerMode = "normal";
            }
        }

        Connections {
            target: bar.toolMenu
            enabled: bar.toolMenu !== null
            function onAboutToOpen() {
                bar.centerMode = "toolMenu";
            }
            function onAboutToClose() {
                bar.centerMode = "normal";
            }
        }
    }
}
