import QtQuick
import QtQuick.Layouts
import "../../components/material"
import "../../theme" as Palette

// One line of the vertical bar's clock.
StyledText {
    Layout.alignment: Qt.AlignHCenter
    font.pixelSize: Palette.Theme.fontSizeBody
    font.weight: Font.DemiBold
    font.features: ({
            "tnum": 1
        })
}
