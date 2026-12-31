import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "../../components/material"
import "../../services"
import "../../theme" as Palette

Item {
    id: root

    property var media: null
    property var stats: null

    property bool active: false

    implicitHeight: grid.implicitHeight + 22

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    readonly property var weather: WeatherService

    function reset() {
        calendar.reset();
    }

    property string fullName: ""
    property string uptime: ""

    Process {
        id: whoami
        running: true
        command: ["sh", "-c", "getent passwd \"$USER\" | cut -d: -f5 | cut -d, -f1"]
        stdout: StdioCollector {
            onStreamFinished: root.fullName = text.trim()
        }
    }

    Process {
        id: uptimeRead
        command: ["cat", "/proc/uptime"]
        stdout: StdioCollector {
            onStreamFinished: {
                var s = Math.floor(Number(text.split(" ")[0]) || 0);
                var d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60);

                root.uptime = "up " + (d > 0 ? d + "d " + h + "h" : h > 0 ? h + "h " + m + "m" : m + "m");
            }
        }
    }

    Timer {
        interval: 60000
        running: root.active
        repeat: true
        triggeredOnStart: true
        onTriggered: uptimeRead.running = true
    }

    Timer {
        interval: 1000
        running: root.active && root.media && root.media.hasPlayer && root.media.player.isPlaying
        repeat: true
        onTriggered: root.media.player.positionChanged()
    }

    ColumnLayout {
        id: grid
        anchors.fill: parent

        anchors.margins: 10
        anchors.topMargin: 12
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 4
            Layout.rightMargin: 4
            spacing: 12

            Avatar {
                Layout.preferredWidth: 44
                Layout.preferredHeight: 44
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    text: root.fullName || Quickshell.env("USER")
                    font.pixelSize: Palette.Theme.fontSizeTitle
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                StyledText {
                    Layout.fillWidth: true
                    text: root.uptime
                    color: Palette.Theme.textMuted
                    font.pixelSize: Palette.Theme.fontSizeXs
                    elide: Text.ElideRight
                }
            }

            ColumnLayout {
                spacing: 0

                StyledText {
                    Layout.alignment: Qt.AlignRight
                    text: Qt.formatDateTime(clock.date, "hh:mm")
                    font.pixelSize: Palette.Theme.fontSizeDisplay
                    font.weight: Font.Bold
                }

                StyledText {
                    Layout.alignment: Qt.AlignRight
                    text: Qt.formatDateTime(clock.date, "ddd, d MMM") + (weather.available ? "  ·  " + weather.tempC + "°" : "")
                    color: Palette.Theme.textMuted
                    font.pixelSize: Palette.Theme.fontSizeXs
                }
            }
        }

        RowLayout {
            visible: Palette.Theme.dashCalendar || Palette.Theme.dashStats
            Layout.fillWidth: true
            spacing: 10

            Card {
                visible: Palette.Theme.dashCalendar
                Layout.fillWidth: true
                Layout.preferredWidth: 3
                Layout.preferredHeight: 196

                Calendar {
                    id: calendar
                    anchors.fill: parent
                    anchors.margins: 12
                }
            }

            Card {
                visible: Palette.Theme.dashStats
                Layout.fillWidth: true
                Layout.preferredWidth: 2
                // On its own the four rings fit in one row.
                Layout.preferredHeight: Palette.Theme.dashCalendar ? 196 : 104

                GridLayout {
                    anchors.centerIn: parent
                    columns: Palette.Theme.dashCalendar ? 2 : 4
                    columnSpacing: 22
                    rowSpacing: 10

                    StatRing {
                        size: 56
                        thickness: 5
                        value: root.stats ? root.stats.cpu : 0
                        label: "CPU"
                        accent: Palette.Theme.blue
                    }
                    StatRing {
                        size: 56
                        thickness: 5
                        value: root.stats ? root.stats.memory : 0
                        label: "RAM"
                        accent: Palette.Theme.purple
                    }
                    StatRing {
                        size: 56
                        thickness: 5
                        value: root.stats ? root.stats.disk : 0
                        label: "Disk"
                        accent: Palette.Theme.green
                    }
                    StatRing {
                        size: 56
                        thickness: 5
                        value: root.stats ? root.stats.temperatureFraction : 0
                        text: root.stats ? Math.round(root.stats.temperature) + "°" : "--"
                        label: "Temp"
                        accent: root.stats && root.stats.temperature >= 85 ? Palette.Theme.errorColor : root.stats && root.stats.temperature >= 70 ? Palette.Theme.warning : Palette.Theme.aqua
                    }
                }
            }
        }

        Card {
            id: nowPlaying
            visible: Palette.Theme.dashMedia
            Layout.fillWidth: true
            Layout.preferredHeight: 68

            readonly property var player: root.media ? root.media.player : null
            readonly property bool hasPlayer: root.media ? root.media.hasPlayer : false

            RowLayout {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 12
                visible: nowPlaying.hasPlayer

                CoverArt {
                    Layout.preferredWidth: 48
                    Layout.preferredHeight: 48
                    radius: Palette.Theme.radiusSmall
                    source: root.media ? root.media.artSource : ""
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    StyledText {
                        Layout.fillWidth: true
                        text: nowPlaying.player ? (nowPlaying.player.trackTitle || "Unknown track") : ""
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: nowPlaying.player ? (nowPlaying.player.trackArtist || "") : ""
                        color: Palette.Theme.textMuted
                        font.pixelSize: Palette.Theme.fontSizeXs
                        elide: Text.ElideRight
                    }
                }

                MediaControls {
                    player: nowPlaying.player
                }
            }

            Row {
                anchors.centerIn: parent
                visible: !nowPlaying.hasPlayer
                spacing: 8

                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "music_off"
                    color: Palette.Theme.textMuted
                }

                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Nothing playing"
                    color: Palette.Theme.textMuted
                    font.pixelSize: Palette.Theme.fontSizeSmall
                }
            }
        }
    }
}
