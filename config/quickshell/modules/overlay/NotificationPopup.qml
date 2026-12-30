import Quickshell.Services.Notifications
import QtQuick
import QtQuick.Layouts
import "../../components/material"
import "../notification"
import "../../theme" as Palette

Item {
    id: root

    property var center: null

    readonly property var notification: center ? center.toastNotification : null
    readonly property bool wanted: center !== null && center.toastVisible && notification !== null
    readonly property bool critical: notification !== null && notification.urgency === NotificationUrgency.Critical
    readonly property bool open: hover.hovered
    readonly property var actions: notification ? Array.prototype.filter.call(notification.actions, a => a.identifier !== "default") : []

    implicitWidth: 360
    implicitHeight: content.implicitHeight + 28

    enabled: wanted
    visible: opacity > 0.01

    function hide() {
        if (center)
            center.hideToast();
    }

    function invokeAction(action) {
        var current = root.notification;
        if (!current || !action)
            return;
        var dismiss = !current.resident;
        root.hide();
        action.invoke();
        if (dismiss && current && current.tracked)
            current.dismiss();
    }

    HoverHandler {
        id: hover
        onHoveredChanged: if (root.center)
            root.center.holdToast(hovered)
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            var list = root.notification ? root.notification.actions : [];
            for (var i = 0; i < list.length; i++) {
                if (list[i].identifier === "default") {
                    root.invokeAction(list[i]);
                    break;
                }
            }
            root.hide();
        }
    }

    ColumnLayout {
        id: content
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 14
        anchors.leftMargin: 16
        anchors.rightMargin: 12
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            NotificationAvatar {
                Layout.alignment: Qt.AlignTop
                center: root.center
                notification: root.notification
                critical: root.critical
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                Layout.alignment: Qt.AlignVCenter
                spacing: 2

                RowLayout {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    spacing: 6

                    StyledText {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        text: root.notification ? (root.notification.summary || "Notification") : ""
                        font.weight: Font.DemiBold
                        wrapMode: Text.WrapAnywhere
                        maximumLineCount: 3
                        elide: Text.ElideRight
                    }
                }

                StyledText {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    visible: text !== ""
                    text: root.center && root.notification ? root.center.scrub(root.notification.body) : ""
                    textFormat: Text.PlainText
                    color: Palette.Theme.textSecondary
                    font.pixelSize: Palette.Theme.fontSizeSmall
                    wrapMode: Text.WrapAnywhere
                    maximumLineCount: root.open ? 4 : 2
                    elide: Text.ElideRight
                }
            }

            IconButton {
                Layout.alignment: Qt.AlignVCenter
                icon: "close"
                implicitWidth: 24
                implicitHeight: 24
                iconSize: Palette.Theme.iconSizeSmall
                opacity: root.open ? 1 : 0
                onClicked: {
                    if (root.notification)
                        root.notification.dismiss();
                    root.hide();
                }

                Behavior on opacity {
                    FadeMotion {}
                }
            }
        }

        Flow {
            Layout.fillWidth: true
            Layout.leftMargin: 60
            visible: root.open && root.actions.length > 0
            spacing: 6

            Repeater {
                model: root.open ? root.actions : []

                Chip {
                    required property var modelData
                    label: modelData.text
                    chipHeight: 24
                    fontPixelSize: Palette.Theme.fontSizeXs
                    horizontalPadding: 12
                    onClicked: {
                        var action = modelData;
                        root.invokeAction(action);
                    }
                }
            }
        }
    }
}
