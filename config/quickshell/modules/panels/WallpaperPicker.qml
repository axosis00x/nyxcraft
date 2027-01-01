pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import "../../components/material"
import "../../theme" as Palette

PopupPanel {
    id: root

    required property var themeService

    readonly property var wallpapers: themeService.wallpapers
    readonly property string currentWallpaper: themeService.currentWallpaper

    readonly property real openWidth: 264
    readonly property real foldedWidth: 62
    readonly property real cardHeight: 148
    readonly property real gap: 8

    property int focusIndex: 0
    // The card in the middle; between two whole numbers while it moves.
    property real pos: focusIndex
    property bool gliding: false
    property bool cyclePending: false

    implicitWidth: Math.min(maxWidth - 32, 800)
    implicitHeight: cardHeight + Palette.Theme.spacingMedium * 2

    Behavior on pos {
        enabled: root.gliding
        GlideMotion {
            epsilon: 0.001
        }
    }

    onOpened: {
        gliding = false;
        centerOnCurrent();
        gliding = true;
        themeService.refreshWallpaper();
        themeService.readWallpapers();
        forceActiveFocus();
    }
    onCurrentWallpaperChanged: if (visible)
        centerOnCurrent()
    onWallpapersChanged: centerOnCurrent()

    IpcHandler {
        target: "wallpicker"
        function toggle(): void {
            root.toggle();
        }
        function open(): void {
            root.open();
        }
        function close(): void {
            root.close();
        }
        function cycle(): void {
            root.cyclePending = true;
            root.themeService.readWallpapers();
        }
    }

    Connections {
        target: root.themeService
        function onWallpapersListed() {
            if (!root.cyclePending)
                return;
            root.cyclePending = false;
            root.chooseRandomWallpaper();
        }
    }

    property var shuffleBag: []

    function chooseRandomWallpaper() {
        if (wallpapers.length === 0)
            return;
        var bag = shuffleBag.filter(path => wallpapers.indexOf(path) !== -1 && path !== currentWallpaper);
        if (bag.length === 0) {
            bag = wallpapers.filter(path => path !== currentWallpaper);
            if (bag.length === 0)
                bag = wallpapers.slice();
            for (var i = bag.length - 1; i > 0; i--) {
                var j = Math.floor(Math.random() * (i + 1));
                var t = bag[i];
                bag[i] = bag[j];
                bag[j] = t;
            }
        }
        var next = bag.pop();
        shuffleBag = bag;
        themeService.setWallpaper(next);
    }

    function move(delta) {
        focusIndex = Math.max(0, Math.min(wallpapers.length - 1, focusIndex + delta));
    }

    function centerOnCurrent() {
        focusIndex = Math.max(0, wallpapers.indexOf(currentWallpaper));
    }

    function activate() {
        if (focusIndex < wallpapers.length)
            themeService.setWallpaper(wallpapers[focusIndex]);
    }

    Keys.onPressed: event => {
        event.accepted = true;
        switch (event.key) {
        case Qt.Key_Left:
        case Qt.Key_Up:
            root.move(-1);
            break;
        case Qt.Key_Right:
        case Qt.Key_Down:
            root.move(1);
            break;
        case Qt.Key_Home:
            root.move(-root.wallpapers.length);
            break;
        case Qt.Key_End:
            root.move(root.wallpapers.length);
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            root.activate();
            root.close();
            break;
        case Qt.Key_Escape:
            root.close();
            break;
        default:
            event.accepted = false;
        }
    }

    Item {
        id: strip
        anchors.top: parent.top
        anchors.topMargin: Palette.Theme.spacingMedium
        width: parent.width
        height: root.cardHeight
        // Smooths the slanted sides of the cards.
        layer.enabled: true
        layer.samples: 8

        Repeater {
            model: root.wallpapers

            delegate: Loader {
                id: slot

                required property int index
                required property string modelData

                readonly property real offset: index - root.pos
                readonly property real distance: Math.abs(offset)
                readonly property real middle: {
                    var first = (root.openWidth + root.foldedWidth) / 2 + root.gap;
                    var far = distance <= 1 ? distance * first : first + (distance - 1) * (root.foldedWidth + root.gap);
                    return strip.width / 2 + (offset < 0 ? -far : far);
                }

                active: root.visible && distance < 7
                width: root.openWidth + (root.foldedWidth - root.openWidth) * Math.min(1, distance)
                height: strip.height
                x: middle - width / 2
                // Cards fade out before they reach the edge of the panel.
                opacity: Math.max(0, Math.min(1, (Math.min(x, strip.width - x - width) - 4) / 90))
                visible: opacity > 0

                sourceComponent: WallpaperCard {
                    preview: root.themeService.previewOf(slot.modelData)
                    selected: slot.index === root.focusIndex
                    active: slot.modelData === root.currentWallpaper
                    distance: slot.distance
                    openWidth: root.openWidth
                    onClicked: {
                        if (selected)
                            root.activate();
                        else
                            root.focusIndex = slot.index;
                    }
                }
            }
        }
    }

    StyledText {
        anchors.centerIn: strip
        visible: root.wallpapers.length === 0
        text: "No wallpapers in " + root.themeService.wallpaperDir
        color: Palette.Theme.textMuted
    }

    // One card for each wheel notch; a touchpad swipe adds up to the same step.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        property real turned: 0
        onWheel: event => {
            turned += (event.angleDelta.y || event.angleDelta.x) / 120;
            var cards = Math.trunc(turned);
            turned -= cards;
            if (cards !== 0)
                root.move(-cards);
        }
    }
}
