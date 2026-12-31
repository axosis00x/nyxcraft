import QtQuick
import "../../theme" as Palette

// Desktop scrolling for a Flickable or ListView: a wheel notch moves a fixed
// step, a touchpad moves the content along with the fingers, and nothing coasts.
// Give the view `acceptedButtons: Qt.NoButton` too, so the mouse doesn't drag it.
WheelHandler {
    id: root

    required property Flickable view
    property real step: 80

    // Qt may report wheel and touchpad as the same device, so a notch is
    // recognised as a whole 120 that doesn't come in the middle of a swipe.
    property double lastSwipe: 0
    property bool swiping: false
    readonly property bool scrolling: swiping || glide.running

    readonly property NumberAnimation glide: NumberAnimation {
        target: root.view
        property: "contentY"
        duration: Palette.Theme.effectFast
        easing.type: Easing.OutCubic
    }

    function stop() {
        glide.stop();
    }

    function scrollTo(y, smooth) {
        glide.stop();
        // A list that fills from the bottom has a negative origin.
        var top = view.originY;
        glide.to = Math.max(top, Math.min(y, top + view.contentHeight - view.height));
        if (smooth) {
            glide.start();
        } else {
            swiping = true;
            view.contentY = glide.to;
            swiping = false;
        }
    }

    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    onWheel: event => {
        event.accepted = true;
        var angle = event.angleDelta.y;
        if (angle === 0)
            return;
        var now = Date.now();
        if (angle % 120 === 0 && now - lastSwipe > 150) {
            scrollTo((glide.running ? glide.to : view.contentY) - angle / 120 * step, true);
        } else {
            lastSwipe = now;
            // Not pixelDelta: it only comes with every few events, holding their sum.
            scrollTo(view.contentY - angle / 8, false);
        }
    }
}
