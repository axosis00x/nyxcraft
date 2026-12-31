import QtQuick
import QtQuick.Layouts
import "../../components/material"
import "../../theme" as Palette

// Asks for the password of service.authNetwork, below its row.
Item {
    id: root

    required property var service

    readonly property bool failed: service.authError !== ""
    property bool reveal: false

    implicitHeight: form.implicitHeight + 12

    function focusInput() {
        input.forceActiveFocus();
        input.selectAll();
    }

    Component.onCompleted: focusInput()
    onFailedChanged: if (failed)
        focusInput()

    ColumnLayout {
        id: form
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 38
                radius: Palette.Theme.radiusSmall
                color: Palette.Theme.surfaceContainerHighest
                border.width: 2
                border.color: root.failed ? Palette.Theme.errorColor : (input.activeFocus ? Palette.Theme.accent : "transparent")

                Behavior on border.color {
                    ColorMotion {}
                }

                TextInput {
                    id: input
                    anchors.left: parent.left
                    anchors.right: eye.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: 12
                    verticalAlignment: TextInput.AlignVCenter
                    echoMode: root.reveal ? TextInput.Normal : TextInput.Password
                    color: Palette.Theme.textPrimary
                    selectionColor: Palette.Theme.accent
                    selectedTextColor: Palette.Theme.accentText
                    font.family: Palette.Theme.fontSans
                    font.pixelSize: Palette.Theme.fontSizeBody
                    selectByMouse: true
                    readOnly: root.service.authBusy
                    clip: true
                    Keys.onEscapePressed: root.service.cancelAuth()
                    onAccepted: root.service.submitPassword(text)

                    StyledText {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        visible: input.text === ""
                        text: "Password"
                        color: Palette.Theme.textMuted
                    }
                }

                IconButton {
                    id: eye
                    anchors.right: parent.right
                    anchors.rightMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    implicitWidth: 30
                    implicitHeight: 30
                    iconSize: Palette.Theme.iconSizeSmall
                    icon: root.reveal ? "visibility_off" : "visibility"
                    onClicked: root.reveal = !root.reveal
                }
            }

            DialogButton {
                label: "Connect"
                active: true
                enabled: !root.service.authBusy && root.service.validPassword(input.text)
                onClicked: root.service.submitPassword(input.text)
            }
        }

        StyledText {
            Layout.fillWidth: true
            Layout.leftMargin: 4
            text: root.service.authBusy ? "Connecting…" : (root.failed ? root.service.authError : root.service.passwordHint)
            color: root.failed ? Palette.Theme.errorColor : Palette.Theme.textMuted
            font.pixelSize: Palette.Theme.fontSizeXs
            wrapMode: Text.WordWrap
        }
    }
}
