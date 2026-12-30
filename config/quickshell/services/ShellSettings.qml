import Quickshell
import Quickshell.Io
import QtQuick
import "../theme" as Palette

// User preferences. To add one: add it to `schema`, give Theme a property of
// the same name, and add a row to lib/settings-pages.js.
Item {
    id: root
    visible: false

    // def: default; min/max: range; show/unit: how a number is displayed
    // (value * show, then unit); step: rounding; options: allowed strings;
    // text: any string.
    readonly property var schema: ({
            roundness: { def: 1, min: 0, max: 1.5, show: 13, unit: " px" },
            motionScale: { def: 1, min: 0, max: 1.6, show: 100, unit: "%", step: 0.05 },
            bounce: { def: 1, min: 0, max: 2, show: 100, unit: "%", step: 0.05 },
            fontScale: { def: 1, min: 0.9, max: 1.15, show: 100, unit: "%", step: 0.01 },
            fontFamily: { def: "", text: true },
            panelOpacity: { def: 1, min: 0.55, max: 1, show: 100, unit: "%", step: 0.01 },
            accentName: { def: "theme", options: ["theme", "blue", "aqua", "green", "yellow", "orange", "purple"] },
            controlCenterWidth: { def: 480, min: 420, max: 560, show: 1, unit: " px", step: 2 },
            dashStart: { def: "last", options: ["overview", "controls", "last"] },
            dashCalendar: { def: true },
            dashStats: { def: true },
            dashMedia: { def: true },
            showGlyph: { def: true },
            dockIconScale: { def: 1, min: 0.8, max: 1.3, show: 28, unit: " px" },
            dockAutoHide: { def: true },
            dockOpacity: { def: 1, min: 0, max: 1, show: 100, unit: "%", step: 0.01 },
            dockBlur: { def: true },
            clockScale: { def: 1, min: 0.8, max: 1.4, show: 248, unit: " px" },
            weatherScale: { def: 1, min: 0.8, max: 1.4, show: 248, unit: " px" },
            cavaScale: { def: 1, min: 0.8, max: 1.4, show: 320, unit: " px" },
            clockSeconds: { def: false },
            clock24h: { def: false },
            widgetOpacity: { def: 0.85, min: 0, max: 1, show: 100, unit: "%", step: 0.01 },
            widgetGap: { def: 16, min: 0, max: 48, show: 1, unit: " px", step: 1 },
            widgetSnap: { def: true },
            widgetsLocked: { def: false },
            toastSeconds: { def: 2.5, min: 1, max: 10, show: 1, unit: " s", step: 0.5 },
            osdSeconds: { def: 1.1, min: 0.5, max: 4, show: 1, unit: " s", step: 0.1 }
        })

    property var values: ({})

    function has(key) {
        return key in schema;
    }

    function clean(key, value) {
        var rule = schema[key];
        if (typeof rule.def === "boolean")
            return typeof value === "boolean" ? value : rule.def;
        if (rule.text)
            return typeof value === "string" ? value : rule.def;
        if (rule.options)
            return rule.options.indexOf(value) !== -1 ? value : rule.def;
        if (typeof value !== "number" || !isFinite(value))
            return rule.def;
        var n = Math.max(rule.min, Math.min(rule.max, value));
        return rule.step ? Number((Math.round(n / rule.step) * rule.step).toFixed(4)) : n;
    }

    function get(key) {
        return clean(key, values[key]);
    }

    function set(key, value) {
        if (!has(key))
            return;
        var next = Object.assign({}, values);
        next[key] = clean(key, value);
        values = next;
        saveTimer.restart();
    }

    function restore(saved) {
        values = saved;
        saveTimer.restart();
    }

    function reset() {
        restore({});
    }

    // Sliders: position (0..1) of a value in its range, and back.
    function fraction(key, value) {
        var rule = schema[key];
        return (value - rule.min) / (rule.max - rule.min);
    }

    function fromFraction(key, f) {
        var rule = schema[key];
        return rule.min + f * (rule.max - rule.min);
    }

    function display(key) {
        var rule = schema[key];
        return Number((get(key) * rule.show).toFixed(rule.step && rule.step * rule.show < 1 ? 1 : 0)) + rule.unit;
    }

    onValuesChanged: {
        for (var key in schema) {
            var value = get(key);
            if (Palette.Theme[key] !== value)
                Palette.Theme[key] = value;
        }
    }

    Timer {
        id: saveTimer
        interval: 400
        onTriggered: file.setText(JSON.stringify(root.values, null, 4) + "\n")
    }

    // Don't lose a change made just before a reload or exit.
    Component.onDestruction: {
        if (saveTimer.running)
            file.setText(JSON.stringify(values, null, 4) + "\n");
    }

    FileView {
        id: file
        path: Quickshell.cachePath("shell-settings.json")
        blockLoading: true
        printErrors: false
        onLoaded: {
            try {
                root.values = JSON.parse(text());
            } catch (e) {
                console.warn("shell-settings.json is not valid JSON, using defaults:", e);
            }
        }
    }
}
