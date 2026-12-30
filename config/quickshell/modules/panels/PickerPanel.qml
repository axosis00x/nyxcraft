import QtQuick
import QtQuick.Layouts
import "../../components/material"
import "../../theme" as Palette

// A panel to search and pick from a list: theme, bar layout, clipboard.
PopupPanel {
    id: root

    property alias items: list.items
    property alias itemKey: list.itemKey
    property alias selected: list.selected
    property alias row: list.delegate
    property alias icon: field.icon
    property alias iconColor: field.iconColor
    property alias placeholder: field.placeholder
    property string emptyIcon: "search_off"
    property string emptyText: "No results for '" + query + "'"
    default property alias trailing: field.trailing
    readonly property string query: field.text

    signal picked(int index)
    // Sent before the panel's own keys; accept the event to keep it.
    signal keyPressed(var event)

    function clearSearch() {
        field.text = "";
        field.grab();
    }

    function handleKey(event) {
        keyPressed(event);
        if (event.accepted)
            return;
        event.accepted = true;
        switch (event.key) {
        case Qt.Key_Escape:
            if (field.text !== "")
                field.text = "";
            else
                close();
            break;
        case Qt.Key_Up:
            list.step(1);
            break;
        case Qt.Key_Down:
            list.step(-1);
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            if (selected < items.length)
                picked(selected);
            break;
        default:
            event.accepted = false;
        }
    }

    implicitWidth: Math.min(maxWidth - 32, Palette.Theme.listPanelWidth)
    implicitHeight: list.visibleRows * list.itemHeight + field.implicitHeight + 18

    onQueryChanged: selected = 0
    onOpened: {
        selected = 0;
        clearSearch();
    }
    Keys.onPressed: event => handleKey(event)

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: 6
        anchors.bottomMargin: 6
        spacing: 6

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            EmptyState {
                anchors.centerIn: parent
                visible: root.items.length === 0
                icon: root.emptyIcon
                text: root.emptyText
            }

            PickerList {
                id: list
                anchors.fill: parent
                onActivated: index => root.picked(index)
            }
        }

        SearchField {
            id: field
            Layout.fillWidth: true
            Layout.leftMargin: 6
            Layout.rightMargin: 6
            onKeyPressed: event => root.handleKey(event)
        }
    }
}
