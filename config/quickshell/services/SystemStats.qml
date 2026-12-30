import Quickshell.Io
import QtQuick

// CPU, memory, disk and temperature. Reads /proc and /sys in-process; only
// finding the CPU sensor (once) and disk usage (twice a minute) need a command.
Item {
    id: root
    visible: false

    property bool running: false

    property real cpu: 0
    property int cpuThreads: 0
    property real disk: 0
    property real diskUsed: 0
    property real diskTotal: 0
    property real memoryUsed: 0
    property real memoryTotal: 0
    readonly property real memory: memoryTotal > 0 ? memoryUsed / memoryTotal : 0
    property real temperature: 0
    readonly property real temperatureFraction: Math.min(1, temperature / 100)

    property var lastCpu: null

    function gib(bytes) {
        return (bytes / 1073741824).toFixed(1);
    }

    onRunningChanged: {
        if (running)
            firstDelta.restart();
        else
            lastCpu = null;
    }

    // These are kernel files, so a blocking read is instant.
    function fresh(file) {
        file.reload();
        return file.text();
    }

    function sample() {
        readCpu();
        readMemory();
        if (sensorFile.path !== "")
            temperature = (Number(fresh(sensorFile)) || 0) / 1000;
    }

    Timer {
        interval: 2000
        running: root.running
        repeat: true
        triggeredOnStart: true
        onTriggered: root.sample()
    }

    // CPU load is a difference between two samples, so take the second one early.
    Timer {
        id: firstDelta
        interval: 350
        onTriggered: root.readCpu()
    }

    Timer {
        interval: 30000
        running: root.running
        repeat: true
        triggeredOnStart: true
        onTriggered: diskRead.running = true
    }

    function readCpu() {
        var lines = fresh(cpuFile).split("\n");
        // user, nice, system, idle, iowait, irq, softirq, steal
        var values = lines[0].trim().split(/\s+/).slice(1, 9).map(Number);
        var idle = values[3] + values[4];
        var total = values.reduce((a, b) => a + b, 0);
        if (lastCpu && total > lastCpu.total)
            cpu = Math.max(0, Math.min(1, 1 - (idle - lastCpu.idle) / (total - lastCpu.total)));
        lastCpu = {
            total: total,
            idle: idle
        };
        cpuThreads = lines.filter(line => /^cpu\d/.test(line)).length;
    }

    function readMemory() {
        var info = fresh(memoryFile);
        var bytes = name => Number((info.match(new RegExp("^" + name + ":\\s+(\\d+)", "m")) || [0, 0])[1]) * 1024;
        memoryTotal = bytes("MemTotal");
        memoryUsed = memoryTotal - bytes("MemAvailable");
    }

    FileView {
        id: cpuFile
        path: "/proc/stat"
        preload: false
        blockLoading: true
    }

    FileView {
        id: memoryFile
        path: "/proc/meminfo"
        preload: false
        blockLoading: true
    }

    FileView {
        id: sensorFile
        path: ""
        preload: false
        blockLoading: true
    }

    Process {
        running: true
        command: ["sh", "-c", "best=; for z in /sys/class/thermal/thermal_zone*; do [ -r \"$z/temp\" ] || continue; best=${best:-$z}; [ \"$(cat \"$z/type\")\" = x86_pkg_temp ] && best=$z && break; done; [ -n \"$best\" ] && printf '%s/temp' \"$best\""]
        stdout: StdioCollector {
            onStreamFinished: sensorFile.path = text.trim()
        }
    }

    Process {
        id: diskRead
        command: ["df", "-B1", "--output=used,size", "/"]
        stdout: StdioCollector {
            onStreamFinished: {
                var parts = text.trim().split("\n").pop().trim().split(/\s+/);
                root.diskUsed = Number(parts[0]) || 0;
                root.diskTotal = Number(parts[1]) || 0;
                root.disk = root.diskTotal > 0 ? root.diskUsed / root.diskTotal : 0;
            }
        }
    }
}
