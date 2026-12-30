pragma Singleton

import QtQuick

QtObject {
    id: root

    property var bg: "#030305"
    property var surface: "#030305"
    property var surfaceContainerLow: "#101018"
    property var surfaceContainer: "#0a0a10"
    property var surfaceContainerHigh: "#181822"
    property var surfaceContainerHighest: "#22222e"
    property var surfaceTint: "#eef5f7"
    property var outlineVariant: "#233240"
    property var border: "#233240"
    property var themeAccent: "#29c4d9"
    property var themeAccentText: "#00161b"
    property var info: "#29c4d9"
    property var warning: "#d99a2b"
    property var success: "#2ecc76"
    property var errorColor: "#dd3f66"
    property var accentLight: "#07161a"
    property var primaryContainer: "#0a2d36"
    property var primaryText: "#a8dbe6"
    property var secondaryContainer: "#22102e"
    property var secondaryContainerHover: "#2c1640"

    property var secondaryText: "#c9a8dc"
    property var wsInactive: "#4a5a68"
    property var textPrimary: "#eef5f7"
    property var textTitle: "#eef5f7"
    property var textSecondary: "#9fb4c4"
    property var textMuted: "#6c8494"
    property var textDisabled: "#2c3a46"

    readonly property color osdBackground: "#050608"
    readonly property color osdTrack: "#292b30"
    readonly property color osdText: "#f5f5f2"
    readonly property color osdMuted: "#a8abb2"

    property var blue: "#83a598"
    property var green: "#b8bb26"
    property var yellow: "#fabd2f"
    property var purple: "#d3869b"
    property var aqua: "#8ec07c"
    property var orange: "#fe8019"

    readonly property real surfaceTintOpacity: 0.015
    readonly property string defaultSans: "SF Pro Rounded"
    readonly property string fontSans: fontFamily || defaultSans
    readonly property string fontMono: fontFamily || "SF Pro Text"
    readonly property string fontDisplay: fontFamily || "SF Pro Display"
    readonly property string fontIcons: "Material Symbols Rounded"

    readonly property int iconWeight: Font.Medium

    // User settings. ShellSettings.schema lists the defaults and ranges and
    // writes each value to the property of the same name here.
    property real roundness: 1
    property real motionScale: 1
    property real bounce: 1
    property real fontScale: 1
    property string fontFamily: ""
    property real panelOpacity: 1
    property string accentName: "theme"
    property int controlCenterWidth: 480
    property string dashStart: "last"
    property bool dashCalendar: true
    property bool dashStats: true
    property bool dashMedia: true
    property real dockIconScale: 1
    property bool dockAutoHide: true
    property real dockOpacity: 1
    property bool dockBlur: true
    property bool showGlyph: true
    property bool clockSeconds: false
    property bool clock24h: false
    property real clockScale: 1
    property real weatherScale: 1
    property real cavaScale: 1
    property real widgetOpacity: 0.85
    property int widgetGap: 16
    property bool widgetSnap: true
    property bool widgetsLocked: false
    property real toastSeconds: 2.5
    property real osdSeconds: 1.1

    readonly property bool accentCustom: accentName !== "theme" && root[accentName] !== undefined
    readonly property color accent: accentCustom ? root[accentName] : themeAccent
    readonly property color accentText: accentCustom ? readableOn(accent) : themeAccentText

    function luminance(c) {
        return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b;
    }

    function readableOn(c) {
        var ink = Qt.color(textPrimary);
        return Math.abs(luminance(c) - luminance(ink)) > Math.abs(luminance(c) - luminance(surfaceSolid)) ? ink : surfaceSolid;
    }

    readonly property int radiusXs: Math.round(6 * roundness)
    readonly property int radiusSmall: Math.round(13 * roundness)
    readonly property int radiusMedium: Math.round(13 * roundness)
    readonly property int radiusLarge: Math.round(20 * roundness)

    readonly property int spacingSmall: 8
    readonly property int spacingMedium: 12
    readonly property int spacingLarge: 16
    readonly property int spacingExtraLarge: 24

    readonly property int fontSizeXs: Math.round(11 * fontScale)
    readonly property int fontSizeSmall: Math.round(12 * fontScale)
    readonly property int fontSizeBody: Math.round(13 * fontScale)
    readonly property int fontSizeTitle: Math.round(16 * fontScale)
    readonly property int fontSizeHeadline: Math.round(20 * fontScale)
    readonly property int fontSizeDisplay: Math.round(28 * fontScale)
    readonly property int iconSizeSmall: 16
    readonly property int iconSize: 18
    readonly property int iconSizeLarge: 22

    readonly property int iconButtonSize: 30

    readonly property int barThickness: 40
    readonly property int barHeight: 34
    readonly property int listPanelWidth: 440
    readonly property int screenFrameBorder: 4
    readonly property int screenFrameRadius: 10

    readonly property int motionFast: Math.round(180 * motionScale)
    readonly property int motionDefault: Math.round(320 * motionScale)
    readonly property int motionSlow: Math.round(480 * motionScale)
    readonly property int effectFast: Math.round(110 * motionScale)
    readonly property int effectDefault: Math.round(200 * motionScale)
    readonly property real springOvershoot: 0.6 * bounce
    readonly property real springBouncy: 1.0 * bounce

    readonly property real stateHover: 0.08
    readonly property real statePressed: 0.12
    readonly property real stateSelected: 0.16

    readonly property color accentTonal: Qt.alpha(accent, stateSelected)

    readonly property color outlineColor: outlineVariant
    readonly property color outlineSoft: Qt.rgba(outlineColor.r, outlineColor.g, outlineColor.b, outlineColor.a * 0.35)
    readonly property color surfaceSolid: Qt.alpha(bg, 1)

    // Background of floating panels. Below full opacity the panel asks the
    // compositor to blur what is behind it.
    readonly property color panelSurface: Qt.alpha(bg, Qt.color(bg).a * panelOpacity)
    readonly property bool panelBlur: panelOpacity < 1
    readonly property color dockSurface: Qt.alpha(bg, Qt.color(bg).a * dockOpacity)

    readonly property color widgetSurface: Qt.alpha(surfaceSolid, widgetOpacity)

    function hueFor(name) {
        var hues = [blue, green, yellow, purple, aqua, orange];
        var h = 0;
        var s = String(name || "");
        for (var i = 0; i < s.length; i++)
            h = (h * 31 + s.charCodeAt(i)) | 0;
        return hues[Math.abs(h) % hues.length];
    }

    function apply(values) {
        var paletteKeys = ["bg", "surface", "surfaceContainerLow", "surfaceContainer", "surfaceContainerHigh", "surfaceContainerHighest", "surfaceTint", "outlineVariant", "border", "themeAccent", "themeAccentText", "info", "warning", "success", "errorColor", "accentLight", "primaryContainer", "primaryText", "secondaryContainer", "secondaryContainerHover", "secondaryText", "wsInactive", "textPrimary", "textTitle", "textSecondary", "textMuted", "textDisabled", "blue", "green", "yellow", "purple", "aqua", "orange"];
        var renamed = {
            accent: "themeAccent",
            accentText: "themeAccentText"
        };
        for (var key in values) {
            var name = renamed[key] || key;
            if (paletteKeys.indexOf(name) !== -1)
                root[name] = values[key];
        }
    }
}
