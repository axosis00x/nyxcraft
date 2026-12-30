import Quickshell.Services.Notifications
import QtQuick
import QtQuick.Layouts
import "../../components/material"
import "../../theme" as Palette

Surface {
    id: card
    required property var center
    required property var notification
    property bool compact: false
    readonly property string bodyText: center.scrub(notification.body)
    readonly property var actionTarget: center.liveNotification(notification)
    readonly property bool canDismiss: notification.live
    property bool dismissOnActivate: center.hasDefaultAction(notification)
    property bool expandable: false
    property bool expanded: false
    property int clockTick: 0
    signal activated
    function actionLabel(action) {
        var label = action && action.text ? action.text.trim() : "";
        return /^(activate|default)$/i.test(label) ? "Open" : label;
    }
    function dismissNotification() {
        center.dismissRecord(notification);
    }

    function timeAgo(receivedAt) {
        if (!receivedAt)
            return "";
        var diffSec = Math.max(0, (Date.now() - receivedAt) / 1000);
        if (diffSec < 60)
            return "now";
        if (diffSec < 3600)
            return Math.floor(diffSec / 60) + "m ago";
        if (diffSec < 86400)
            return Math.floor(diffSec / 3600) + "h ago";
        return Math.floor(diffSec / 86400) + "d ago";
    }

    readonly property bool open: !compact || cardHover.hovered
    readonly property bool critical: notification && notification.urgency === NotificationUrgency.Critical

    property int count: 1

    height: implicitHeight
    implicitHeight: content.implicitHeight + 24
    radius: open && compact ? Palette.Theme.radiusLarge : Palette.Theme.radiusMedium
    color: Palette.Theme.surfaceContainer
    tint: critical ? Palette.Theme.errorColor : Palette.Theme.surfaceTint
    tintOpacity: critical ? 0.12 : 0.03
    outlineWidth: critical ? 1 : 0
    outlineColor: Qt.alpha(Palette.Theme.errorColor, 0.5)

    Behavior on height {
        SpringMotion {
            fast: true
        }
    }
    Behavior on radius {
        SpringMotion {}
    }

    Timer {
        interval: 30000
        running: !!(card.notification && card.notification.receivedAt)
        repeat: true
        triggeredOnStart: false
        onTriggered: card.clockTick++
    }

    HoverHandler {
        id: cardHover
    }

    StateLayer {
        radius: card.radius
        hovered: cardHover.hovered
        pressed: cardMouse.pressed
    }

    MouseArea {
        id: cardMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: card.expandable || card.dismissOnActivate ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: {
            var dismiss = card.dismissOnActivate;
            card.activated();
            if (dismiss)
                card.dismissNotification();
        }
    }

    RowLayout {
        id: content
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: 12
            rightMargin: 44
        }
        spacing: 12

        NotificationAvatar {
            Layout.alignment: Qt.AlignTop
            center: card.center
            notification: card.notification
            critical: card.critical
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: 2

            RowLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: 6

                StyledText {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    text: card.notification ? (card.notification.summary || "Notification") : ""
                    font.weight: Font.DemiBold
                    wrapMode: Text.WrapAnywhere
                    maximumLineCount: 3
                    elide: Text.ElideRight
                }

                StyledText {
                    id: timeAgoText
                    visible: text !== ""
                    text: {
                        card.clockTick;
                        return card.notification ? card.timeAgo(card.notification.receivedAt) : "";
                    }
                    color: Palette.Theme.textMuted
                    font.pixelSize: Palette.Theme.fontSizeXs
                }

                Rectangle {
                    visible: card.count > 1
                    implicitWidth: Math.max(22, countText.implicitWidth + (card.expandable ? 30 : 10))
                    implicitHeight: 18
                    radius: height / 2
                    color: Palette.Theme.accentTonal

                    StyledText {
                        id: countText
                        anchors.left: parent.left
                        anchors.leftMargin: 7
                        anchors.verticalCenter: parent.verticalCenter
                        text: card.count
                        color: Palette.Theme.accent
                        font.pixelSize: Palette.Theme.fontSizeXs
                        font.weight: Font.DemiBold
                    }

                    Icon {
                        visible: card.expandable
                        anchors.right: parent.right
                        anchors.rightMargin: 4
                        anchors.verticalCenter: parent.verticalCenter
                        text: card.expanded ? "expand_less" : "expand_more"
                        color: Palette.Theme.accent
                        font.pixelSize: Palette.Theme.iconSizeSmall
                    }
                }
            }

            StyledText {
                text: card.bodyText
                textFormat: Text.PlainText
                Layout.minimumWidth: 0
                color: Palette.Theme.textSecondary
                font.pixelSize: Palette.Theme.fontSizeSmall
                lineHeight: 1.15
                wrapMode: Text.WrapAnywhere
                maximumLineCount: card.open ? 5 : 3
                elide: Text.ElideRight
                visible: text !== ""
                Layout.fillWidth: true
                Layout.rightMargin: 4
            }

            Flow {
                Layout.fillWidth: true
                Layout.topMargin: 6
                spacing: 8
                visible: card.actionTarget && card.actionTarget.actions && card.actionTarget.actions.length > 0
                Repeater {
                    model: card.actionTarget && card.actionTarget.actions ? card.actionTarget.actions : []
                    delegate: Chip {
                        required property var modelData
                        label: card.actionLabel(modelData)
                        chipHeight: 24
                        fontPixelSize: Palette.Theme.fontSizeXs
                        horizontalPadding: 14

                        onClicked: {
                            var c = card;
                            var dismiss = c.canDismiss && c.actionTarget && !c.actionTarget.resident;
                            modelData.invoke();
                            if (dismiss)
                                c.dismissNotification();
                        }
                    }
                }
            }
        }
    }

    IconButton {
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        icon: "close"
        implicitWidth: 26
        implicitHeight: 26
        iconSize: Palette.Theme.iconSizeSmall
        opacity: cardHover.hovered ? 1 : 0
        onClicked: card.dismissNotification()

        Behavior on opacity {
            FadeMotion {}
        }
    }
}
