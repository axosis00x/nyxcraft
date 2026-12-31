import QtQuick
import "../../theme" as Palette

// Follows a moving target: starts and stops softly, never overshoots, and keeps
// its speed when the target changes on the way.
SpringAnimation {
    readonly property real scale: Math.max(0.1, Palette.Theme.motionScale)

    spring: 4 / (scale * scale)
    damping: 0.5 / scale
    epsilon: 0.1
}
