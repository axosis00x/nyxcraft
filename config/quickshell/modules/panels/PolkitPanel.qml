import Quickshell
import Quickshell.Services.Polkit
import QtQuick
import QtQuick.Layouts
import "../../components/material"
import "../../theme" as Palette

PopupPanel {
    id: root

    readonly property var flow: agent.flow

    property bool busy: false

    property bool wrong: false

    implicitWidth: Math.min(maxWidth - 24, 380)
    implicitHeight: content.implicitHeight + 40

    PolkitAgent {
        id: agent
    }

    Connections {
        target: agent
        function onIsActiveChanged() {
            if (agent.isActive)
                root.open();
            else
                root.close();
        }
    }

    Connections {
        target: root.flow
        ignoreUnknownSignals: true
        function onIsResponseRequiredChanged() {
            if (root.flow.isResponseRequired) {
                root.busy = false;
                field.text = "";
                field.forceActiveFocus();
            }
        }
        function onAuthenticationFailed() {
            root.busy = false;
            root.wrong = true;
            field.text = "";
            shake.restart();
        }
    }

    onAboutToOpen: {
        busy = false;
        wrong = false;
        field.text = "";
    }
    onOpened: field.forceActiveFocus()
    onAboutToClose: if (agent.isActive && flow && !flow.isCompleted)
        flow.cancelAuthenticationRequest()
    onVisibleChanged: if (!visible)
        field.text = ""

    function submit() {
        if (!flow || busy || !flow.isResponseRequired)
            return;
        busy = true;
        wrong = false;
        flow.submit(field.text);
    }

    Keys.onEscapePressed: root.close()

    SequentialAnimation {
        id: shake
        loops: 1
        NumberAnimation {
            target: content
            property: "anchors.horizontalCenterOffset"
            to: -10
            duration: 50
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: content
            property: "anchors.horizontalCenterOffset"
            to: 8
            duration: 70
            easing.type: Easing.InOutCubic
        }
        NumberAnimation {
            target: content
            property: "anchors.horizontalCenterOffset"
            to: -5
            duration: 60
            easing.type: Easing.InOutCubic
        }
        NumberAnimation {
            target: content
            property: "anchors.horizontalCenterOffset"
            to: 0
            duration: 60
            easing.type: Easing.OutCubic
        }
    }

    ColumnLayout {
        id: content
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: 20
        width: parent.width - 40
        spacing: 0

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 52
            Layout.preferredHeight: 52
            radius: Palette.Theme.radiusSmall
            color: root.wrong ? Qt.alpha(Palette.Theme.errorColor, 0.18) : Palette.Theme.accentTonal

            Behavior on color {
                ColorMotion {}
            }

            Icon {
                anchors.centerIn: parent
                text: root.wrong ? "lock_reset" : "shield_lock"
                color: root.wrong ? Palette.Theme.errorColor : Palette.Theme.accent
                font.pixelSize: Palette.Theme.iconSizeLarge + 4
            }
        }

        StyledText {
            Layout.fillWidth: true
            Layout.topMargin: 14
            horizontalAlignment: Text.AlignHCenter
            text: "Authentication required"
            font.pixelSize: Palette.Theme.fontSizeHeadline
            font.weight: Font.DemiBold
        }

        StyledText {
            Layout.fillWidth: true
            Layout.topMargin: 4
            horizontalAlignment: Text.AlignHCenter
            text: root.flow ? root.flow.message : ""
            color: Palette.Theme.textSecondary
            font.pixelSize: Palette.Theme.fontSizeSmall
            lineHeight: 1.15
            wrapMode: Text.WordWrap
            maximumLineCount: 4
            elide: Text.ElideRight
            visible: text !== ""
        }

        Row {
            id: identityRow

            readonly property var identities: root.flow ? root.flow.identities : []
            readonly property var current: root.flow ? root.flow.selectedIdentity : null
            readonly property bool switchable: identities.length > 1 && !root.busy

            function label(identity) {
                if (!identity)
                    return "";
                return identity.displayName || identity.string || String(identity);
            }

            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 10
            visible: current !== null && current !== undefined
            spacing: 4

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: "Signing in as"
                color: Palette.Theme.textMuted
                font.pixelSize: Palette.Theme.fontSizeXs
            }

            StyledText {
                anchors.verticalCenter: parent.verticalCenter
                text: identityRow.label(identityRow.current) + (identityRow.switchable ? "  ▾" : "")
                color: identityMouse.containsMouse && identityRow.switchable ? Palette.Theme.accent : Palette.Theme.textPrimary
                font.pixelSize: Palette.Theme.fontSizeXs
                font.weight: Font.DemiBold

                MouseArea {
                    id: identityMouse
                    anchors.fill: parent
                    anchors.margins: -4
                    hoverEnabled: true
                    enabled: identityRow.switchable
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        var list = identityRow.identities;
                        var i = list.indexOf(identityRow.current);
                        root.flow.selectedIdentity = list[(i + 1) % list.length];
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.topMargin: 16
            implicitHeight: 38
            radius: Palette.Theme.radiusSmall
            color: Palette.Theme.surfaceContainerHigh
            border.width: field.activeFocus || root.wrong ? 2 : 1
            border.color: root.wrong ? Palette.Theme.errorColor : (field.activeFocus ? Palette.Theme.accent : Palette.Theme.outlineSoft)

            Behavior on border.color {
                ColorMotion {}
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 6
                spacing: 10

                Icon {
                    text: "key"
                    color: field.activeFocus ? Palette.Theme.accent : Palette.Theme.textMuted
                    font.pixelSize: Palette.Theme.iconSizeSmall

                    Behavior on color {
                        ColorMotion {}
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    TextInput {
                        id: field
                        anchors.fill: parent
                        verticalAlignment: TextInput.AlignVCenter
                        color: Palette.Theme.textPrimary
                        selectionColor: Palette.Theme.accentTonal
                        selectedTextColor: Palette.Theme.textPrimary
                        font.family: Palette.Theme.fontSans
                        font.pixelSize: Palette.Theme.fontSizeBody
                        echoMode: root.flow && root.flow.responseVisible || reveal.on ? TextInput.Normal : TextInput.Password
                        passwordCharacter: "•"
                        enabled: !root.busy
                        clip: true
                        onTextEdited: root.wrong = false
                        Keys.onReturnPressed: root.submit()
                        Keys.onEnterPressed: root.submit()
                        Keys.onEscapePressed: root.close()
                    }

                    StyledText {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: field.text === ""
                        text: {
                            var prompt = root.flow ? root.flow.inputPrompt.trim() : "";
                            prompt = prompt.replace(/:$/, "");
                            return prompt === "" ? "Password" : prompt;
                        }
                        color: Palette.Theme.textMuted
                    }
                }

                IconButton {
                    id: reveal
                    property bool on: false
                    visible: !(root.flow && root.flow.responseVisible)
                    icon: on ? "visibility_off" : "visibility"
                    implicitWidth: 28
                    implicitHeight: 28
                    stateRadius: Palette.Theme.radiusXs
                    iconSize: Palette.Theme.iconSizeSmall
                    onClicked: {
                        on = !on;
                        field.forceActiveFocus();
                    }
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            Layout.topMargin: 8
            Layout.leftMargin: 4
            readonly property string note: root.flow ? root.flow.supplementaryMessage : ""
            visible: text !== ""
            text: root.wrong ? "Wrong password, try again" : note
            color: root.wrong || (root.flow && root.flow.supplementaryIsError) ? Palette.Theme.errorColor : Palette.Theme.textSecondary
            font.pixelSize: Palette.Theme.fontSizeXs
            wrapMode: Text.WordWrap
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 12
            spacing: 10

            DialogButton {
                Layout.fillWidth: true
                label: "Cancel"
                onClicked: root.close()
            }

            DialogButton {
                Layout.fillWidth: true
                label: root.busy ? "Checking…" : "Authenticate"
                active: true
                enabled: !root.busy && field.text !== ""
                onClicked: root.submit()
            }
        }

        StyledText {
            Layout.fillWidth: true
            Layout.topMargin: 12
            horizontalAlignment: Text.AlignHCenter
            text: root.flow ? root.flow.actionId : ""
            color: Palette.Theme.textMuted
            opacity: 0.8
            font.family: Palette.Theme.fontMono
            font.pixelSize: Palette.Theme.fontSizeXs - 1
            elide: Text.ElideMiddle
        }
    }
}
