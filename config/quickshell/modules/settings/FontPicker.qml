import QtQuick
import "../../components/material"
import "../../lib/fonts.js" as Fonts
import "../../theme" as Palette

// The shell's font: a row with the current one that opens a searchable list.
Rectangle {
    id: root

    required property var panel

    readonly property string current: panel.choice("fontFamily")
    readonly property int rowHeight: 40
    property bool open: false
    property var families: []

    // "" is the shell's own choice of fonts.
    readonly property var matches: {
        var words = search.text.toLowerCase().split(" ");
        return [""].concat(families).filter(name => words.every(w => label(name).toLowerCase().includes(w)));
    }

    function label(name) {
        return name || "Default (SF Pro)";
    }

    onOpenChanged: {
        search.text = "";
        if (!open)
            return;
        families = Fonts.families(Qt.fontFamilies());
        list.positionViewAtIndex(Math.max(0, matches.indexOf(current)), ListView.Center);
        search.grab();
    }

    implicitHeight: header.height + (open ? chooser.height : 0)
    radius: Palette.Theme.radiusMedium
    color: Palette.Theme.surfaceContainer
    clip: true

    Behavior on implicitHeight {
        FadeMotion {
            fast: false
        }
    }

    SettingsRow {
        id: header
        width: parent.width
        icon: "font_download"
        title: "Font"
        subtitle: root.label(root.current)
        last: !root.open
        onActivated: root.open = !root.open
    }

    Column {
        id: chooser
        anchors.top: header.bottom
        x: Palette.Theme.spacingMedium
        width: parent.width - x * 2
        topPadding: Palette.Theme.spacingMedium
        bottomPadding: Palette.Theme.spacingMedium
        spacing: Palette.Theme.spacingSmall
        visible: root.open

        SearchField {
            id: search
            width: parent.width
            placeholder: "Search fonts"
            onKeyPressed: event => {
                if (event.key !== Qt.Key_Return && event.key !== Qt.Key_Enter)
                    return;
                if (root.matches.length > 0)
                    root.panel.setChoice("fontFamily", root.matches[0]);
                event.accepted = true;
            }
        }

        ListView {
            id: list
            width: parent.width
            height: root.rowHeight * 6
            clip: true
            model: root.matches
            boundsBehavior: Flickable.StopAtBounds
            acceptedButtons: Qt.NoButton

            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: event => {
                    var by = event.pixelDelta.y || event.angleDelta.y / 120 * root.rowHeight * 2;
                    list.contentY = Math.max(list.originY, Math.min(list.originY + Math.max(0, list.contentHeight - list.height), list.contentY - by));
                    event.accepted = true;
                }
            }

            delegate: Rectangle {
                id: row

                required property string modelData
                readonly property bool selected: root.current === modelData

                width: list.width
                height: root.rowHeight
                radius: Palette.Theme.radiusSmall
                color: selected ? Palette.Theme.accentTonal : "transparent"

                StateLayer {
                    radius: parent.radius
                    hovered: mouse.containsMouse
                    pressed: mouse.pressed
                }

                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    x: Palette.Theme.spacingMedium
                    width: parent.width - x * 2 - 28
                    text: root.label(row.modelData)
                    color: row.selected ? Palette.Theme.accent : Palette.Theme.textPrimary
                    font.family: row.modelData || Palette.Theme.defaultSans
                    elide: Text.ElideRight
                }

                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right
                    anchors.rightMargin: Palette.Theme.spacingMedium
                    visible: row.selected
                    text: "check"
                    color: Palette.Theme.accent
                }

                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.panel.setChoice("fontFamily", row.modelData)
                }
            }

            EmptyState {
                anchors.centerIn: parent
                visible: list.count === 0
                icon: "search_off"
                text: "No fonts found"
            }
        }
    }
}
