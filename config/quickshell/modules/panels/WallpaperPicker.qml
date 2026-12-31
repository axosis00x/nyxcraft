pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import "../../components/material"
import "../../theme" as Palette

PopupPanel {
    id: root

    required property var themeService

    property string wallpapersRoot: Quickshell.env("HOME") + "/Pictures/wallpapers"
    readonly property string wallpaperDir: wallpapersRoot + "/" + themeService.activeTheme

    property var wallpapers: []
    property var filteredWallpapers: []
    readonly property string currentWallpaper: themeService.currentWallpaper

    property real s: 1.0

    property int focusIndex: 0

    property real pos: 0

    property bool hintShown: false
    property bool cyclePending: false

    implicitWidth: Math.min(maxWidth - 32, Math.round(860 * root.s))
    implicitHeight: Math.round(170 * root.s)

    onOpened: {
        hintShown = false;
        hintDwell.restart();
        themeService.refresh();
        readWallpapers();
        forceActiveFocus();
    }

    IpcHandler {
        target: "wallpicker"
        function toggle(): void {
            root.toggle();
        }
        function open(): void {
            root.open();
        }
        function close(): void {
            root.close();
        }
        function cycle(): void {
            root.cycle();
        }
    }

    function cycle() {
        cyclePending = true;
        readWallpapers();
    }

    property var shuffleBag: []

    function chooseRandomWallpaper() {
        if (wallpapers.length === 0)
            return;
        var bag = shuffleBag.filter(path => wallpapers.indexOf(path) !== -1 && path !== currentWallpaper);
        if (bag.length === 0) {
            bag = wallpapers.filter(path => path !== currentWallpaper);
            if (bag.length === 0)
                bag = wallpapers.slice();
            for (var i = bag.length - 1; i > 0; i--) {
                var j = Math.floor(Math.random() * (i + 1));
                var t = bag[i];
                bag[i] = bag[j];
                bag[j] = t;
            }
        }
        var next = bag.pop();
        shuffleBag = bag;
        themeService.setWallpaper(next);
    }

    function move(delta) {
        if (filteredWallpapers.length === 0)
            return;
        focusIndex = Math.max(0, Math.min(filteredWallpapers.length - 1, focusIndex + delta));
    }

    function centerOnCurrent() {
        var idx = filteredWallpapers.indexOf(currentWallpaper);
        focusIndex = idx >= 0 ? idx : 0;
        pos = focusIndex;
    }

    function activate(shouldClose = false) {
        if (focusIndex < 0 || focusIndex >= filteredWallpapers.length)
            return;
        themeService.setWallpaper(filteredWallpapers[focusIndex]);
        if (shouldClose)
            root.close();
    }

    onWallpaperDirChanged: if (visible)
        readWallpapers()
    onCurrentWallpaperChanged: if (visible)
        centerOnCurrent()
    onFocusIndexChanged: {
        hintShown = false;
        hintDwell.restart();
    }

    onFilteredWallpapersChanged: {
        if (focusIndex >= filteredWallpapers.length)
            focusIndex = Math.max(0, filteredWallpapers.length - 1);
    }

    Timer {
        id: hintDwell
        interval: 600
        onTriggered: root.hintShown = true
    }

    FrameAnimation {
        running: root.visible && root.pos !== root.focusIndex
        onTriggered: {
            var k = 1 - Math.exp(-frameTime / 0.07);
            var next = root.pos + (root.focusIndex - root.pos) * k;
            root.pos = Math.abs(next - root.focusIndex) < 0.001 ? root.focusIndex : next;
        }
    }

    Process {
        id: listProcess
        stdout: StdioCollector {
            onStreamFinished: {
                let files = text.trim().length > 0 ? text.trim().split("\n") : [];

                root.wallpapers = files.sort();
                root.applyFilter();
                if (root.cyclePending) {
                    root.cyclePending = false;
                    root.chooseRandomWallpaper();
                }
            }
        }
    }

    // Starts over if a listing is still running, e.g. of the previous theme.
    function readWallpapers() {
        listProcess.exec(["find", wallpaperDir, "-maxdepth", "1", "-type", "f", "(", "-iname", "*.png", "-o", "-iname", "*.jpg", "-o", "-iname", "*.jpeg", "-o", "-iname", "*.webp", "-o", "-iname", "*.gif", ")"]);
    }

    function applyFilter() {
        filteredWallpapers = wallpapers;
        centerOnCurrent();
    }

    Keys.onPressed: event => {
        event.accepted = true;
        switch (event.key) {
        case Qt.Key_Left:
        case Qt.Key_Up:
            root.move(-1);
            break;
        case Qt.Key_Right:
        case Qt.Key_Down:
            root.move(1);
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            root.activate(true);
            break;
        case Qt.Key_Escape:
            root.close();
            break;
        default:
            event.accepted = false;
        }
    }

    Item {
        id: panel
        anchors.fill: parent
        clip: true

        readonly property var slotW: [196, 126, 104, 88, 74]
        readonly property var slotH: [110, 71, 59, 50, 42]
        readonly property var slotCX: [0, 143, 244, 326, 393]
        readonly property var slotBright: [1, 0.56, 0.42, 0.30, 0.22]
        readonly property var slotSat: [1, 0.65, 0.55, 0.45, 0.40]

        readonly property real skewFactor: -0.32

        function slotLerp(arr, ao) {
            if (ao >= 4)
                return arr[4];
            var i = Math.floor(ao);
            var f = ao - i;
            return arr[i] + (arr[i + 1] - arr[i]) * f;
        }

        function offsetX(off) {
            var ao = Math.abs(off);
            var cx = ao <= 4 ? slotLerp(slotCX, ao) : slotCX[4] + (ao - 4) * 60;
            return (off < 0 ? -cx : cx) * root.s;
        }

        Item {
            anchors.fill: parent

            Repeater {
                model: root.filteredWallpapers

                delegate: Item {
                    id: tile

                    required property int index
                    required property var modelData

                    readonly property real off: index - panel.pos_
                    readonly property real ao: Math.abs(off)
                    readonly property bool focused: index === root.focusIndex
                    readonly property bool isActiveWallpaper: modelData === root.currentWallpaper
                    readonly property real bright: tile.visible ? panel.slotLerp(panel.slotBright, ao) : 0
                    readonly property real sat: tile.visible ? panel.slotLerp(panel.slotSat, ao) : 1
                    readonly property real corner: tile.visible ? (8 + 2 * Math.max(0, 1 - ao)) * root.s : 8

                    readonly property real edgeFade: {
                        if (!tile.visible)
                            return 0;
                        var soft = 70 * root.s;
                        var gap = Math.min(x, panel.width - (x + width));
                        return Math.max(0, Math.min(1, gap / soft));
                    }

                    width: tile.visible ? panel.slotLerp(panel.slotW, ao) * root.s : 0
                    height: tile.visible ? panel.slotLerp(panel.slotH, ao) * root.s : 0
                    x: tile.visible ? (panel.width / 2 + panel.offsetX(off) - width / 2) : 0
                    y: tile.visible ? ((panel.height - height) / 2) : 0
                    z: 10 - ao
                    visible: ao <= 5
                    opacity: edgeFade * (ao <= 4 ? 1 : Math.max(0, 5 - ao))

                    ClippingRectangle {
                        id: card
                        anchors.fill: parent
                        radius: tile.corner
                        color: Palette.Theme.surfaceContainerHigh

                        transform: Matrix4x4 {
                            matrix: Qt.matrix4x4(1, panel.skewFactor, 0, -panel.skewFactor * tile.height / 2, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)
                        }

                        layer.enabled: tile.visible
                        layer.effect: MultiEffect {
                            saturation: tile.sat - 1
                            shadowEnabled: tile.focused
                            shadowColor: Qt.rgba(0, 0, 0, 0.35)
                            shadowBlur: 0.7
                            shadowVerticalOffset: 4 * root.s
                        }

                        Image {
                            width: tile.width + Math.abs(panel.skewFactor) * tile.height + 4
                            height: tile.height
                            anchors.centerIn: parent
                            source: tile.ao <= 6 ? ("file://" + tile.modelData) : ""
                            sourceSize.width: 512
                            sourceSize.height: 220
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            smooth: true
                            cache: true

                            transform: Matrix4x4 {
                                matrix: Qt.matrix4x4(1, -panel.skewFactor, 0, panel.skewFactor * tile.height / 2, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            color: Qt.rgba(0, 0, 0, 1)
                            opacity: 1 - tile.bright
                        }

                        StateLayer {
                            hovered: tileMouse.containsMouse
                            pressed: tileMouse.pressed
                        }

                        Rectangle {
                            id: activeBadge
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            anchors.margins: 6 * root.s
                            width: 22 * root.s
                            height: 22 * root.s
                            radius: width / 2
                            visible: tile.isActiveWallpaper
                            color: Palette.Theme.accent

                            transform: Matrix4x4 {
                                matrix: Qt.matrix4x4(1, -panel.skewFactor, 0, panel.skewFactor * activeBadge.height / 2, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)
                            }

                            Text {
                                anchors.centerIn: parent
                                text: "\u2713"
                                color: "white"
                                font.pixelSize: 13 * root.s
                                font.bold: true
                            }
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: tile.corner
                        color: "transparent"
                        border.width: 1
                        border.color: tile.focused ? Palette.Theme.accent + "66" : "transparent"

                        transform: Matrix4x4 {
                            matrix: Qt.matrix4x4(1, panel.skewFactor, 0, -panel.skewFactor * tile.height / 2, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1)
                        }

                        Behavior on border.color {
                            ColorMotion {}
                        }
                    }

                    MouseArea {
                        id: tileMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (!tile.focused)
                                root.focusIndex = tile.index;
                            else
                                root.activate(false);
                        }
                    }
                }
            }
        }

        StyledText {
            anchors.centerIn: parent
            visible: root.filteredWallpapers.length === 0
            text: "no wallpapers found in " + root.wallpaperDir
            color: Palette.Theme.textMuted
            font.family: Palette.Theme.fontMono
            font.pixelSize: Palette.Theme.fontSizeSmall
        }

        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 8 * root.s
            visible: root.filteredWallpapers.length > 0
            opacity: root.hintShown ? 1 : 0
            text: "click to set · arrows to browse"
            color: Palette.Theme.textMuted
            font.family: Palette.Theme.fontMono
            font.pixelSize: 10 * root.s

            Behavior on opacity {
                FadeMotion {
                    fast: false
                }
            }
        }

        property alias pos_: root.pos

        MouseArea {
            id: wheelArea
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            property real acc: 0
            onWheel: event => {
                acc += event.angleDelta.y / 120;
                const notches = Math.trunc(acc);
                if (notches !== 0) {
                    root.move(-notches);
                    acc -= notches;
                }
                event.accepted = true;
            }
        }
    }
}
