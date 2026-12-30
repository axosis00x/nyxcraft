import QtQuick
import "../../components/material"
import "../../services"
import "../../theme" as Palette

// The current weather as a filled icon, with the sun or moon behind the cloud
// when it is partly cloudy.
Item {
    id: root

    readonly property string glyph: WeatherService.iconGlyph(WeatherService.weatherCode)
    readonly property bool partly: glyph.startsWith("partly_cloudy")
    readonly property color skyColor: WeatherService.night ? Palette.Theme.textSecondary : Palette.Theme.yellow

    implicitWidth: 48
    implicitHeight: 48

    FilledIcon {
        visible: root.partly
        anchors.right: parent.right
        anchors.top: parent.top
        text: WeatherService.night ? "bedtime" : "sunny"
        color: root.skyColor
        font.pixelSize: parent.height * 0.68
    }

    FilledIcon {
        anchors.left: root.partly ? parent.left : undefined
        anchors.bottom: root.partly ? parent.bottom : undefined
        anchors.centerIn: root.partly ? undefined : parent
        anchors.bottomMargin: -4
        text: root.partly ? "cloud" : root.glyph
        color: {
            switch (root.glyph) {
            case "sunny":
            case "bedtime":
                return root.skyColor;
            case "rainy":
            case "thunderstorm":
                return Palette.Theme.blue;
            case "weather_snowy":
                return Palette.Theme.aqua;
            default:
                return Palette.Theme.textPrimary;
            }
        }
        font.pixelSize: parent.height * (root.partly ? 0.8 : 1)
    }
}
