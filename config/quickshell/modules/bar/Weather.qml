import QtQuick
import QtQuick.Layouts
import "../../components/material"
import "../../services"
import "../../theme" as Palette

Item {
    id: root

    readonly property bool available: WeatherService.available

    visible: available
    implicitWidth: row.implicitWidth
    implicitHeight: 30
    opacity: WeatherService.isStale ? 0.55 : 1

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 5

        Icon {
            Layout.alignment: Qt.AlignCenter
            text: WeatherService.iconGlyph(WeatherService.weatherCode)
            font.pixelSize: Palette.Theme.fontSizeBody
        }

        StyledText {
            Layout.alignment: Qt.AlignCenter
            text: WeatherService.tempC + "°C"
            font.pixelSize: Palette.Theme.fontSizeBody
            font.family: Palette.Theme.fontMono
        }
    }
}
