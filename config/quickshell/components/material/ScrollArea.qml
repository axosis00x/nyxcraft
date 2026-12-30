import QtQuick
import "../../theme" as Palette

// A scrolling area that behaves like a desktop one: the wheel and touchpad
// scroll, dragging with the mouse doesn't, and nothing coasts or bounces.
Flickable {
    id: root

    property real target: 0

    function scrollTo(y, smooth) {
        glide.stop();
        target = Math.max(0, Math.min(y, contentHeight - height));
        if (smooth)
            glide.start();
        else
            contentY = target;
    }

    clip: true
    contentWidth: width
    boundsBehavior: Flickable.StopAtBounds
    acceptedButtons: Qt.NoButton

    NumberAnimation {
        id: glide
        target: root
        property: "contentY"
        to: root.target
        duration: Palette.Theme.effectFast
        easing.type: Easing.OutCubic
    }

    // A wheel notch moves a fixed step, a touchpad moves the page along with the
    // fingers. Qt may report both as the same device, so a notch is recognised as
    // a whole 120 that doesn't come in the middle of a swipe.
    property double lastSwipe: 0

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            event.accepted = true;
            var angle = event.angleDelta.y;
            if (angle === 0)
                return;
            var now = Date.now();
            if (angle % 120 === 0 && now - root.lastSwipe > 150) {
                root.scrollTo((glide.running ? root.target : root.contentY) - angle / 120 * 80, true);
            } else {
                root.lastSwipe = now;
                root.scrollTo(root.contentY - (event.pixelDelta.y || angle / 8), false);
            }
        }
    }
}
