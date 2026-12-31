import Quickshell
import Quickshell.Widgets
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import "../../components/material"
import "../../services"
import "../../theme" as Palette

// One line of a TrayMenu: an entry, a separator or the heading.
Item {
    id: root

    property string text: ""
    property string source: ""
    property string glyph: ""
    property int buttonType: QsMenuButtonType.None
    property bool checked: false
    property bool submenu: false
    property bool separator: false
    property bool heading: false
    property bool leading: false
    property real radius: 0

    readonly property bool clickable: enabled && !separator && (!heading || glyph !== "")
    // Checked without a type: see TrayMenu's onVisibleChanged.
    readonly property bool checkable: checked || buttonType !== QsMenuButtonType.None

    // A theme icon comes as image://icon/NAME, which shows a placeholder when Qt
    // doesn't have it. Pixmaps and icons from the app's own folder pass through.
    readonly property string iconName: source.startsWith("image://icon/") && source.indexOf("?") === -1 ? source.slice(13) : ""
    readonly property bool symbolic: iconName.endsWith("-symbolic")
    readonly property string iconSource: iconName !== "" ? Icons.path(iconName) : source

    signal clicked

    Layout.fillWidth: true
    implicitWidth: separator ? 0 : Math.ceil(row.implicitWidth) + 20
    implicitHeight: separator ? 9 : 30

    Divider {
        anchors.verticalCenter: parent.verticalCenter
        visible: root.separator
    }

    StateLayer {
        radius: root.radius
        hovered: mouse.containsMouse
        pressed: mouse.pressed
    }

    RowLayout {
        id: row
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        visible: !root.separator
        opacity: root.enabled ? 1 : 0.45
        spacing: 10

        Item {
            visible: root.leading || root.glyph !== ""
            implicitWidth: 16
            implicitHeight: 16

            Icon {
                anchors.centerIn: parent
                visible: text !== ""
                text: {
                    if (root.glyph !== "")
                        return root.glyph;
                    if (!root.checkable)
                        return "";
                    if (root.buttonType === QsMenuButtonType.RadioButton)
                        return root.checked ? "radio_button_checked" : "radio_button_unchecked";
                    return root.checked ? "check_box" : "check_box_outline_blank";
                }
                color: root.checked ? Palette.Theme.accent : Palette.Theme.textSecondary
                font.pixelSize: Palette.Theme.iconSizeSmall
            }

            IconImage {
                id: image
                anchors.fill: parent
                visible: root.iconSource !== "" && !root.checkable && !root.symbolic
                source: root.iconSource
                mipmap: true
                layer.enabled: root.symbolic
            }

            // Symbolic icons are only a shape, filled with the text color.
            Rectangle {
                anchors.fill: parent
                visible: root.symbolic && root.iconSource !== "" && !root.checkable
                color: Palette.Theme.textSecondary
                layer.enabled: visible
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: image
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            text: root.text
            textFormat: Text.PlainText
            color: root.heading ? Palette.Theme.textMuted : Palette.Theme.textPrimary
            font.pixelSize: root.heading ? Palette.Theme.fontSizeXs : Palette.Theme.fontSizeSmall
            font.weight: root.heading ? Font.DemiBold : Font.Medium
            elide: Text.ElideRight
            maximumLineCount: 1
        }

        Icon {
            visible: root.submenu
            text: "chevron_right"
            color: Palette.Theme.textMuted
            font.pixelSize: Palette.Theme.iconSizeSmall
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: root.clickable
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
