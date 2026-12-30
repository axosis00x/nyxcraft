import QtQuick

// Subscribes to AudioFeed while `active`.
QtObject {
    id: root

    property bool active: false
    readonly property var levels: active ? AudioFeed.levels : []

    property bool counted: false

    function sync() {
        if (active === counted)
            return;
        counted = active;
        AudioFeed.listeners += active ? 1 : -1;
    }

    onActiveChanged: sync()
    Component.onCompleted: sync()
    Component.onDestruction: {
        if (counted)
            AudioFeed.listeners--;
    }
}
