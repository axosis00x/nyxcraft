import Quickshell.Widgets
import QtQuick
import "../../components/material"
import "../../theme" as Palette

// Picture of a notification with the app's icon in the corner. Without a
// picture the app's icon takes its place, and without either a symbol.
ClippingRectangle {
    id: root

    property var center: null
    property var notification: null
    property bool critical: false

    readonly property bool hasPicture: picture.status === Image.Ready
    readonly property bool hasIcon: appIcon.status === Image.Ready
    readonly property color hue: critical ? Palette.Theme.errorColor : Palette.Theme.hueFor(notification ? notification.appName : "")

    implicitWidth: 48
    implicitHeight: 48
    radius: Palette.Theme.radiusSmall
    color: "transparent"

    Rectangle {
        anchors.fill: parent
        visible: !root.hasPicture && !root.hasIcon
        radius: root.radius
        color: Qt.tint(Palette.Theme.surfaceContainerHigh, Qt.alpha(root.hue, Palette.Theme.stateSelected))
        border.width: 1
        border.color: Palette.Theme.outlineSoft

        Icon {
            anchors.centerIn: parent
            text: root.critical ? "priority_high" : "notifications"
            color: root.hue
        }
    }

    NotificationPicture {
        id: picture
        anchors.fill: parent
        source: root.center ? root.center.notificationImage(root.notification) : ""
        opacity: root.hasPicture ? 1 : 0

        Behavior on opacity {
            FadeMotion {
                fast: false
            }
        }
    }

    Image {
        id: appIcon
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        width: root.hasPicture ? 22 : parent.width
        height: width
        source: root.center ? root.center.notificationSourceIcon(root.notification) : ""
        fillMode: Image.PreserveAspectFit
        sourceSize: Qt.size(96, 96)
        mipmap: true
        asynchronous: true
        visible: root.hasIcon
    }
}
