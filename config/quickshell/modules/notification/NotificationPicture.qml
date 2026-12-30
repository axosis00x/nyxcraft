import QtQuick

// Picture of a notification at the one size they are all loaded in, so every
// place that shows it shares a single copy in memory.
Image {
    asynchronous: true
    fillMode: Image.PreserveAspectCrop
    sourceSize: Qt.size(96, 96)
    mipmap: true
}
