.pragma library

// What the settings window shows. Rows: kind (switch, slider, segment, swatches,
// info, nav) and key, which is either an entry of ShellSettings.schema or one of
// the system controls in SettingsWindow.qml.

var categories = [
    { id: "overview", icon: "", title: "Overview", hue: "accent" },
    { id: "themes", icon: "", title: "Themes", hue: "purple" },
    { id: "appearance", icon: "tune", title: "Appearance", hue: "blue" },
    { id: "dashboard", icon: "dashboard", title: "Dashboard", hue: "aqua" },
    { id: "widgets", icon: "widgets", title: "Widgets", hue: "yellow" },
    { id: "notifications", icon: "notifications", title: "Notifications", hue: "green" },
    { id: "network", icon: "", title: "Network & internet", hue: "blue" },
    { id: "display", icon: "", title: "Display", hue: "aqua" },
    { id: "sound", icon: "", title: "Sound", hue: "orange" },
    { id: "power", icon: "", title: "Power & performance", hue: "green" },
    { id: "about", icon: "", title: "About device", hue: "textSecondary" }
];

var pages = {
    overview: [
        {
            title: "Quick settings", layout: "tiles",
            rows: [
                { kind: "switch", key: "wifi", icon: "", title: "Wi-Fi" },
                { kind: "switch", key: "bluetooth", icon: "", title: "Bluetooth" },
                { kind: "switch", key: "dnd", icon: "", title: "Do not disturb" },
                { kind: "switch", key: "nightlight", icon: "", title: "Night light" },
                { kind: "switch", key: "keepawake", icon: "", title: "Keep awake" },
                { kind: "switch", key: "dock", icon: "", title: "Dock" }
            ]
        },
        {
            title: "Levels",
            rows: [
                { kind: "slider", key: "brightness", icon: "", title: "Brightness" },
                { kind: "slider", key: "volume", icon: "", title: "Volume" },
                { kind: "slider", key: "mic", icon: "", title: "Microphone" }
            ]
        }
    ],
    themes: [
        {
            title: "Theme", layout: "themes",
            rows: [
                { kind: "nav", page: "themes", icon: "", title: "Theme", subtitle: "Color theme for the whole desktop" }
            ]
        },
        {
            title: "Wallpaper", layout: "wallpapers",
            rows: [
                { kind: "nav", page: "themes", icon: "", title: "Wallpaper", subtitle: "Pick a wallpaper for this theme" }
            ]
        }
    ],
    appearance: [
        {
            title: "Font", layout: "fonts",
            rows: [
                { kind: "nav", key: "fontFamily", page: "appearance", icon: "font_download", title: "Font", subtitle: "The font of the bar, panels and widgets" }
            ]
        },
        {
            title: "Style",
            rows: [
                { kind: "swatches", key: "accentName", title: "Accent color" },
                { kind: "slider", key: "roundness", icon: "rounded_corner", title: "Corner roundness" },
                { kind: "slider", key: "panelOpacity", icon: "blur_on", title: "Panel opacity", subtitle: "Below 100% panels blur what is behind them, which is slower" },
                { kind: "slider", key: "fontScale", icon: "format_size", title: "Text size" }
            ]
        },
        {
            title: "Motion",
            rows: [
                { kind: "slider", key: "motionScale", icon: "animation", title: "Animation length" },
                { kind: "slider", key: "bounce", icon: "sports_basketball", title: "Bounce" }
            ]
        },
        {
            title: "Layout",
            rows: [
                { kind: "segment", key: "barstyle", title: "Bar style", options: [{ id: "top", label: "Top" }, { id: "compact", label: "Compact" }, { id: "left", label: "Left" }] },
                { kind: "switch", key: "island", icon: "rounded_corner", title: "Island mode", subtitle: "Float the notch and its panels as rounded islands" }
            ]
        },
        {
            title: "Dock",
            rows: [
                { kind: "switch", key: "dock", icon: "", title: "Show dock", subtitle: "App dock at the bottom of the screen" },
                { kind: "switch", key: "dockAutoHide", icon: "visibility_off", title: "Hide over open windows", subtitle: "Reveal it from the bottom edge" },
                { kind: "slider", key: "dockIconScale", icon: "apps", title: "Dock icon size" },
                { kind: "slider", key: "dockOpacity", icon: "opacity", title: "Dock background opacity" },
                { kind: "switch", key: "dockBlur", icon: "blur_on", title: "Blur behind dock", subtitle: "Shows once the background is below 100%" }
            ]
        },
        {
            title: "Reset",
            rows: [
                { kind: "action", act: "resetcustom", button: "Reset", icon: "restart_alt", title: "Restore defaults", subtitle: "Style, motion, dashboard, dock and widget options" }
            ]
        }
    ],
    dashboard: [
        {
            title: "Overview tab",
            rows: [
                { kind: "switch", key: "dashCalendar", icon: "calendar_month", title: "Calendar" },
                { kind: "switch", key: "dashStats", icon: "speed", title: "System usage rings" },
                { kind: "switch", key: "dashMedia", icon: "music_note", title: "Now playing" }
            ]
        },
        {
            title: "Control center",
            rows: [
                { kind: "segment", key: "dashStart", title: "Open on", options: [{ id: "last", label: "Last used" }, { id: "overview", label: "Overview" }, { id: "controls", label: "Controls" }] },
                { kind: "slider", key: "controlCenterWidth", icon: "width", title: "Control center width" },
                { kind: "switch", key: "showGlyph", icon: "grid_view", title: "Glyph matrix", subtitle: "The animated dot display in Controls" }
            ]
        }
    ],
    widgets: [
        {
            title: "Arrangement",
            rows: [
                { kind: "switch", key: "widgetsLocked", icon: "lock", title: "Lock widgets", subtitle: "Clicks pass through to the desktop" },
                { kind: "switch", key: "widgetSnap", icon: "grid_4x4", title: "Snap to grid" },
                { kind: "slider", key: "widgetGap", icon: "space_dashboard", title: "Space between widgets" },
                { kind: "slider", key: "widgetOpacity", icon: "opacity", title: "Background opacity" },
                { kind: "nav", act: "tidywidgets", icon: "auto_awesome_mosaic", title: "Move widgets back to the corner" }
            ]
        },
        {
            title: "Clock",
            rows: [
                { kind: "switch", key: "clock", icon: "schedule", title: "Clock widget" },
                { kind: "switch", key: "clockSeconds", icon: "timer", title: "Show seconds" },
                { kind: "switch", key: "clock24h", icon: "schedule", title: "24-hour time" },
                { kind: "slider", key: "clockScale", icon: "schedule", title: "Clock size" }
            ]
        },
        {
            title: "Weather",
            rows: [
                { kind: "switch", key: "weather", icon: "partly_cloudy_day", title: "Weather widget" },
                { kind: "slider", key: "weatherScale", icon: "partly_cloudy_day", title: "Weather size" }
            ]
        },
        {
            title: "Audio wave",
            rows: [
                { kind: "switch", key: "cava", icon: "graphic_eq", title: "Audio wave widget", subtitle: "Visualizes whatever is playing" },
                { kind: "slider", key: "cavaScale", icon: "graphic_eq", title: "Audio wave size" }
            ]
        },
        {
            title: "Bar",
            rows: [
                { kind: "switch", key: "bongo", icon: "pets", title: "Bongo Cat in bar", subtitle: "Show the animated cat before the battery" }
            ]
        }
    ],
    notifications: [
        {
            title: "Notifications",
            rows: [
                { kind: "switch", key: "dnd", icon: "", title: "Do not disturb" },
                { kind: "slider", key: "toastSeconds", icon: "notifications", title: "Popup duration" },
                { kind: "nav", act: "clearnotifs", icon: "clear_all", title: "Clear all notifications" }
            ]
        },
        {
            title: "On-screen display",
            rows: [
                { kind: "slider", key: "osdSeconds", icon: "tune", title: "Volume and brightness popup" }
            ]
        }
    ],
    network: [
        {
            title: "Connections",
            rows: [
                { kind: "switch", key: "wifi", icon: "", title: "Wi-Fi" },
                { kind: "switch", key: "bluetooth", icon: "", title: "Bluetooth" },
                { kind: "switch", key: "airplane", icon: "", title: "Airplane mode", subtitle: "Turns off Wi-Fi and Bluetooth" }
            ]
        }
    ],
    display: [
        {
            title: "Brightness",
            rows: [
                { kind: "slider", key: "brightness", icon: "", title: "Brightness level" },
                { kind: "switch", key: "nightlight", icon: "", title: "Night light", subtitle: "Warmer colors at night" },
                { kind: "slider", key: "nightwarmth", icon: "thermostat", title: "Night light warmth" },
                { kind: "slider", key: "nightgamma", icon: "contrast", title: "Night light gamma" }
            ]
        },
        {
            title: "Displays", layout: "displays",
            rows: [
                { kind: "nav", page: "display", icon: "monitor", title: "Resolution", subtitle: "Screen resolution and refresh rate" },
                { kind: "nav", page: "display", icon: "zoom_in", title: "Display scale", subtitle: "Make everything bigger or smaller" }
            ]
        },
        {
            title: "Multiple displays",
            rows: [
                { kind: "switch", key: "mirror", icon: "screen_share", title: "Mirror displays", sub: "mirror" }
            ]
        }
    ],
    sound: [
        {
            title: "Volume",
            rows: [
                { kind: "slider", key: "volume", icon: "", title: "Media volume" },
                { kind: "switch", key: "mute", icon: "", title: "Mute" }
            ]
        },
        {
            title: "Microphone",
            rows: [
                { kind: "slider", key: "mic", icon: "", title: "Microphone level" },
                { kind: "switch", key: "micmute", icon: "", title: "Mute microphone" }
            ]
        },
        {
            title: "",
            rows: [
                { kind: "nav", act: "mixer", icon: "", title: "Audio mixer", subtitle: "Open per-app volume controls" }
            ]
        }
    ],
    power: [
        {
            title: "Power mode",
            rows: [
                { kind: "segment", key: "powerprofile", title: "Performance profile", options: [{ id: "power-saver", label: "Saver" }, { id: "balanced", label: "Balanced" }, { id: "performance", label: "Performance" }] }
            ]
        },
        {
            title: "Battery",
            rows: [
                { kind: "info", key: "battery", icon: "", title: "Battery level" },
                { kind: "switch", key: "keepawake", icon: "", title: "Keep screen awake", subtitle: "Prevent the screen from locking or sleeping" }
            ]
        },
        {
            title: "System usage", layout: "usage",
            rows: [
                { kind: "nav", page: "power", icon: "memory", title: "CPU usage" },
                { kind: "nav", page: "power", icon: "memory_alt", title: "Memory usage" },
                { kind: "nav", page: "power", icon: "hard_drive", title: "Disk usage" },
                { kind: "nav", page: "power", icon: "thermostat", title: "Temperature" }
            ]
        }
    ],
    about: [
        {
            title: "Profile",
            rows: [
                { kind: "nav", act: "pfp", icon: "account_circle", title: "Profile picture", subtitle: "Shown here, on the lock screen and at login" },
                { kind: "nav", act: "pfpreset", icon: "restart_alt", title: "Use the default picture" }
            ]
        },
        {
            title: "Device",
            rows: [
                { kind: "info", key: "host", icon: "", title: "Device name" },
                { kind: "info", key: "user", icon: "", title: "User" },
                { kind: "info", key: "os", icon: "", title: "Operating system" },
                { kind: "info", key: "kernel", icon: "", title: "Kernel" },
                { kind: "info", key: "uptime", icon: "", title: "Uptime" }
            ]
        }
    ]
};
