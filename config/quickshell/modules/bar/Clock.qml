import Quickshell
import QtQuick
import "../../components/material"
import "../../theme" as Palette

StyledText {
    id: root

    text: Qt.formatDateTime(clock.date, "hh:mm")
    horizontalAlignment: Text.AlignHCenter

    font.family: Palette.Theme.fontMono
    font.pixelSize: Palette.Theme.fontSizeSmall
    font.weight: Font.DemiBold

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
}
