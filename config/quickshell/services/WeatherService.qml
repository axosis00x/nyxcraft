pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// The only weather source: bar, dashboard and desktop widget all read this.
Singleton {
    id: root

    readonly property string tempC: cache.tempC
    readonly property string conditionText: cache.conditionText
    readonly property int weatherCode: cache.weatherCode
    readonly property string feelsLikeC: cache.feelsLikeC
    readonly property string humidity: cache.humidity
    readonly property string windKmph: cache.windKmph
    readonly property string highC: cache.highC
    readonly property string lowC: cache.lowC
    readonly property string location: cache.location
    property bool isStale: true
    readonly property bool available: tempC !== ""

    readonly property var rainCodes: [176, 179, 182, 185, 200, 263, 266, 293, 296, 299, 302, 305, 308, 311, 314, 317, 320, 353, 356, 359, 386, 389]
    readonly property var snowCodes: [227, 230, 323, 326, 329, 332, 335, 338, 350, 362, 365, 368, 371, 374, 377, 392, 395]

    SystemClock {
        id: clock
        precision: SystemClock.Hours
    }

    readonly property bool night: clock.date.getHours() < 6 || clock.date.getHours() >= 18

    function iconGlyph(code) {
        if (code === 113)
            return night ? "bedtime" : "sunny";
        if (code === 116)
            return night ? "partly_cloudy_night" : "partly_cloudy_day";
        if ([200, 386, 389, 392, 395].includes(code))
            return "thunderstorm";
        if ([143, 248, 260].includes(code))
            return "foggy";
        if (rainCodes.includes(code))
            return "rainy";
        if (snowCodes.includes(code))
            return "weather_snowy";
        return "cloud";
    }

    function refresh() {
        fetch.running = true;
    }

    function store(text) {
        try {
            var data = JSON.parse(text);
            var now = data.current_condition[0];
            var today = data.weather && data.weather[0];
            var area = data.nearest_area && data.nearest_area[0];
            cache.conditionText = now.weatherDesc[0].value.trim();
            cache.weatherCode = parseInt(now.weatherCode);
            cache.feelsLikeC = now.FeelsLikeC || "";
            cache.humidity = now.humidity || "";
            cache.windKmph = now.windspeedKmph || "";
            cache.highC = today ? today.maxtempC : "";
            cache.lowC = today ? today.mintempC : "";
            cache.location = area && area.areaName ? area.areaName[0].value : "";
            cache.tempC = now.temp_C;
            isStale = false;
            cacheFile.writeAdapter();
        } catch (e) {
            // Offline, or wttr.in answered with an error page: keep the last reading.
            isStale = true;
        }
    }

    FileView {
        id: cacheFile
        path: Quickshell.cachePath("desktop-weather-cache.json")
        watchChanges: false
        blockLoading: true
        printErrors: false

        JsonAdapter {
            id: cache
            property string tempC: ""
            property string conditionText: ""
            property int weatherCode: 0
            property string feelsLikeC: ""
            property string humidity: ""
            property string windKmph: ""
            property string highC: ""
            property string lowC: ""
            property string location: ""
        }
    }

    Timer {
        interval: 15 * 60 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Timer {
        id: reconnect
        interval: 2000
        onTriggered: root.refresh()
    }

    // Only a fresh connection is worth a retry, and only if the reading is old.
    Process {
        command: ["nmcli", "monitor"]
        running: true
        stdout: SplitParser {
            onRead: data => {
                if (root.isStale && /(^|[^s])connected|is now 'full'/.test(data))
                    reconnect.restart();
            }
        }
    }

    Process {
        id: fetch
        command: ["curl", "-s", "--max-time", "8", "https://wttr.in/?format=j1"]
        stdout: StdioCollector {
            onStreamFinished: root.store(text)
        }
    }
}
