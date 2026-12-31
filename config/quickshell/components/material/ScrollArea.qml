import QtQuick

// A scrolling area that behaves like a desktop one, see WheelScroll.
Flickable {
    id: root

    function scrollTo(y, smooth) {
        wheel.scrollTo(y, smooth);
    }

    clip: true
    contentWidth: width
    boundsBehavior: Flickable.StopAtBounds
    acceptedButtons: Qt.NoButton

    WheelScroll {
        id: wheel
        view: root
    }
}
