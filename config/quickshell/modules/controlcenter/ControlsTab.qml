import QtQuick
import QtQuick.Layouts
import "../../components/material"
import "../../theme" as Palette

// Connections, levels and quick toggles, or the list of one of the connections.
Item {
    id: root

    required property var center
    property bool active: false

    readonly property var levels: center.levelsService
    readonly property bool inList: center.showingDetail

    implicitHeight: grid.implicitHeight + 20

    ColumnLayout {
        id: grid
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 10
        spacing: 10
        opacity: root.inList ? 0 : 1
        scale: root.inList ? 0.98 : 1
        transformOrigin: Item.Top
        visible: opacity > 0.01
        enabled: !root.inList

        Behavior on opacity {
            FadeMotion {
                fast: false
            }
        }
        Behavior on scale {
            SpringMotion {
                bouncy: true
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            DotMatrix {
                visible: Palette.Theme.showGlyph
                Layout.preferredWidth: connections.implicitHeight
                Layout.preferredHeight: connections.implicitHeight
                running: root.active && !root.inList && Palette.Theme.showGlyph
            }

            ColumnLayout {
                id: connections
                Layout.fillWidth: true
                spacing: 10

                ConnectionPill {
                    readonly property var wifi: root.center.wifi
                    Layout.fillWidth: true
                    icon: wifi.wiredConnected ? "\ueb2f" : wifi.powered ? "\ue1ba" : "\ue648"
                    title: "Network"
                    subtitle: wifi.summary
                    active: wifi.powered || wifi.wiredConnected
                    onClicked: wifi.toggle()
                    onOpenList: root.center.detailMode = "wifi"
                }

                ConnectionPill {
                    readonly property var bluetooth: root.center.bluetooth
                    Layout.fillWidth: true
                    icon: "\ue1a7"
                    title: "Bluetooth"
                    subtitle: bluetooth.summary
                    active: bluetooth.powered
                    onClicked: bluetooth.toggle()
                    onOpenList: root.center.detailMode = "bluetooth"
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Card {
                Layout.fillWidth: true
                Layout.preferredHeight: sliders.implicitHeight + 20

                ColumnLayout {
                    id: sliders
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 2

                    ControlSlider {
                        Layout.fillWidth: true
                        iconGlyph: root.levels.muted || root.levels.volume <= 0.01 ? "\ue04f" : (root.levels.volume < 0.5 ? "\ue04d" : "\ue050")
                        accent: Palette.Theme.blue
                        value: root.levels.volume
                        onIconClicked: root.levels.toggleMute()
                        onIconRightClicked: root.center.openWiremix()
                        onValueRequested: value => root.levels.setVolume(value)
                    }

                    ControlSlider {
                        Layout.fillWidth: true
                        iconGlyph: root.levels.brightness < 0.5 ? "\ue1ab" : "\ue1ac"
                        accent: Palette.Theme.yellow
                        value: root.levels.brightness
                        onValueRequested: value => root.levels.setBrightness(value)
                    }

                    ControlSlider {
                        Layout.fillWidth: true
                        iconGlyph: root.levels.micMuted ? "\ue02b" : "\ue029"
                        accent: Palette.Theme.purple
                        value: root.levels.mic
                        onIconClicked: root.levels.toggleMicMute()
                        onValueRequested: value => root.levels.setMic(value)
                    }
                }
            }

            Card {
                Layout.preferredHeight: sliders.implicitHeight + 20
                Layout.preferredWidth: height

                GridLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    columns: 2
                    columnSpacing: 10
                    rowSpacing: 10

                    QuickToggle {
                        icon: "\uef5e"
                        tint: Palette.Theme.purple
                        active: root.center.hyprsunsetEnabled
                        onClicked: root.center.toggleHyprsunset()
                    }

                    QuickToggle {
                        icon: "\ue6ec"
                        tint: Palette.Theme.blue
                        active: root.center.dndEnabled
                        onClicked: root.center.toggleDnd()
                    }

                    QuickToggle {
                        icon: "\uefef"
                        tint: Palette.Theme.green
                        active: root.center.keepAwake
                        onClicked: root.center.toggleKeepAwake()
                    }

                    QuickToggle {
                        readonly property string profile: root.center.powerProfile
                        icon: profile === "power-saver" ? "\ue9e4" : profile === "performance" ? "\uea0b" : "\ue8d4"
                        shapeRadius: profile === "power-saver" ? 31 : profile === "performance" ? 4 : Palette.Theme.radiusMedium
                        tint: Palette.Theme.orange
                        active: root.center.powerProfileLoaded
                        pulseKey: profile
                        onClicked: root.center.cyclePowerProfile()
                    }
                }
            }
        }
    }

    DeviceList {
        anchors.fill: parent
        service: root.center.wifi
        shown: root.center.detailMode === "wifi"
        onBack: root.center.detailMode = "none"
    }

    DeviceList {
        anchors.fill: parent
        service: root.center.bluetooth
        shown: root.center.detailMode === "bluetooth"
        onBack: root.center.detailMode = "none"
    }
}
