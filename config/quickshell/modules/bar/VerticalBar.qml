import Quickshell
import Quickshell.Bluetooth
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import "../../components/material"
import "../../theme" as Palette

Item {
    id: root

    required property var bar
    property real thickness: 44
    property real filletSize: Palette.Theme.screenFrameRadius

    property real islandness: bar.island ? 1 : 0
    Behavior on islandness {
        NumberAnimation {
            duration: Palette.Theme.motionFast
            easing.type: Easing.OutCubic
        }
    }
    readonly property real inset: bar.islandGap * islandness
    readonly property real frameInset: Palette.Theme.screenFrameBorder * (1 - islandness)

    readonly property real pillInset: 6
    readonly property real pillWidth: strip.width - pillInset * 2
    readonly property real pillRadius: bar.capsuleRadius

    Rectangle {
        id: strip
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.topMargin: root.inset
        anchors.bottomMargin: root.inset
        anchors.leftMargin: root.inset
        width: root.thickness
        radius: root.bar.capsuleRadius * root.islandness
        color: Palette.Theme.bg
    }

    RoundCorner {
        anchors.left: strip.right
        anchors.top: parent.top
        anchors.topMargin: root.frameInset
        corner: "topLeft"
        size: root.filletSize
        color: strip.color
        opacity: 1 - root.islandness
    }

    RoundCorner {
        anchors.left: strip.right
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.frameInset
        corner: "bottomLeft"
        size: root.filletSize
        color: strip.color
        opacity: 1 - root.islandness
    }

    ColumnLayout {
        id: topGroup
        anchors.top: strip.top
        anchors.topMargin: 8
        anchors.horizontalCenter: strip.horizontalCenter
        spacing: 8

        BarButton {
            Layout.alignment: Qt.AlignHCenter
            onClicked: root.bar.launcher.toggle()

            Logo {
                anchors.centerIn: parent
            }
        }

        Pill {
            Layout.alignment: Qt.AlignHCenter
            implicitHeight: workspaces.implicitHeight + 20

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (root.bar.workspacesService)
                        root.bar.workspacesService.step(1);
                }
            }

            Workspaces {
                id: workspaces
                anchors.centerIn: parent
                vertical: true
                trimToUsed: true
                cap: 5
                service: root.bar.workspacesService
            }
        }
    }

    Item {
        id: middle
        anchors.top: topGroup.bottom
        anchors.bottom: bottomGroup.top
        anchors.left: strip.left
        anchors.right: strip.right
        anchors.topMargin: 12
        anchors.bottomMargin: 12

        TextMetrics {
            id: titleMetrics
            text: title.text
            font: title.font
        }

        // In the middle of the whole bar, unless the buttons are in the way.
        ColumnLayout {
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.max(0, Math.min(middle.height - height, strip.y + (strip.height - height) / 2 - middle.y))
            spacing: 10
            visible: middle.height > 40

            Item {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: 20
                implicitHeight: 20

                IconImage {
                    anchors.centerIn: parent
                    implicitSize: 18
                    source: root.bar.iconForClass(root.bar.appClass)
                    visible: root.bar.appClass !== "" && source !== ""
                    smooth: true
                    mipmap: true
                }

                Icon {
                    anchors.centerIn: parent
                    visible: root.bar.appClass === ""
                    text: "desktop_windows"
                    color: Palette.Theme.textMuted
                }
            }

            Item {
                id: titleBox
                readonly property real maxLength: Math.max(0, middle.height - 30)
                readonly property real length: Math.min(Math.ceil(titleMetrics.advanceWidth) + 2, maxLength)

                Layout.alignment: Qt.AlignHCenter
                implicitWidth: title.height
                implicitHeight: length

                StyledText {
                    id: title
                    anchors.centerIn: parent
                    width: titleBox.length
                    rotation: 90
                    text: root.bar.appTitle || "Desktop"
                    color: Palette.Theme.textSecondary
                    font.pixelSize: Palette.Theme.fontSizeSmall
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }
            }
        }
    }

    ColumnLayout {
        id: bottomGroup
        anchors.bottom: strip.bottom
        anchors.bottomMargin: 8
        anchors.horizontalCenter: strip.horizontalCenter
        spacing: 8

        Pill {
            Layout.alignment: Qt.AlignHCenter
            implicitHeight: clockColumn.implicitHeight + 14

            SystemClock {
                id: clock
                precision: SystemClock.Minutes
            }

            StateLayer {
                radius: parent.radius
                hovered: clockMouse.containsMouse
                pressed: clockMouse.pressed
            }

            MouseArea {
                id: clockMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Quickshell.execDetached(["quickshell", "ipc", "call", "calendar", "toggle"])
            }

            ColumnLayout {
                id: clockColumn
                anchors.centerIn: parent
                spacing: 0

                ClockDigits {
                    text: Qt.formatDateTime(clock.date, "hh")
                }

                ClockDigits {
                    text: Qt.formatDateTime(clock.date, "mm")
                    color: Palette.Theme.accent
                }
            }
        }

        Pill {
            id: status
            Layout.alignment: Qt.AlignHCenter
            implicitHeight: statusColumn.implicitHeight + 16

            readonly property bool bluetoothOn: Bluetooth.defaultAdapter ? Bluetooth.defaultAdapter.enabled : false

            StateLayer {
                radius: parent.radius
                hovered: statusMouse.containsMouse
                pressed: statusMouse.pressed
            }

            MouseArea {
                id: statusMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.bar.controlCenter.toggle()
            }

            ColumnLayout {
                id: statusColumn
                anchors.centerIn: parent
                spacing: 8

                NetworkIcon {
                    Layout.alignment: Qt.AlignHCenter
                }

                Icon {
                    Layout.alignment: Qt.AlignHCenter
                    visible: status.bluetoothOn
                    text: "bluetooth"
                    font.pixelSize: Palette.Theme.iconSizeSmall
                }

                Battery {
                    Layout.alignment: Qt.AlignHCenter
                    bar: root.bar
                    vertical: true
                }
            }
        }

        Pill {
            Layout.alignment: Qt.AlignHCenter
            visible: tray.implicitHeight > 0
            implicitHeight: tray.implicitHeight + 8

            Tray {
                id: tray
                anchors.centerIn: parent
                parentWindow: root.bar
                vertical: true
                cellSize: root.pillWidth - 8
                cellRadius: Math.max(0, root.pillRadius - 4)
            }
        }

        BarButton {
            Layout.alignment: Qt.AlignHCenter
            onClicked: root.bar.toggleSettings()

            Icon {
                anchors.centerIn: parent
                text: "settings"
                color: Palette.Theme.textSecondary
            }
        }

        BarButton {
            id: power
            Layout.alignment: Qt.AlignHCenter
            onClicked: root.bar.powerMenu.toggle()

            Icon {
                anchors.centerIn: parent
                text: "power_settings_new"
                color: power.hovered ? Palette.Theme.errorColor : Palette.Theme.textSecondary

                Behavior on color {
                    ColorMotion {}
                }
            }
        }
    }

    component Pill: Capsule {
        implicitWidth: root.pillWidth
        radius: root.pillRadius
        color: Palette.Theme.surfaceContainerHigh
    }

    component BarButton: Item {
        id: button

        readonly property alias hovered: buttonMouse.containsMouse
        signal clicked

        implicitWidth: root.pillWidth
        implicitHeight: root.pillWidth

        scale: buttonMouse.pressed ? 0.88 : 1
        Behavior on scale {
            SpringMotion {
                fast: true
                bouncy: true
            }
        }

        StateLayer {
            radius: root.pillRadius
            hovered: buttonMouse.containsMouse
            pressed: buttonMouse.pressed
        }

        MouseArea {
            id: buttonMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.clicked()
        }
    }
}
