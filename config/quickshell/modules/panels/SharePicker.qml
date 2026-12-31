import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "../../components/material"
import "../../lib/share-sources.js" as Sources
import "../../services"
import "../../theme" as Palette

// Asks what to share when an app wants the screen. scripts/share-picker.sh opens
// it and waits for the answer in a pipe.
PopupPanel {
    id: root

    // The pipe of the request being asked about, empty when there is none.
    property string reply: ""
    property bool remember: false
    property int tab: 0
    property var sources: [[], [], []]

    readonly property var tabs: ["Monitors", "Windows", "Workspaces", "Region"]
    readonly property bool region: tab === tabs.length - 1
    readonly property var items: region ? [] : sources[tab]
    readonly property bool ready: region || list.selected < items.length

    implicitWidth: Math.min(maxWidth - 24, 480)
    implicitHeight: content.implicitHeight + 32

    function answer(choice) {
        if (reply === "")
            return;
        send.exec(["sh", "-c", 'printf "%s\\n" "$2" >"$1"', "sh", reply, choice]);
        reply = "";
    }

    function share() {
        if (!ready)
            return;
        answer((remember ? "r/" : "/") + (region ? "region" : items[list.selected].key));
        // At once, or the closing panel would still be in the shared picture.
        close(true);
    }

    function show(index) {
        tab = (index + tabs.length) % tabs.length;
        list.selected = 0;
        list.rebuild();
    }

    onOpened: forceActiveFocus()
    onVisibleChanged: if (!visible)
        answer("")

    Keys.onPressed: event => {
        event.accepted = true;
        switch (event.key) {
        case Qt.Key_Escape:
            close();
            break;
        case Qt.Key_Left:
        case Qt.Key_Backtab:
            show(tab - 1);
            break;
        case Qt.Key_Right:
        case Qt.Key_Tab:
            show(tab + 1);
            break;
        case Qt.Key_Up:
            list.step(-1);
            break;
        case Qt.Key_Down:
            list.step(1);
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            share();
            break;
        default:
            event.accepted = false;
        }
    }

    Process {
        id: send
    }

    IpcHandler {
        target: "sharepicker"

        function ask(reply: string, monitors: string, windows: string, workspaces: string, remember: bool): bool {
            root.answer("");
            root.sources = [Sources.monitors(monitors), Sources.windows(windows), Sources.workspaces(workspaces)];
            root.remember = remember;
            root.show(0);
            root.reply = reply;
            root.open();
            return true;
        }
        function waiting(reply: string): bool {
            return root.reply === reply;
        }
    }

    ColumnLayout {
        id: content
        anchors.top: parent.top
        anchors.topMargin: 16
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width - 32
        spacing: Palette.Theme.spacingMedium

        StyledText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: "Select what to share"
            font.pixelSize: Palette.Theme.fontSizeHeadline
            font.weight: Font.DemiBold
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Repeater {
                model: root.tabs
                delegate: DialogButton {
                    required property string modelData
                    required property int index
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    label: modelData
                    active: root.tab === index
                    onClicked: root.show(index)
                }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.max(2, list.visibleRows) * list.itemHeight

            EmptyState {
                anchors.centerIn: parent
                visible: root.items.length === 0
                icon: root.region ? "crop_free" : "search_off"
                text: root.region ? "Draw the area to share after you press Share" : "Nothing to share here"
            }

            PickerList {
                id: list
                anchors.fill: parent
                clip: true
                verticalLayoutDirection: ListView.TopToBottom
                items: root.items
                itemKey: "key"
                delegate: PickerRow {
                    id: row
                    required property var modelData
                    title: modelData.title
                    subtitle: modelData.subtitle

                    Icon {
                        visible: !picture.visible
                        text: row.modelData.icon || "select_window"
                        color: row.selected ? Palette.Theme.accent : Palette.Theme.textSecondary
                    }
                    Image {
                        id: picture
                        Layout.preferredWidth: 24
                        Layout.preferredHeight: 24
                        visible: status === Image.Ready
                        source: row.modelData.app ? Icons.path(row.modelData.app, "") : ""
                        sourceSize: Qt.size(48, 48)
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            ToggleSwitch {
                checked: root.remember
                onToggled: value => root.remember = value
            }
            StyledText {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                text: "Remember for this app"
                color: Palette.Theme.textSecondary
                font.pixelSize: Palette.Theme.fontSizeSmall
                elide: Text.ElideRight
            }
            DialogButton {
                label: "Cancel"
                onClicked: root.close()
            }
            DialogButton {
                label: "Share"
                active: true
                enabled: root.ready
                onClicked: root.share()
            }
        }
    }
}
