import QtQuick

// A solid glyph. The native renderer is needed: the default one leaves holes
// where the shapes of a filled glyph overlap.
Icon {
    renderType: Text.NativeRendering
    font.variableAxes: ({
            "FILL": 1
        })
}
