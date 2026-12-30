import QtQuick
import "../../components/material"
import "../../services"
import "../../theme" as Palette

Widget {
    id: root

    widgetId: "cava"
    implicitWidth: 320
    implicitHeight: 96
    scale: Palette.Theme.cavaScale

    AudioListener {
        id: feed
        active: root.shown
    }

    AudioWave {
        anchors.fill: parent
        anchors.leftMargin: 20
        anchors.rightMargin: 20
        anchors.topMargin: 14
        anchors.bottomMargin: 14
        // The square root lifts quiet passages.
        levels: feed.levels.map(Math.sqrt)
        attack: 0.65
        release: 0.16
    }
}
