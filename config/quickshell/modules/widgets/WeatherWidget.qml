import QtQuick
import QtQuick.Layouts
import "../../components/material"
import "../../services"
import "../../theme" as Palette

Widget {
    id: root

    readonly property var service: WeatherService

    widgetId: "weather"
    ready: service.available
    implicitWidth: 248
    implicitHeight: 128
    scale: Palette.Theme.weatherScale

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            WeatherIcon {}

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    text: root.service.tempC + "°"
                    font.pixelSize: Palette.Theme.fontSizeDisplay
                    font.weight: Font.Bold
                }

                StyledText {
                    Layout.fillWidth: true
                    text: root.service.conditionText
                    color: Palette.Theme.textSecondary
                    font.pixelSize: Palette.Theme.fontSizeSmall
                    elide: Text.ElideRight
                }
            }

            ColumnLayout {
                Layout.alignment: Qt.AlignTop
                spacing: 2

                RowLayout {
                    Layout.alignment: Qt.AlignRight
                    spacing: 4

                    // The last reading, because the weather can't be reached.
                    Icon {
                        visible: root.service.isStale
                        text: "cloud_off"
                        color: Palette.Theme.textMuted
                        font.pixelSize: Palette.Theme.fontSizeSmall
                    }

                    StyledText {
                        Layout.maximumWidth: 90
                        visible: text !== ""
                        text: root.service.location
                        font.pixelSize: Palette.Theme.fontSizeSmall
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                }

                StyledText {
                    Layout.alignment: Qt.AlignRight
                    visible: root.service.highC !== ""
                    text: "↑" + root.service.highC + "°  ↓" + root.service.lowC + "°"
                    color: Palette.Theme.textSecondary
                    font.pixelSize: Palette.Theme.fontSizeXs
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: Palette.Theme.outlineSoft
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Detail {
                icon: "thermostat"
                text: root.service.feelsLikeC !== "" ? root.service.feelsLikeC + "°" : "--"
            }
            Detail {
                icon: "humidity_percentage"
                text: root.service.humidity !== "" ? root.service.humidity + "%" : "--"
            }
            Detail {
                icon: "air"
                text: root.service.windKmph !== "" ? root.service.windKmph + " km/h" : "--"
            }
        }
    }

    component Detail: Item {
        id: detail

        required property string icon
        required property string text

        Layout.fillWidth: true
        Layout.preferredHeight: 20

        Row {
            anchors.centerIn: parent
            spacing: 5

            FilledIcon {
                anchors.verticalCenter: parent.verticalCenter
                text: detail.icon
                color: Palette.Theme.accent
                font.pixelSize: Palette.Theme.iconSizeSmall
            }

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: detail.text
                font.pixelSize: Palette.Theme.fontSizeSmall
                font.weight: Font.Medium
            }
        }
    }
}
