import Quickshell.Services.Mpris
import QtQuick
import "../../services"

// Off, the whole queue, one track, and off again.
MediaToggle {
    id: root

    property var player: null
    readonly property bool supported: player !== null && player.loopSupported

    icon: loop.value === "Track" ? "repeat_one" : "repeat"
    on: supported && (loop.value === "Track" || loop.value === "Playlist")
    onClicked: {
        var next = loop.value === "Track" ? "None" : (loop.value === "Playlist" ? "Track" : "Playlist");
        player.loopState = MprisLoopState[next];
        loop.expect(next);
    }

    PlayerProperty {
        id: loop
        player: root.player
        name: "LoopStatus"
        active: root.visible
    }
}
