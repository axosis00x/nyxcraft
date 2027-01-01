import Quickshell
import QtQuick
import "../../components/material"
import "../../lib/glyphs.js" as Glyphs
import "../../theme" as Palette

// A round dot display that plays the pictures of lib/glyphs.js. Click or scroll
// for the next one, drag to draw on it.
Item {
    id: root

    property bool running: visible

    readonly property int size: 13
    readonly property int middle: 6
    readonly property real pitch: (height - 20) / size
    readonly property var cells: {
        var out = [];
        for (var i = 0; i < size * size; i++) {
            var x = i % size - middle, y = Math.floor(i / size) - middle;
            if (Math.hypot(x, y) <= size / 2)
                out.push({
                    x: x,
                    y: y
                });
        }
        return out;
    }

    readonly property color hue: [Palette.Theme.accent, Palette.Theme.aqua, Palette.Theme.blue, Palette.Theme.purple, Palette.Theme.yellow, Palette.Theme.green, Palette.Theme.orange][mode]

    // Both count 1 for every 70 ms; phase stands still while paused.
    property real tick: 0
    property real phase: 0
    property real modeTicks: 0
    property int mode: 0
    property bool paused: false
    property bool autoCycle: true
    readonly property var nameColumns: Glyphs.textColumns(Quickshell.env("USER") || "user")

    // The brightness of every cell.
    property var frame: []

    property var bursts: []
    property var painted: ({})
    // The pointer, in dots from the middle one.
    property real hoverCol: -99
    property real hoverRow: -99

    function setMode(m) {
        mode = (m + Glyphs.names.length) % Glyphs.names.length;
        modeTicks = 0;
    }

    function burst(col, row) {
        bursts.push({
            x: col,
            y: row,
            at: tick
        });
        if (bursts.length > 4)
            bursts.shift();
    }

    implicitWidth: 120
    implicitHeight: 120

    Component.onCompleted: step(0)

    Timer {
        interval: 33
        repeat: true
        running: root.running
        onTriggered: root.step(interval / 70)
    }

    function step(ticks) {
        tick += ticks;
        if (!paused) {
            phase += ticks;
            modeTicks += ticks;
            if (autoCycle && modeTicks >= 110)
                setMode(mode + 1);
        }
        bursts = bursts.filter(b => tick - b.at <= 24);

        var picture = Glyphs.pictures[mode];
        var now = new Date();
        frame = cells.map((cell, i) => {
            var target = Math.max(picture(cell.x, cell.y, phase, now, nameColumns), touch(i, cell.x, cell.y));
            var last = frame[i] ?? 0;
            // Dots light up quickly and glow on for a moment.
            return last + (target - last) * (target > last ? 0.6 : 0.3);
        });
    }

    // Light from the pointer, clicks and drawing.
    function touch(index, x, y) {
        var v = 0.7 * Math.max(0, 1 - Math.hypot(x - hoverCol, y - hoverRow) / 2.5);
        for (var i = 0; i < bursts.length; i++) {
            var age = tick - bursts[i].at;
            var ring = Math.hypot(x - bursts[i].x, y - bursts[i].y) - age * 0.7;
            v = Math.max(v, Math.exp(-ring * ring * 1.5) * (1 - age / 24));
        }
        if (painted[index] !== undefined)
            v = Math.max(v, 1 - (tick - painted[index]) / 40);
        return v;
    }

    readonly property bool shown: root.running && mouse.inside

    onRunningChanged: {
        if (!running)
            mouse.leave();
    }

    scale: mouse.pressed && !mouse.painting && !mouse.pressedButton ? 0.97 : 1

    Behavior on scale {
        SpringMotion {
            fast: true
            bouncy: true
        }
    }

    Rectangle {
        id: plate
        anchors.fill: parent
        radius: Palette.Theme.radiusMedium
        color: Palette.Theme.surfaceContainerLow
    }

    StateLayer {
        radius: plate.radius
        tone: Palette.Theme.accent
        hovered: root.shown
        pressed: mouse.pressed && !mouse.painting && !mouse.pressedButton
    }

    Item {
        id: grid
        anchors.centerIn: parent
        width: root.pitch * root.size
        height: width

        Repeater {
            model: root.cells

            Rectangle {
                required property int index
                required property var modelData
                readonly property real level: root.frame[index] ?? 0

                x: (modelData.x + root.middle + 0.5) * root.pitch - width / 2
                y: (modelData.y + root.middle + 0.5) * root.pitch - height / 2
                width: root.pitch * 0.8
                height: width
                radius: width / 2
                color: root.hue
                opacity: 0.1 + 0.9 * level
                scale: 0.6 + 0.4 * level

                Behavior on color {
                    ColorMotion {}
                }
            }
        }
    }

    Rectangle {
        anchors.top: parent.top
        anchors.topMargin: 6
        anchors.horizontalCenter: parent.horizontalCenter
        implicitWidth: nameText.implicitWidth + 14
        implicitHeight: 20
        radius: height / 2
        color: Qt.alpha(Palette.Theme.surfaceSolid, 0.85)
        opacity: root.shown ? 1 : 0

        Behavior on opacity {
            FadeMotion {}
        }

        StyledText {
            id: nameText
            anchors.centerIn: parent
            text: Glyphs.names[root.mode] + (root.paused ? "  ·  paused" : "")
            font.pixelSize: Palette.Theme.fontSizeXs
            font.weight: Font.DemiBold
        }
    }

    Rectangle {
        id: bar
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 6
        implicitWidth: controls.implicitWidth + 8
        implicitHeight: 28
        radius: height / 2
        color: Qt.alpha(Palette.Theme.surfaceSolid, 0.9)
        opacity: root.shown ? 1 : 0
        transform: Translate {
            y: root.shown ? 0 : 6

            Behavior on y {
                FadeMotion {}
            }
        }

        Behavior on opacity {
            FadeMotion {}
        }

        Row {
            id: controls
            anchors.centerIn: parent
            spacing: 2

            BarButton {
                id: prevButton
                icon: "chevron_left"
                onClicked: root.setMode(root.mode - 1)
            }
            BarButton {
                id: pauseButton
                icon: root.paused ? "play_arrow" : "pause"
                on: root.paused
                onClicked: root.paused = !root.paused
            }
            BarButton {
                id: cycleButton
                icon: "autorenew"
                on: root.autoCycle
                onClicked: {
                    root.autoCycle = !root.autoCycle;
                    root.modeTicks = 0;
                }
            }
            BarButton {
                id: nextButton
                icon: "chevron_right"
                onClicked: root.setMode(root.mode + 1)
            }
        }
    }

    MouseArea {
        id: mouse

        property bool painting: false
        property real pressX: 0
        property real pressY: 0
        property Item hoveredButton: null
        property Item pressedButton: null
        property bool inside: false

        function leave() {
            inside = false;
            hoveredButton = null;
            root.hoverCol = -99;
            root.hoverRow = -99;
        }

        function buttonAt(x, y) {
            if (!root.running)
                return null;
            var buttons = [prevButton, pauseButton, cycleButton, nextButton];
            for (var i = 0; i < buttons.length; i++) {
                var p = mapToItem(buttons[i], x, y);
                if (buttons[i].contains(p))
                    return buttons[i];
            }
            return null;
        }

        function overBar(x, y) {
            return root.running && bar.contains(mapToItem(bar, x, y));
        }

        function track(x, y) {
            if (overBar(x, y)) {
                root.hoverCol = -99;
                root.hoverRow = -99;
                return;
            }
            var p = mapToItem(grid, x, y);
            root.hoverCol = p.x / root.pitch - 0.5 - root.middle;
            root.hoverRow = p.y / root.pitch - 0.5 - root.middle;
        }

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: painting ? Qt.CrossCursor : Qt.PointingHandCursor

        onExited: leave()
        onPositionChanged: event => {
            inside = true;
            hoveredButton = buttonAt(event.x, event.y);
            track(event.x, event.y);
            if (pressed && !pressedButton && (event.buttons & Qt.LeftButton)) {
                if (!painting && Math.hypot(event.x - pressX, event.y - pressY) > 4)
                    painting = true;
                if (painting) {
                    var c = Math.round(root.hoverCol), r = Math.round(root.hoverRow);
                    var cell = root.cells.findIndex(cell => cell.x === c && cell.y === r);
                    if (cell !== -1)
                        root.painted[cell] = root.tick;
                }
            }
        }
        onPressed: event => {
            painting = false;
            pressX = event.x;
            pressY = event.y;
            pressedButton = event.button === Qt.LeftButton ? buttonAt(event.x, event.y) : null;
        }
        onReleased: event => {
            var target = pressedButton;
            pressedButton = null;
            if (target) {
                if (target === buttonAt(event.x, event.y))
                    target.clicked();
            } else if (!painting && !overBar(event.x, event.y)) {
                if (event.button === Qt.RightButton) {
                    root.paused = !root.paused;
                } else {
                    root.burst(Math.round(root.hoverCol), Math.round(root.hoverRow));
                    root.setMode(root.mode + 1);
                }
            }
            painting = false;
        }
        onWheel: event => {
            var step = event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x;
            if (step !== 0)
                root.setMode(root.mode + (step < 0 ? 1 : -1));
        }
    }

    component BarButton: Item {
        id: button

        property string icon: ""
        property bool on: false
        readonly property bool hovered: mouse.hoveredButton === button
        readonly property bool down: mouse.pressedButton === button
        signal clicked

        implicitWidth: 24
        implicitHeight: 24
        scale: down ? 0.85 : 1

        Behavior on scale {
            SpringMotion {
                fast: true
                bouncy: true
            }
        }

        StateLayer {
            radius: width / 2
            hovered: button.hovered
            pressed: button.down
        }

        Icon {
            anchors.centerIn: parent
            text: button.icon
            color: button.on ? Palette.Theme.accent : (button.hovered ? Palette.Theme.textPrimary : Palette.Theme.textSecondary)
            font.pixelSize: Palette.Theme.iconSizeSmall

            Behavior on color {
                ColorMotion {}
            }
        }
    }
}
