import QtQuick
import QtQuick.Effects

// Use as `layer.effect: Shadow {}`. The layer re-renders whenever anything
// inside it changes, so put it on a static card, never on one with live content.
MultiEffect {
    shadowEnabled: true
    shadowColor: Qt.rgba(0, 0, 0, 0.45)
    shadowBlur: 0.8
    shadowVerticalOffset: 4
}
