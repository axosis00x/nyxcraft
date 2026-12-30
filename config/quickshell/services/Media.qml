pragma Singleton

import Quickshell
import Quickshell.Services.Mpris

// What is playing right now, for everything that only needs that.
Singleton {
    // playerctld only repeats another player, which would then be listed twice.
    readonly property var players: Mpris.players.values.filter(p => !p.dbusName.endsWith(".playerctld"))
    readonly property var playing: players.find(p => p.isPlaying) || null
    readonly property bool isPlaying: playing !== null
    readonly property var current: playing || players[0] || null
}
