import Quickshell
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import "../../components/material"
import "../../theme" as Palette

// The menu of a tray icon, in the shell's own style. It opens below the icon,
// or beside it on the vertical bar. Submenus open in place.
PopupWindow {
    id: root

    property bool vertical: false
    property Item icon: null
    property string title: ""
    property var menu: null
    property bool shown: false

    // An opener per submenu gone into, outermost first. The parents have to stay
    // open too: closing one also drops the entries inside it.
    property var trail: []
    readonly property QsMenuOpener level: trail.length > 0 ? trail[trail.length - 1] : rootLevel
    readonly property bool inside: trail.length > 0

    readonly property real shadowRoom: 12
    // From the icon to the card: past the bar's edge, plus a small gap.
    readonly property real reach: vertical ? 18 : 12
    readonly property real cardPadding: 6
    readonly property real rowRadius: Math.max(0, card.radius - cardPadding)
    readonly property var entries: level.children ? level.children.values : []
    // Keeps the labels in line when only some rows have an icon or a check.
    readonly property bool leading: entries.some(e => !e.isSeparator && (e.icon !== "" || e.checkState !== Qt.Unchecked || e.buttonType !== QsMenuButtonType.None))

    // A click on the icon first dismisses the menu, then reaches the icon.
    property Item dismissedIcon: null

    function toggle(item, trayItem) {
        if (dismissedIcon === item || (shown && icon === item)) {
            dismissedIcon = null;
            close();
            return;
        }
        leave(trail.length);
        icon = item;
        title = trayItem.title || trayItem.tooltipTitle || trayItem.id;
        menu = trayItem.menu;
        shown = true;
    }

    function close() {
        shown = false;
    }

    function pick(entry) {
        if (entry.hasChildren) {
            trail = trail.concat([submenu.createObject(root, {
                    menu: entry
                })]);
            scroll.scrollTo(0, false);
        } else {
            entry.triggered();
            close();
        }
    }

    function leave(levels) {
        var left = trail.slice(trail.length - levels);
        trail = trail.slice(0, trail.length - levels);
        left.reverse().forEach(opener => opener.destroy());
        scroll.scrollTo(0, false);
    }

    // The app quit while its menu was open.
    onIconChanged: {
        if (!icon)
            close();
    }

    // Read the menu afresh every time: Quickshell forgets that an entry is a
    // checkbox when the app only reports its new state.
    onVisibleChanged: {
        if (!visible) {
            leave(trail.length);
            menu = null;
        }
    }

    visible: icon !== null && (shown || body.opacity > 0.01)
    color: "transparent"
    mask: Region {
        item: body
    }

    anchor.item: icon
    anchor.edges: vertical ? Edges.Right : Edges.Bottom
    anchor.gravity: vertical ? Edges.Right : Edges.Bottom
    anchor.adjustment: PopupAdjustment.Slide

    implicitWidth: body.width + (vertical ? reach : shadowRoom) + shadowRoom
    implicitHeight: body.height + (vertical ? shadowRoom : reach) + shadowRoom

    QsMenuOpener {
        id: rootLevel
        menu: root.menu
    }

    Component {
        id: submenu
        QsMenuOpener {}
    }

    HyprlandFocusGrab {
        windows: [root]
        active: root.shown
        onCleared: {
            root.dismissedIcon = root.icon;
            dismissTimer.restart();
            root.close();
        }
    }

    Timer {
        id: dismissTimer
        interval: 200
        onTriggered: root.dismissedIcon = null
    }

    Item {
        id: body
        x: root.vertical ? root.reach : root.shadowRoom
        y: root.vertical ? root.shadowRoom : root.reach
        width: Math.max(180, Math.min(320, list.implicitWidth + root.cardPadding * 2))
        height: scroll.height + root.cardPadding * 2

        focus: true
        Keys.onEscapePressed: root.inside ? root.leave(1) : root.close()

        opacity: root.shown && root.entries.length > 0 ? 1 : 0
        scale: root.shown ? 1 : 0.94
        transformOrigin: root.vertical ? Item.Left : Item.Top
        Behavior on opacity {
            FadeMotion {}
        }
        Behavior on scale {
            SpringMotion {
                fast: true
            }
        }

        Surface {
            id: card
            anchors.fill: parent
            radius: Palette.Theme.radiusMedium
            color: Palette.Theme.surfaceSolid
            outlineWidth: 1
            layer.enabled: true
            layer.effect: Shadow {}
        }

        ScrollArea {
            id: scroll
            x: root.cardPadding
            y: root.cardPadding
            width: parent.width - root.cardPadding * 2
            height: Math.min(contentHeight, (root.screen ? root.screen.height : 768) * 0.7)
            contentHeight: list.implicitHeight

            ColumnLayout {
                id: list
                width: scroll.width
                spacing: 0

                TrayMenuRow {
                    text: root.inside && root.level.menu ? root.level.menu.text || "" : root.title
                    glyph: root.inside ? "arrow_back" : ""
                    heading: true
                    radius: root.rowRadius
                    onClicked: root.leave(1)
                }

                Repeater {
                    model: root.level.children

                    delegate: TrayMenuRow {
                        required property var modelData
                        required property int index

                        text: modelData.text
                        source: modelData.icon
                        separator: modelData.isSeparator
                        // Some apps send separators next to each other.
                        visible: !separator || (index > 0 && index < root.entries.length - 1 && !root.entries[index - 1].isSeparator)
                        enabled: modelData.enabled && !separator
                        buttonType: modelData.buttonType
                        checked: modelData.checkState !== Qt.Unchecked
                        submenu: modelData.hasChildren
                        leading: root.leading
                        radius: root.rowRadius
                        onClicked: root.pick(modelData)
                    }
                }
            }
        }
    }
}
