import Quickshell
import QtQuick
import QtQuick.Layouts
import "../../components/material"
import "../../theme" as Palette

PopupPanel {
    id: root

    ipcTarget: "calendar"

    implicitWidth: Math.min(maxWidth - 32, Palette.Theme.listPanelWidth)
    implicitHeight: Math.min(maxHeight - 12, content.implicitHeight + 28)

    onOpened: goToday()

    function handleKey(event) {
        if (event.key === Qt.Key_Escape) {
            close();
            event.accepted = true;
        } else if (event.key === Qt.Key_Left) {
            prevMonth();
            event.accepted = true;
        } else if (event.key === Qt.Key_Right) {
            nextMonth();
            event.accepted = true;
        }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    readonly property date today: clock.date
    property int viewYear: today.getFullYear()
    property int viewMonth: today.getMonth()
    property int selectedDay: today.getDate()
    property int selectedMonth: viewMonth
    property int selectedYear: viewYear

    readonly property var monthNames: ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
    readonly property var weekdayShort: ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]
    readonly property var weekdayNames: ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]

    function daysInMonth(year, month) {
        return new Date(year, month + 1, 0).getDate();
    }

    function firstWeekday(year, month) {
        return new Date(year, month, 1).getDay();
    }

    function isToday(day) {
        return day === root.today.getDate() && root.viewMonth === root.today.getMonth() && root.viewYear === root.today.getFullYear();
    }

    function isSelected(day) {
        return day === root.selectedDay && root.viewMonth === root.selectedMonth && root.viewYear === root.selectedYear;
    }

    function selectDay(day) {
        root.selectedDay = day;
        root.selectedMonth = root.viewMonth;
        root.selectedYear = root.viewYear;
    }

    function prevMonth() {
        if (root.viewMonth === 0) {
            root.viewMonth = 11;
            root.viewYear -= 1;
        } else {
            root.viewMonth -= 1;
        }
    }

    function nextMonth() {
        if (root.viewMonth === 11) {
            root.viewMonth = 0;
            root.viewYear += 1;
        } else {
            root.viewMonth += 1;
        }
    }

    function goToday() {
        root.viewYear = root.today.getFullYear();
        root.viewMonth = root.today.getMonth();
        root.selectDay(root.today.getDate());
    }
    readonly property var dayModel: {
        var lead = firstWeekday(viewYear, viewMonth);
        var total = daysInMonth(viewYear, viewMonth);
        var prevTotal = daysInMonth(viewMonth === 0 ? viewYear - 1 : viewYear, (viewMonth + 11) % 12);
        var slots = Math.ceil((lead + total) / 7) * 7;
        var out = [];
        for (var i = 0; i < slots; i++) {
            var day = i - lead + 1;
            if (day < 1)
                out.push({
                    day: 0,
                    label: prevTotal + day,
                    weekday: i % 7
                });
            else if (day > total)
                out.push({
                    day: 0,
                    label: day - total,
                    weekday: i % 7
                });
            else
                out.push({
                    day: day,
                    label: day,
                    weekday: i % 7
                });
        }
        return out;
    }
    readonly property string selectedRelative: {
        var t = new Date(today.getFullYear(), today.getMonth(), today.getDate());
        var s = new Date(selectedYear, selectedMonth, selectedDay);
        var d = Math.round((s - t) / 86400000);
        if (d === 0)
            return "Today";
        if (d === 1)
            return "Tomorrow";
        if (d === -1)
            return "Yesterday";
        return d > 0 ? "In " + d + " days" : -d + " days ago";
    }

    ColumnLayout {
        id: content
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 14
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 6
            spacing: 6

            ColumnLayout {
                spacing: 0

                StyledText {
                    text: root.monthNames[root.viewMonth]
                    color: Palette.Theme.textTitle
                    font.pixelSize: Palette.Theme.fontSizeHeadline
                    font.weight: Font.DemiBold
                }

                StyledText {
                    text: root.viewYear
                    color: Palette.Theme.textMuted
                    font.pixelSize: Palette.Theme.fontSizeSmall
                }
            }

            Item {
                Layout.fillWidth: true
            }

            Chip {
                label: "Today"
                visible: !(root.viewMonth === root.today.getMonth() && root.viewYear === root.today.getFullYear())
                Layout.alignment: Qt.AlignVCenter
                onClicked: root.goToday()
            }

            IconButton {
                icon: "chevron_left"
                implicitWidth: 34
                implicitHeight: 34
                Layout.alignment: Qt.AlignVCenter
                onClicked: root.prevMonth()
            }

            IconButton {
                icon: "chevron_right"
                implicitWidth: 34
                implicitHeight: 34
                Layout.alignment: Qt.AlignVCenter
                onClicked: root.nextMonth()
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: grid.implicitHeight + 16
            radius: Palette.Theme.radiusMedium
            color: Palette.Theme.surfaceContainer

            WheelHandler {
                // A touchpad sends many small steps; one month per notch's worth.
                property real turned: 0

                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onActiveChanged: turned = 0
                onWheel: event => {
                    turned += event.angleDelta.y;
                    if (Math.abs(turned) < 120)
                        return;
                    turned > 0 ? root.prevMonth() : root.nextMonth();
                    turned = 0;
                }
            }

            GridLayout {
                id: grid
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 8
                columns: 7
                rowSpacing: 2
                columnSpacing: 0

                Repeater {
                    model: root.weekdayShort
                    delegate: StyledText {
                        required property string modelData
                        required property int index
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.preferredHeight: 26
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: modelData
                        color: index === 0 || index === 6 ? Palette.Theme.textMuted : Palette.Theme.textSecondary
                        font.pixelSize: Palette.Theme.fontSizeXs
                        font.weight: Font.DemiBold
                    }
                }

                Repeater {
                    model: root.dayModel

                    delegate: Item {
                        id: cell

                        required property var modelData

                        readonly property int day: modelData.day
                        readonly property bool outside: day === 0
                        readonly property bool weekend: modelData.weekday === 0 || modelData.weekday === 6
                        readonly property bool today: !outside && root.isToday(day)
                        readonly property bool selected: !outside && root.isSelected(day)

                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.preferredHeight: 36

                        Rectangle {
                            anchors.centerIn: parent
                            width: 32
                            height: 32
                            radius: Math.min(width / 2, Palette.Theme.radiusSmall)
                            color: cell.today ? Palette.Theme.accent : (cell.selected ? Palette.Theme.accentTonal : "transparent")

                            Behavior on radius {
                                SpringMotion {}
                            }
                            Behavior on color {
                                ColorMotion {}
                            }

                            StateLayer {
                                radius: parent.radius
                                hovered: cellMouse.containsMouse && !cell.outside
                                pressed: cellMouse.pressed
                            }
                        }

                        StyledText {
                            anchors.centerIn: parent
                            text: cell.modelData.label
                            color: cell.today ? Palette.Theme.accentText : (cell.selected ? Palette.Theme.accent : (cell.outside ? Palette.Theme.textDisabled : (cell.weekend ? Palette.Theme.textSecondary : Palette.Theme.textPrimary)))
                            font.weight: cell.today || cell.selected ? Font.DemiBold : Font.Normal
                        }

                        MouseArea {
                            id: cellMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: !cell.outside
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.selectDay(cell.day)
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 6
            Layout.rightMargin: 6
            spacing: 8

            Icon {
                text: "event"
                color: Palette.Theme.accent
                font.pixelSize: Palette.Theme.iconSizeSmall
            }

            StyledText {
                Layout.fillWidth: true
                text: root.weekdayNames[new Date(root.selectedYear, root.selectedMonth, root.selectedDay).getDay()] + ", " + root.selectedDay + " " + root.monthNames[root.selectedMonth] + " " + root.selectedYear
                font.pixelSize: Palette.Theme.fontSizeSmall
                elide: Text.ElideRight
            }

            StyledText {
                text: root.selectedRelative
                color: Palette.Theme.textMuted
                font.pixelSize: Palette.Theme.fontSizeXs
            }
        }
    }

    Keys.onPressed: function (event) {
        root.handleKey(event);
    }
}
