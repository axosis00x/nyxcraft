import QtQuick
import "../../theme" as Palette

// Turning circle for something that is still going on.
Icon {
    id: root

    text: "progress_activity"
    color: Palette.Theme.accent

    RotationAnimator on rotation {
        running: root.visible
        from: 0
        to: 360
        duration: 900
        loops: Animation.Infinite
    }
}
