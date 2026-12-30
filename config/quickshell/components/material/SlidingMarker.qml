import QtQuick
import "../../theme" as Palette

// Selection marker that stretches between two positions: the leading edge
// arrives first and the trailing edge follows.
Rectangle {
    id: root

    property real from: 0
    property real to: 0

    property real leadFrom: from
    property real leadTo: to

    x: leadFrom
    width: Math.max(height, leadTo - leadFrom)
    radius: height / 2
    color: Palette.Theme.accent

    Behavior on leadFrom {
        SpringMotion {
            fast: root.from < root.leadFrom
        }
    }
    Behavior on leadTo {
        SpringMotion {
            fast: root.to > root.leadTo
        }
    }
    onFromChanged: leadFrom = from
    onToChanged: leadTo = to
}
