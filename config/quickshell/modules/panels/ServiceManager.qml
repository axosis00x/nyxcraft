import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "../../components/material"
import "../../theme" as Palette

PopupPanel {
    id: root

    ipcTarget: "services"

    property var entries: []
    readonly property string query: search.text
    property int selected: 0
    readonly property var filtered: entries.filter(entry => entry.unit.toLowerCase().indexOf(query.toLowerCase()) !== -1 || entry.description.toLowerCase().indexOf(query.toLowerCase()) !== -1)

    implicitWidth: Math.min(maxWidth - 20, 450)
    implicitHeight: Math.min(maxHeight - 12, 470)

    onQueryChanged: selected = 0
    onOpened: {
        search.text = "";
        selected = 0;
        refresh();
        search.grab();
    }

    function refresh() {
        serviceRead.running = true;
    }

    function parseServices(text) {
        var parsed = [];
        var lines = text.trim() === "" ? [] : text.trim().split("\n");
        for (var i = 0; i < lines.length; ++i) {
            var match = lines[i].trim().match(/^(\S+)\s+(\S+)\s+(\S+)\s+(\S+)\s*(.*)$/);
            if (match)
                parsed.push({
                    unit: match[1],
                    load: match[2],
                    active: match[3],
                    sub: match[4],
                    description: match[5]
                });
        }
        entries = parsed;
    }

    function move(delta) {
        if (filtered.length === 0)
            return;
        selected = Math.max(0, Math.min(filtered.length - 1, selected + delta));
        serviceList.positionViewAtIndex(selected, ListView.Contain);
    }

    function action(unit, operation) {
        serviceAction.exec(["systemctl", "--user", operation, unit]);
    }

    function toggleUnit(entry) {
        action(entry.unit, entry.active === "active" ? "stop" : "start");
    }

    function handleKey(event) {
        if (event.key === Qt.Key_Escape) {
            close();
            event.accepted = true;
        } else if (event.key === Qt.Key_Up) {
            move(-1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Down) {
            move(1);
            event.accepted = true;
        } else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && filtered.length > 0) {
            toggleUnit(filtered[selected]);
            event.accepted = true;
        } else if ((event.key === Qt.Key_R || event.key === Qt.Key_r) && filtered.length > 0) {
            action(filtered[selected].unit, "restart");
            event.accepted = true;
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            StyledText {
                text: "Services"
                color: Palette.Theme.textTitle
                font.pixelSize: Palette.Theme.fontSizeTitle
                font.weight: Font.DemiBold
                Layout.fillWidth: true
            }
            StyledText {
                text: root.entries.length + " units"
                color: Palette.Theme.textMuted
                font.pixelSize: Palette.Theme.fontSizeXs
            }
            Chip {
                label: "Refresh"
                onClicked: root.refresh()
            }
        }

        SearchField {
            id: search
            Layout.fillWidth: true
            placeholder: "Filter user services"
            onKeyPressed: event => root.handleKey(event)
        }

        ListView {
            id: serviceList
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 6
            model: root.filtered
            currentIndex: root.selected
            boundsBehavior: Flickable.StopAtBounds
            acceptedButtons: Qt.NoButton

            WheelScroll {
                view: serviceList
            }

            highlightFollowsCurrentItem: false
            highlight: MovingHighlight {
                target: serviceList.currentItem
                z: 2
                radius: Palette.Theme.radiusSmall
                color: "transparent"
                border.width: 1
                border.color: Palette.Theme.accent
            }
            delegate: Rectangle {
                required property var modelData
                required property int index
                width: serviceList.width
                height: 58
                radius: Palette.Theme.radiusSmall
                color: index === root.selected ? Palette.Theme.surfaceContainerHigh : Palette.Theme.surfaceContainerLow

                Behavior on color {
                    ColorMotion {}
                }

                HoverHandler {
                    onHoveredChanged: if (hovered)
                        root.selected = index
                }

                Rectangle {
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    width: 7
                    height: 7
                    radius: 4
                    color: modelData.active === "active" ? Palette.Theme.accent : Palette.Theme.textMuted
                }
                ColumnLayout {
                    anchors.left: parent.left
                    anchors.leftMargin: 28
                    anchors.right: actions.left
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1
                    StyledText {
                        text: modelData.unit
                        font.family: Palette.Theme.fontMono
                        font.pixelSize: Palette.Theme.fontSizeXs
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                    StyledText {
                        text: modelData.description || modelData.active + " · " + modelData.sub
                        color: Palette.Theme.textMuted
                        font.family: Palette.Theme.fontMono
                        font.pixelSize: Palette.Theme.fontSizeXs
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }
                RowLayout {
                    id: actions
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4
                    Chip {
                        label: modelData.active === "active" ? "Stop" : "Start"
                        onClicked: root.toggleUnit(modelData)
                    }
                    Chip {
                        label: "Restart"
                        onClicked: root.action(modelData.unit, "restart")
                    }
                }
            }
        }
    }

    Process {
        id: serviceRead
        command: ["systemctl", "--user", "list-units", "--type=service", "--all", "--no-legend", "--plain", "--no-pager"]
        stdout: StdioCollector {
            onStreamFinished: root.parseServices(text)
        }
    }
    Process {
        id: serviceAction
        onExited: root.refresh()
    }
    Keys.onPressed: event => root.handleKey(event)
}
