pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import "../../components/material"
import "../../theme" as Palette

// All workspaces at a glance. Windows can be dragged from one to another.
PanelWindow {
    id: root

    required property var service

    readonly property bool active: service ? service.active : false
    readonly property int selected: service ? service.selected : 0
    readonly property int currentId: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1
    readonly property var specials: Hyprland.workspaces.values.filter(w => w.id < 0)

    // The part of the desktop this screen shows, in Hyprland's coordinates.
    readonly property var monitor: Hyprland.monitorFor(screen)
    readonly property rect screenArea: monitor ? Qt.rect(monitor.x, monitor.y, width, height) : Qt.rect(0, 0, width, height)

    readonly property real gap: 18
    readonly property real cardWidth: Math.max(150, Math.min(300, Math.floor((width - 120 - 4 * gap) / 5)))
    readonly property real cardHeight: Math.round(cardWidth * height / Math.max(1, width))

    // Until the mouse really moves, the card that happens to be under it must
    // not take the selection from the keyboard.
    property bool pointerMoved: false
    // No gliding while the first positions arrive.
    property bool settled: false

    // The WindowTile being dragged, and the card it would land on.
    property var dragged: null
    property var dropCard: null

    function cards() {
        var out = [];
        for (var i = 0; i < numbered.count; i++)
            out.push(numbered.itemAt(i));
        for (var j = 0; j < special.count; j++)
            out.push(special.itemAt(j));
        return out;
    }

    function cardAt(point) {
        return cards().find(c => c && c.contains(c.mapFromItem(null, point.x, point.y))) || null;
    }

    function lift(tile, pressed, inside) {
        landing.stop();
        dragged = tile;
        ghost.address = tile.modelData.address;
        ghost.width = tile.width;
        ghost.height = tile.height;
        ghost.grab = inside;
        ghost.x = pressed.x - inside.x;
        ghost.y = pressed.y - inside.y;
        ghost.scale = 1.08;
        ghost.opacity = 1;
        ghostPicture.sourceItem = tile.preview;
        ghostPicture.scheduleUpdate();
        dropCard = tile.card;
    }

    function carry(point) {
        if (!dragged)
            return;
        ghost.x = point.x - ghost.grab.x;
        ghost.y = point.y - ghost.grab.y;
        dropCard = cardAt(point);
        // The ring marks where the window would land.
        if (dropCard && dropCard.index !== undefined)
            service.selectIndex(dropCard.index);
    }

    function drop() {
        if (!dragged)
            return;
        var moves = dropCard !== null && dropCard !== dragged.card;
        // Either into the new card, or back to where it came from.
        var goal = moves ? dropCard.mapToItem(null, (dropCard.width - ghost.width) / 2, (dropCard.height - ghost.height) / 2) : dragged.mapToItem(null, 0, 0);
        if (moves) {
            service.moveWindow(ghost.address, dropCard.destination);
            refresh.restart();
        }
        landing.toX = goal.x;
        landing.toY = goal.y;
        landing.start();
        dragged = null;
        dropCard = null;
    }

    onActiveChanged: {
        if (active) {
            pointerMoved = false;
            pointer.first = null;
            settled = false;
            Hyprland.refreshToplevels();
            settle.restart();
        } else {
            dragged = null;
            dropCard = null;
            ghost.opacity = 0;
        }
    }

    // Hyprland needs a moment to lay the windows out again after a move.
    Timer {
        id: refresh
        interval: 120
        onTriggered: Hyprland.refreshToplevels()
    }

    Timer {
        id: settle
        interval: 250
        onTriggered: root.settled = true
    }

    screen: {
        var name = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        return Quickshell.screens.find(s => s.name === name) || Quickshell.screens[0];
    }
    visible: active || stage.opacity > 0.01
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: active ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "quickshell:workspaces"

    anchors {
        top: true
        left: true
        right: true
        bottom: true
    }

    IpcHandler {
        target: "workspaces"
        function next(): void {
            root.service.step(1);
        }
        function prev(): void {
            root.service.step(-1);
        }
        function activate(): void {
            root.service.confirm();
        }
        function cancel(): void {
            root.service.cancel();
        }
    }

    Item {
        id: stage
        anchors.fill: parent
        focus: root.active
        opacity: root.active ? 1 : 0

        Behavior on opacity {
            FadeMotion {}
        }

        Keys.onLeftPressed: root.service.step(-1)
        Keys.onRightPressed: root.service.step(1)
        Keys.onUpPressed: root.service.step(-5)
        Keys.onDownPressed: root.service.step(5)
        Keys.onTabPressed: root.service.step(1)
        Keys.onBacktabPressed: root.service.step(-1)
        Keys.onReturnPressed: root.service.confirm()
        Keys.onEnterPressed: root.service.confirm()
        Keys.onEscapePressed: root.service.cancel()
        Keys.onPressed: event => {
            if (event.key < Qt.Key_0 || event.key > Qt.Key_9)
                return;
            root.service.selectIndex(event.key === Qt.Key_0 ? 9 : event.key - Qt.Key_1);
            root.service.confirm();
            event.accepted = true;
        }

        HoverHandler {
            id: pointer
            property var first: null
            onPointChanged: {
                if (!hovered || root.pointerMoved)
                    return;
                var at = point.scenePosition;
                if (!first)
                    first = at;
                else if (Math.abs(at.x - first.x) + Math.abs(at.y - first.y) > 4)
                    root.pointerMoved = true;
            }
        }

        Rectangle {
            anchors.fill: parent
            color: Palette.Theme.surfaceSolid
            opacity: 0.96
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.service.cancel()
        }

        Column {
            anchors.centerIn: parent
            spacing: root.gap * 1.5
            scale: root.active ? 1 : 0.96

            Behavior on scale {
                SpringMotion {}
            }

            Grid {
                id: grid
                columns: 5
                spacing: root.gap

                // One ring that glides between the cards. It hangs from the
                // first card, because a grid would give it a cell of its own.
                Rectangle {
                    parent: numbered.count > 0 ? numbered.itemAt(0) : null
                    x: (root.selected % 5) * (root.cardWidth + root.gap) - 4
                    y: Math.floor(root.selected / 5) * (root.cardHeight + root.gap) - 4
                    z: -1
                    width: root.cardWidth + 8
                    height: root.cardHeight + 8
                    radius: Palette.Theme.radiusMedium + 4
                    color: "transparent"
                    border.width: 2
                    border.color: Palette.Theme.accent

                    Behavior on x {
                        enabled: root.settled
                        SpringMotion {}
                    }
                    Behavior on y {
                        enabled: root.settled
                        SpringMotion {}
                    }
                }

                Repeater {
                    id: numbered
                    model: 10

                    WorkspaceCard {
                        required property int index

                        board: root
                        destination: index + 1
                        label: String(index + 1)
                        workspace: root.service.workspaceFor(index + 1)
                        current: index + 1 === root.currentId
                        onChosen: root.service.selectIndex(index)
                        onActivated: {
                            root.service.selectIndex(index);
                            root.service.confirm();
                        }
                    }
                }
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: root.specials.length > 0
                spacing: root.gap

                Repeater {
                    id: special
                    model: root.specials

                    WorkspaceCard {
                        required property var modelData
                        readonly property string title: modelData.name.replace(/^special:/, "")

                        board: root
                        destination: modelData.name
                        label: title
                        workspace: modelData
                        onActivated: {
                            root.service.cancel();
                            root.service.toggleSpecial(title);
                        }
                    }
                }
            }
        }

        // What the mouse carries: above every card, so nothing covers it.
        Item {
            id: ghost
            property string address: ""
            property point grab: Qt.point(0, 0)

            opacity: 0
            visible: opacity > 0.01
            transformOrigin: Item.Center

            Behavior on scale {
                SpringMotion {
                    fast: true
                }
            }

            ShaderEffectSource {
                id: ghostPicture
                anchors.fill: parent
                live: false
            }

            layer.enabled: visible
            layer.effect: Shadow {}
        }

        ParallelAnimation {
            id: landing
            property real toX: 0
            property real toY: 0

            SpringMotion {
                target: ghost
                property: "x"
                to: landing.toX
            }
            SpringMotion {
                target: ghost
                property: "y"
                to: landing.toY
            }
            SpringMotion {
                target: ghost
                property: "scale"
                to: 0.9
            }
            SequentialAnimation {
                PauseAnimation {
                    duration: Palette.Theme.effectDefault
                }
                FadeMotion {
                    target: ghost
                    property: "opacity"
                    to: 0
                }
            }
        }
    }
}
