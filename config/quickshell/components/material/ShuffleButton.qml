import QtQuick
import "../../services"

MediaToggle {
    id: root

    property var player: null
    readonly property bool supported: player !== null && player.shuffleSupported

    icon: "shuffle"
    on: supported && shuffle.value === "true"
    onClicked: {
        var next = !on;
        player.shuffle = next;
        shuffle.expect(String(next));
    }

    PlayerProperty {
        id: shuffle
        player: root.player
        name: "Shuffle"
        active: root.visible
    }
}
