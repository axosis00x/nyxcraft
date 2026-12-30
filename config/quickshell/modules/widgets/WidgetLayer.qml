import Quickshell
import Quickshell.Wayland
import QtQuick
import "../../lib/placement.js" as Placement
import "../../theme" as Palette

PanelWindow {
    id: root

    property var widgetsService: null
    property var barLayout: null

    readonly property real margin: 36
    readonly property var widgets: [clock, weather, cava]

    function isOn(id) {
        return widgetsService ? widgetsService.isEnabled(id) : false;
    }

    anchors {
        top: true
        left: true
        right: true
        bottom: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "quickshell:desktop-widgets"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    visible: widgets.some(w => w.shown)

    // Locked widgets let clicks through to whatever is below.
    mask: Region {
        Region {
            item: clock.shown && !Palette.Theme.widgetsLocked ? clock : null
        }
        Region {
            item: weather.shown && !Palette.Theme.widgetsLocked ? weather : null
        }
        Region {
            item: cava.shown && !Palette.Theme.widgetsLocked ? cava : null
        }
    }

    // Where widgets may go: the screen minus the bar.
    readonly property rect bounds: {
        var vertical = barLayout ? barLayout.vertical : false;
        var edge = 8;
        var left = edge + (vertical ? Palette.Theme.barThickness : 0);
        var top = edge + (vertical ? 0 : Palette.Theme.barHeight);
        return Qt.rect(left, top, width - left - edge, height - top - edge);
    }

    function footprint(widget, at) {
        return {
            x: at.x,
            y: at.y,
            width: widget.footprintWidth,
            height: widget.footprintHeight
        };
    }

    // Resolved positions of all shown widgets. Saved positions are only wishes:
    // resizing, enabling or a new resolution can make them collide, and the
    // widget then moves to the nearest free spot without losing its wish.
    readonly property var placement: {
        var out = {}, taken = [];
        if (width <= 0 || height <= 0)
            return out;
        widgets.filter(w => w.shown).forEach(w => {
            var want = (widgetsService && widgetsService.position(w.widgetId)) || w.defaultPosition;
            var spot = Placement.settle(footprint(w, want), taken, bounds, Palette.Theme.widgetGap);
            taken.push(spot);
            out[w.widgetId] = Qt.point(spot.x, spot.y);
        });
        return out;
    }

    // No settle animation for the very first layout.
    property bool settled: false
    Timer {
        interval: 500
        running: root.visible
        onTriggered: root.settled = true
    }

    property var dragged: null

    function landing(widget) {
        var grid = Palette.Theme.widgetSnap ? 16 : 1;
        var want = Qt.point(Math.round(widget.x / grid) * grid, Math.round(widget.y / grid) * grid);
        var others = widgets.filter(w => w.shown && w !== widget).map(w => footprint(w, placement[w.widgetId]));
        return Placement.settle(footprint(widget, want), others, bounds, Palette.Theme.widgetGap);
    }

    function drop(widget) {
        var spot = landing(widget);
        dragged = null;
        // Save everyone's resolved spot, so this drop can't reshuffle the others.
        var next = Object.assign({}, placement);
        next[widget.widgetId] = Qt.point(spot.x, spot.y);
        widgetsService.setPositions(next);
    }

    Rectangle {
        readonly property var spot: root.dragged ? root.landing(root.dragged) : null

        visible: spot !== null
        x: spot ? spot.x : 0
        y: spot ? spot.y : 0
        width: spot ? spot.width : 0
        height: spot ? spot.height : 0
        radius: Palette.Theme.radiusLarge
        color: Palette.Theme.accentTonal
        border.width: 1
        border.color: Qt.alpha(Palette.Theme.accent, 0.5)
    }

    ClockWidget {
        id: clock
        board: root
        defaultPosition: Qt.point(root.width - root.margin - footprintWidth, root.height - root.margin - Palette.Theme.widgetGap - footprintHeight - weather.footprintHeight)
    }

    WeatherWidget {
        id: weather
        board: root
        defaultPosition: Qt.point(root.width - root.margin - footprintWidth, root.height - root.margin - footprintHeight)
    }

    AudioWidget {
        id: cava
        board: root
        defaultPosition: Qt.point(root.margin, root.height - root.margin - footprintHeight)
    }
}
