import QtQuick

// The raised (or pressed) box of old desktop interfaces.
Rectangle {
    id: root
    property bool down: false
    property color light: Theme.red
    property color dark: "#240606"
    property int edge: 2
    color: Theme.panel

    Rectangle { width: parent.width; height: root.edge; color: root.down ? root.dark : root.light }
    Rectangle { width: root.edge; height: parent.height; color: root.down ? root.dark : root.light }
    Rectangle { width: parent.width; height: root.edge; anchors.bottom: parent.bottom; color: root.down ? root.light : root.dark }
    Rectangle { width: root.edge; height: parent.height; anchors.right: parent.right; color: root.down ? root.light : root.dark }
}
