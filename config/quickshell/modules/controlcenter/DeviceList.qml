pragma ComponentBehavior: Bound

import Quickshell
import QtQuick
import QtQuick.Layouts
import "../../components/material"
import "../../theme" as Palette

// The networks or devices of a WifiService or BluetoothService.
Item {
    id: root

    required property var service
    property bool shown: false

    signal back

    opacity: shown ? 1 : 0
    visible: opacity > 0.01
    enabled: shown

    Behavior on opacity {
        FadeMotion {
            fast: false
        }
    }

    RowLayout {
        id: header
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 10
        height: 36
        spacing: 8

        IconButton {
            icon: "arrow_back"
            implicitWidth: 32
            implicitHeight: 32
            onClicked: root.back()
        }

        StyledText {
            Layout.fillWidth: true
            text: root.service.title
            font.pixelSize: Palette.Theme.fontSizeTitle
            font.weight: Font.DemiBold
        }

        Item {
            Layout.preferredWidth: 32
            Layout.preferredHeight: 32
            visible: root.service.powered

            Spinner {
                anchors.centerIn: parent
                visible: root.service.scanning
            }

            IconButton {
                anchors.fill: parent
                visible: !root.service.scanning
                icon: "refresh"
                onClicked: root.service.rescan()
            }
        }

        ToggleSwitch {
            Layout.rightMargin: 4
            visible: root.service.available
            checked: root.service.powered
            onToggled: root.service.toggle()
        }
    }

    EmptyState {
        anchors.centerIn: list
        visible: list.count === 0
        icon: root.service.emptyIcon
        text: root.service.emptyText
    }

    ListView {
        id: list
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: header.bottom
        anchors.bottom: parent.bottom
        anchors.margins: 10
        anchors.topMargin: 8
        clip: true
        spacing: 2
        cacheBuffer: 600
        currentIndex: -1
        boundsBehavior: Flickable.StopAtBounds
        acceptedButtons: Qt.NoButton

        // Moves the rows that changed instead of building the list again.
        model: ScriptModel {
            values: root.service.items
        }

        WheelScroll {
            view: list
        }

        HoverHandler {
            id: listHover
        }

        highlightFollowsCurrentItem: false
        highlight: MovingHighlight {
            readonly property Item row: listHover.hovered && list.currentItem ? list.currentItem.row : null
            // An open row and the connected one have their own background.
            target: row && !row.open && !row.connected ? row : null
        }

        // The highlight follows its row when the list moves below the pointer.
        Connections {
            target: list.currentItem
            function onYChanged() {
                list.highlightItem?.snap();
            }
        }

        add: Transition {
            FadeMotion {
                property: "opacity"
                from: 0
                to: 1
                fast: false
            }
        }
        displaced: Transition {
            FadeMotion {
                property: "y"
                fast: false
            }
            FadeMotion {
                property: "opacity"
                to: 1
            }
        }
        move: displaced

        delegate: Column {
            id: entry

            required property var modelData
            required property int index

            readonly property alias row: row
            readonly property string section: root.service.section(modelData)
            readonly property bool firstOfSection: section !== "" && (index === 0 || section !== root.service.section(root.service.items[index - 1]))

            width: ListView.view.width

            StyledText {
                visible: entry.firstOfSection
                text: entry.section
                color: Palette.Theme.textMuted
                font.pixelSize: Palette.Theme.fontSizeXs
                font.weight: Font.DemiBold
                topPadding: entry.index === 0 ? 2 : 10
                bottomPadding: 6
                leftPadding: 8
            }

            DeviceRow {
                id: row
                width: parent.width
                icon: root.service.icon(entry.modelData)
                title: entry.modelData?.name ?? ""
                subtitle: root.service.subtitle(entry.modelData)
                connected: entry.modelData?.connected ?? false
                busy: root.service.busy(entry.modelData)
                locked: root.service.locked(entry.modelData)
                removable: root.service.removable(entry.modelData)
                open: entry.modelData !== null && root.service.authNetwork === entry.modelData
                onHoveredChanged: if (hovered)
                    list.currentIndex = entry.index
                onOpenChanged: if (open)
                    reveal.restart()
                onClicked: root.service.activate(entry.modelData)
                onDisconnectClicked: root.service.disconnect(entry.modelData)
                onRemoveClicked: root.service.remove(entry.modelData)

                Loader {
                    width: parent.width
                    active: row.open
                    sourceComponent: PasswordForm {
                        service: root.service
                    }
                }

                // Scrolls the password field into view once it has opened.
                Timer {
                    id: reveal
                    interval: Palette.Theme.effectDefault + 20
                    onTriggered: list.positionViewAtIndex(entry.index, ListView.Contain)
                }
            }
        }
    }
}
