import QtQuick
import QtQuick.Effects
import Quickshell

// Any application icon as a red monochrome sprite: loaded tiny, enlarged without smoothing, tinted once.
Item {
    id: root
    property string icon: ""
    readonly property bool own: icon.startsWith("desk-")    // drawn for this desktop, already in its colours
    property int size: 32
    property int grid: 24
    implicitWidth: size
    implicitHeight: size

    Image {
        anchors.fill: parent
        source: root.own ? "assets/" + root.icon + ".png" : root.icon.startsWith("/") ? "file://" + root.icon : Quickshell.iconPath(root.icon || "application-x-executable", "application-x-executable")
        sourceSize: Qt.size(root.grid, root.grid)
        smooth: false
        asynchronous: true
        layer.enabled: !root.own
        layer.smooth: false
        layer.effect: MultiEffect {
            contrast: 0.25
            colorization: 1
            colorizationColor: Theme.accent
        }
    }
}
