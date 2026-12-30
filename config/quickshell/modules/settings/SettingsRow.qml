import QtQuick
import QtQuick.Layouts
import "../../components/material"
import "../../theme" as Palette

Item {
    id: root

    property string kind: "nav"

    property string valueText: ""
    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property string infoText: ""
    property bool first: true
    property bool last: true
    property bool checked: false
    property string buttonLabel: ""
    property real value: 0
    property var options: []
    property string current: ""

    signal activated
    signal toggled(bool value)
    signal moved(real value)
    signal stepped(int direction)
    signal picked(string id)

    readonly property bool interactive: kind === "nav" || kind === "switch"
    readonly property bool compactRow: ["nav", "switch", "info", "action"].includes(kind)
    readonly property real groupRadius: Palette.Theme.radiusMedium
    readonly property bool morph: mouse.pressed && interactive

    implicitHeight: kind === "slider" ? 82 : (kind === "segment" || kind === "swatches" ? 98 : (subtitle !== "" ? 58 : 48))

    Rectangle {
        id: shape
        anchors.fill: parent
        anchors.margins: root.morph ? 3 : 0
        topLeftRadius: root.morph ? Palette.Theme.radiusMedium : (root.first ? root.groupRadius : 0)
        topRightRadius: topLeftRadius
        bottomLeftRadius: root.morph ? Palette.Theme.radiusMedium : (root.last ? root.groupRadius : 0)
        bottomRightRadius: bottomLeftRadius
        color: root.morph ? Palette.Theme.surfaceContainerHigh : "transparent"

        Behavior on anchors.margins {
            SpringMotion {
                fast: true
            }
        }
        Behavior on topLeftRadius {
            SpringMotion {}
        }
        Behavior on bottomLeftRadius {
            SpringMotion {}
        }
        Behavior on color {
            ColorMotion {}
        }

        StateLayer {
            topLeftRadius: parent.topLeftRadius
            topRightRadius: parent.topRightRadius
            bottomLeftRadius: parent.bottomLeftRadius
            bottomRightRadius: parent.bottomRightRadius
            hovered: mouse.containsMouse && root.interactive
        }
    }

    Rectangle {
        visible: !root.last
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right

        height: 2
        color: Palette.Theme.bg
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.interactive
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: {
            if (root.kind === "switch")
                root.toggled(!root.checked);
            else
                root.activated();
        }
    }

    Loader {
        active: root.compactRow
        anchors.fill: parent
        anchors.leftMargin: Palette.Theme.spacingLarge
        anchors.rightMargin: Palette.Theme.spacingLarge
        sourceComponent: Component {
            RowLayout {
                spacing: 14

                Icon {
                    visible: root.icon !== ""
                    Layout.alignment: Qt.AlignVCenter
                    Layout.preferredWidth: Palette.Theme.iconSize
                    text: root.icon
                    color: Palette.Theme.textMuted
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 2

                    StyledText {
                        Layout.fillWidth: true
                        text: root.title
                        color: Palette.Theme.textPrimary
                        elide: Text.ElideRight

                        Behavior on color {
                            ColorMotion {}
                        }
                    }

                    StyledText {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: root.subtitle
                        color: Palette.Theme.textMuted
                        font.pixelSize: Palette.Theme.fontSizeXs
                        elide: Text.ElideRight

                        Behavior on color {
                            ColorMotion {}
                        }
                    }
                }

                Icon {
                    visible: root.kind === "nav"
                    text: "chevron_right"
                    color: Palette.Theme.textMuted

                    Layout.rightMargin: mouse.containsMouse ? -3 : 0

                    Behavior on Layout.rightMargin {
                        SpringMotion {
                            fast: true
                        }
                    }
                }

                Loader {
                    active: root.kind === "switch"
                    visible: active
                    Layout.alignment: Qt.AlignVCenter
                    sourceComponent: Component {
                        ToggleSwitch {
                            checked: root.checked
                            onToggled: value => root.toggled(value)
                        }
                    }
                }

                Loader {
                    active: root.kind === "action"
                    visible: active
                    Layout.alignment: Qt.AlignVCenter
                    sourceComponent: Component {
                        DialogButton {
                            label: root.buttonLabel
                            danger: true
                            onClicked: root.activated()
                        }
                    }
                }

                StyledText {
                    visible: root.kind === "info"
                    Layout.maximumWidth: 260
                    text: root.infoText
                    color: Palette.Theme.textSecondary
                    font.pixelSize: Palette.Theme.fontSizeSmall
                    elide: Text.ElideRight
                }
            }
        }
    }

    Loader {
        active: !root.compactRow
        anchors.fill: parent
        anchors.leftMargin: Palette.Theme.spacingLarge
        anchors.rightMargin: Palette.Theme.spacingLarge
        anchors.topMargin: root.kind === "slider" ? Palette.Theme.spacingSmall : Palette.Theme.spacingMedium
        anchors.bottomMargin: root.kind === "slider" ? Palette.Theme.spacingSmall : Palette.Theme.spacingMedium
        sourceComponent: Component {
            ColumnLayout {
                spacing: root.kind === "slider" ? 6 : Palette.Theme.spacingSmall

                RowLayout {
                    Layout.fillWidth: true

                    StyledText {
                        Layout.fillWidth: true
                        text: root.title
                    }

                    StyledText {
                        visible: root.kind === "slider"
                        text: root.valueText !== "" ? root.valueText : Math.round(root.value * 100) + "%"
                        color: Palette.Theme.textMuted
                        font.family: Palette.Theme.fontMono
                        font.pixelSize: Palette.Theme.fontSizeSmall
                    }
                }

                Loader {
                    active: root.kind === "slider"
                    visible: active
                    Layout.fillWidth: true
                    sourceComponent: Component {
                        RowLayout {
                            spacing: Palette.Theme.spacingMedium

                            StepButton {
                                icon: "remove"
                                enabled: root.value > 0.001
                                onStep: root.stepped(-1)
                            }

                            Slider {
                                Layout.fillWidth: true
                                trackHeight: 24
                                showValue: false
                                value: root.value
                                onMoved: value => root.moved(value)
                            }

                            StepButton {
                                icon: "add"
                                enabled: root.value < 0.999
                                onStep: root.stepped(1)
                            }
                        }
                    }
                }

                Loader {
                    active: root.kind === "segment"
                    visible: active
                    Layout.fillWidth: true
                    Layout.preferredHeight: 36
                    sourceComponent: Component {
                        Rectangle {
                            id: segTrack
                            radius: height / 2
                            color: Palette.Theme.surfaceContainerHigh

                            readonly property int count: Math.max(1, root.options.length)
                            readonly property real segWidth: (width - 8) / count
                            readonly property int currentIndex: {
                                for (var i = 0; i < root.options.length; i++) {
                                    if (root.options[i].id === root.current)
                                        return i;
                                }
                                return -1;
                            }

                            SlidingMarker {
                                visible: segTrack.currentIndex >= 0
                                y: 4
                                height: parent.height - 8
                                from: 4 + segTrack.segWidth * segTrack.currentIndex
                                to: from + segTrack.segWidth
                            }

                            Row {
                                anchors.fill: parent
                                anchors.margins: 4

                                Repeater {
                                    model: root.options

                                    delegate: Item {
                                        id: seg

                                        required property var modelData
                                        required property int index

                                        readonly property bool selected: segTrack.currentIndex === index

                                        width: segTrack.segWidth
                                        height: parent.height

                                        StateLayer {
                                            radius: height / 2
                                            hovered: segMouse.containsMouse && !seg.selected
                                            pressed: segMouse.pressed
                                        }

                                        StyledText {
                                            anchors.centerIn: parent
                                            text: seg.modelData.label
                                            color: seg.selected ? Palette.Theme.accentText : Palette.Theme.textSecondary
                                            font.pixelSize: Palette.Theme.fontSizeSmall
                                            font.weight: seg.selected ? Font.DemiBold : Font.Normal

                                            Behavior on color {
                                                ColorMotion {}
                                            }
                                        }

                                        MouseArea {
                                            id: segMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.picked(seg.modelData.id)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                Loader {
                    active: root.kind === "swatches"
                    visible: active
                    Layout.preferredHeight: 36
                    sourceComponent: Component {
                        Row {
                            spacing: Palette.Theme.spacingMedium

                            Repeater {
                                model: root.options

                                delegate: Rectangle {
                                    id: swatch
                                    required property string modelData
                                    readonly property bool selected: root.current === modelData
                                    readonly property color tone: modelData === "theme" ? Palette.Theme.themeAccent : Palette.Theme[modelData]

                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 32
                                    height: 32
                                    radius: selected ? Math.min(16, Palette.Theme.radiusSmall) : 16
                                    color: tone
                                    scale: swatchMouse.pressed ? 0.88 : 1

                                    Behavior on radius {
                                        SpringMotion {}
                                    }
                                    Behavior on scale {
                                        SpringMotion {
                                            fast: true
                                            bouncy: true
                                        }
                                    }

                                    StateLayer {
                                        radius: parent.radius
                                        hovered: swatchMouse.containsMouse
                                    }

                                    Icon {
                                        anchors.centerIn: parent
                                        visible: swatch.selected || swatch.modelData === "theme"
                                        text: swatch.selected ? "check" : "palette"
                                        color: Palette.Theme.readableOn(swatch.tone)
                                    }

                                    MouseArea {
                                        id: swatchMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.picked(swatch.modelData)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
