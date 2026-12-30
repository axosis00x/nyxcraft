import Quickshell
import QtQuick
import QtQuick.Layouts
import "../../components/material"
import "../../theme" as Palette

Widget {
    id: root

    widgetId: "clock"
    implicitWidth: 248
    implicitHeight: mainColumn.implicitHeight + 28
    scale: Palette.Theme.clockScale

    SystemClock {
        id: clock

        enabled: root.shown
        precision: Palette.Theme.clockSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    readonly property int hours24: clock.date.getHours()
    readonly property int hours12: (hours24 % 12) === 0 ? 12 : (hours24 % 12)
    readonly property int minutes: clock.date.getMinutes()
    readonly property int seconds: clock.date.getSeconds()
    readonly property int dayOfMonth: clock.date.getDate()
    readonly property var weekdayNames: ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
    readonly property var monthNames: ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]

    function pad(n) {
        return n < 10 ? "0" + n : "" + n;
    }

    ColumnLayout {
        id: mainColumn
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 14
        anchors.leftMargin: 18
        anchors.rightMargin: 18
        spacing: 0

        RowLayout {
            Layout.fillWidth: true

            StyledText {
                Layout.fillWidth: true
                text: root.weekdayNames[clock.date.getDay()]
                color: Palette.Theme.accent
                font.weight: Font.DemiBold
            }

            StyledText {
                visible: !Palette.Theme.clock24h
                text: root.hours24 < 12 ? "AM" : "PM"
                color: Palette.Theme.textSecondary
                font.pixelSize: Palette.Theme.fontSizeXs
                font.weight: Font.DemiBold
                font.letterSpacing: 1
            }
        }

        RowLayout {
            Layout.topMargin: -4
            spacing: 6

            StyledText {
                Layout.alignment: Qt.AlignBaseline
                textFormat: Text.StyledText
                text: root.pad(Palette.Theme.clock24h ? root.hours24 : root.hours12) + "<font color='" + Palette.Theme.accent + "'>:</font>" + root.pad(root.minutes)
                font.pixelSize: 64
                font.weight: Font.DemiBold
                font.letterSpacing: -2
                font.features: {
                    "tnum": 1
                }
            }

            StyledText {
                Layout.alignment: Qt.AlignBaseline
                visible: Palette.Theme.clockSeconds
                text: root.pad(root.seconds)
                color: Palette.Theme.accent
                font.pixelSize: Palette.Theme.fontSizeHeadline
                font.weight: Font.DemiBold
                font.features: {
                    "tnum": 1
                }
            }
        }

        StyledText {
            Layout.topMargin: -4
            text: root.dayOfMonth + " " + root.monthNames[clock.date.getMonth()]
            color: Palette.Theme.textSecondary
        }
    }
}
