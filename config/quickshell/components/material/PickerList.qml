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
        selected = Math.max(0, Math.min(items.length - 1, index));
        positionViewAtIndex(selected, ListView.Contain);
    }

    function step(delta) {
        moveTo(selected + delta);
    }

    // Selects on real pointer movement only, not when the list moves under it.
    property point lastPointer: Qt.point(-1, -1)
    function hoverSelect(area, mouse, index) {
        var p = area.mapToItem(null, mouse.x, mouse.y);
        if (p.x === lastPointer.x && p.y === lastPointer.y)
            return;
        lastPointer = p;
        selected = index;
    }

    function keepInView() {
        if (count === 0)
            return;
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
    interactive: items.length > maxVisible
    keyNavigationEnabled: false
    cacheBuffer: 240

    onCurrentIndexChanged: if (currentIndex >= 0)
        positionViewAtIndex(currentIndex, ListView.Contain)
    onHeightChanged: keepInView()
    onCountChanged: keepInView()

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
