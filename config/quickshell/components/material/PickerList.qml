import Quickshell
import QtQuick
import QtQuick.Controls.Basic
import "../../theme" as Palette

// Bottom-up list with a gliding selection. Its rows are PickerRow.
ListView {
    id: list

    property var items: []
    // Property that identifies an item when the list is rebuilt.
    property string itemKey: ""
    property int selected: 0
    property int itemHeight: 56
    property int maxVisible: 5
    property bool animated: true
    readonly property int visibleRows: Math.max(1, Math.min(maxVisible, items.length))

    signal activated(int index)

    function moveTo(index) {
        if (items.length === 0)
            return;
        wheel.stop();
        selected = Math.max(0, Math.min(items.length - 1, index));
        positionViewAtIndex(selected, ListView.Contain);
    }

    function step(delta) {
        moveTo(selected + delta);
    }

    // The pointer selects when it moves or the wheel scrolls, not when the list
    // opens or changes underneath it.
    property bool hovering: false
    function selectHovered() {
        var p = contentItem.mapFromItem(null, pointer.point.scenePosition);
        var index = indexAt(p.x, p.y);
        if (index < 0)
            return;
        hovering = true;
        selected = index;
        hovering = false;
    }

    HoverHandler {
        id: pointer

        property var last: null

        onHoveredChanged: last = null
        onPointChanged: {
            if (!hovered)
                return;
            var now = point.scenePosition;
            var moved = last !== null && (now.x !== last.x || now.y !== last.y);
            last = Qt.point(now.x, now.y);
            if (moved)
                list.selectHovered();
        }
    }

    onContentYChanged: if (wheel.scrolling && pointer.hovered)
        selectHovered()

    // Rows added or moved around the current one take it along, away from the
    // selection.
    function followSelection() {
        if (count > 0 && currentIndex !== selected)
            currentIndex = Qt.binding(() => selected);
    }

    function keepInView() {
        if (count === 0)
            return;
        wheel.stop();
        followSelection();
        if (currentIndex <= 0)
            positionViewAtBeginning();
        else
            positionViewAtIndex(currentIndex, ListView.Contain);
    }

    // Starts the list over without animating the old rows away.
    function rebuild() {
        model = null;
        model = source;
        currentIndex = Qt.binding(() => selected);
        keepInView();
    }

    model: source
    currentIndex: selected
    verticalLayoutDirection: ListView.BottomToTop
    boundsBehavior: Flickable.StopAtBounds
    acceptedButtons: Qt.NoButton
    keyNavigationEnabled: false
    cacheBuffer: 240

    onCurrentIndexChanged: {
        if (currentIndex >= 0 && !hovering)
            positionViewAtIndex(currentIndex, ListView.Contain);
        // Later, because the list may still be moving its rows.
        Qt.callLater(followSelection);
    }
    onHeightChanged: keepInView()
    onCountChanged: keepInView()

    WheelScroll {
        id: wheel
        view: list
        step: list.itemHeight * 2
    }

    highlightFollowsCurrentItem: false
    highlight: MovingHighlight {
        target: list.currentItem
        insetX: 6
        insetY: 2
        color: Palette.Theme.accentTonal
    }

    add: animated ? appear : null
    remove: animated ? vanish : null
    displaced: animated ? shift : null

    ScriptModel {
        id: source
        values: list.items
        objectProp: list.itemKey
    }

    Transition {
        id: appear
        FadeMotion {
            property: "opacity"
            alwaysRunToEnd: true
            from: 0
            to: 1
            fast: false
        }
    }
    Transition {
        id: vanish
        FadeMotion {
            property: "opacity"
            alwaysRunToEnd: true
            to: 0
        }
    }
    Transition {
        id: shift
        SpringMotion {
            property: "y"
        }
        FadeMotion {
            property: "opacity"
            alwaysRunToEnd: true
            to: 1
        }
    }

    ScrollBar.vertical: ScrollBar {
        id: bar
        policy: ScrollBar.AsNeeded
        width: 4
        interactive: false
        contentItem: Rectangle {
            implicitWidth: 4
            radius: 2
            color: Palette.Theme.accent
            opacity: bar.size >= 1 ? 0 : (bar.active ? 0.6 : 0.25)

            Behavior on opacity {
                FadeMotion {}
            }
        }
    }
}
