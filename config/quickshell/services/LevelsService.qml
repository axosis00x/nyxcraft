import Quickshell
import Quickshell.Io
import QtQuick

// Speaker, microphone and screen brightness levels, 0..1. Changes made here or
// through the osd IPC target show on the OSD; the microphone's don't.
Scope {
    id: root

    property var osd: null

    readonly property real minLevel: 0.05
    readonly property alias volume: speaker.value
    readonly property alias muted: speaker.muted
    readonly property alias mic: microphone.value
    readonly property alias micMuted: microphone.muted
    property real brightness: 0.5
    property bool announceBrightness: false

    function clamp(value) {
        return Math.max(minLevel, Math.min(1, value));
    }

    function refresh() {
        speaker.refresh();
        microphone.refresh();
        brightnessRead.running = true;
    }

    function setVolume(value) {
        speaker.write(value);
        showVolume();
    }
    function toggleMute() {
        speaker.toggleMute();
    }
    function setMic(value) {
        microphone.write(value);
    }
    function toggleMicMute() {
        microphone.toggleMute();
    }
    function setBrightness(value) {
        brightness = clamp(value);
        announceBrightness = true;
        showBrightness();
        brightnessSet.exec(["brightnessctl", "set", percent(brightness)]);
    }

    function percent(value) {
        return Math.round(value * 100) + "%";
    }
    function showVolume() {
        if (osd)
            osd.showMeter("volume", volume, muted ? "Muted" : undefined);
    }
    function showBrightness() {
        if (osd)
            osd.showMeter("brightness", brightness);
    }

    Component.onCompleted: refresh()

    IpcHandler {
        target: "osd"

        function volume(value: real): void {
            speaker.value = value > 1 ? value / 100 : value;
            root.showVolume();
        }
        function brightness(value: real): void {
            root.brightness = value > 1 ? value / 100 : value;
            root.showBrightness();
        }
        function lockKey(kind: string): void {
            if (root.osd)
                root.osd.readLock(kind);
        }
        function volumeUp(): void {
            root.setVolume(root.volume + 0.05);
        }
        function volumeDown(): void {
            root.setVolume(root.volume - 0.05);
        }
        function mute(): void {
            root.toggleMute();
        }
        function brightnessUp(): void {
            root.setBrightness(root.brightness + 0.05);
        }
        function brightnessDown(): void {
            root.setBrightness(root.brightness - 0.05);
        }
    }

    AudioLevel {
        id: speaker
        device: "@DEFAULT_AUDIO_SINK@"
        onWritten: root.showVolume()
    }

    AudioLevel {
        id: microphone
        device: "@DEFAULT_AUDIO_SOURCE@"
    }

    Process {
        id: brightnessSet
        onExited: brightnessRead.running = true
    }

    Process {
        id: brightnessRead
        command: ["brightnessctl", "-m"]
        stdout: StdioCollector {
            onStreamFinished: {
                var level = parseFloat(text.split(",")[3]);
                if (isNaN(level))
                    return;
                root.brightness = level / 100;
                if (root.announceBrightness)
                    root.showBrightness();
                root.announceBrightness = false;
            }
        }
    }

    component AudioLevel: Scope {
        id: level

        required property string device
        property real value: 0.5
        property bool muted: false
        property bool changed: false

        // The device has confirmed a change made here.
        signal written

        function refresh() {
            read.running = true;
        }
        function write(next) {
            value = root.clamp(next);
            changed = true;
            change.exec(["wpctl", "set-volume", device, root.percent(value)]);
        }
        function toggleMute() {
            changed = true;
            change.exec(["wpctl", "set-mute", device, "toggle"]);
        }

        Process {
            id: change
            onExited: level.refresh()
        }

        Process {
            id: read
            command: ["wpctl", "get-volume", level.device]
            stdout: StdioCollector {
                onStreamFinished: {
                    var match = text.match(/Volume:\s+([0-9.]+)/);
                    if (!match)
                        return;
                    level.value = Number(match[1]);
                    level.muted = text.includes("MUTED");
                    if (level.changed)
                        level.written();
                    level.changed = false;
                }
            }
        }
    }
}
