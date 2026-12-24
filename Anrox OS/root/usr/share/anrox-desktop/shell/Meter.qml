import QtQuick

// A row of LED blocks; interactive when `adjustable`.
Row {
    id: root
    property real value: 0
    property int blocks: 8
    property int blockWidth: 5
    property int blockHeight: 14
    property bool adjustable: false
    property bool warn: true
    signal moved(real value)
    spacing: 2

    Repeater {
        model: root.blocks
        Rectangle {
            required property int index
            readonly property bool lit: root.value * root.blocks > index + 0.25
            width: root.blockWidth
            height: root.blockHeight
            color: !lit ? "#220909" : root.warn && index >= root.blocks * 0.8 ? Theme.amber : Theme.accent
        }
    }
    MouseArea {
        parent: root.parent
        enabled: root.adjustable
        visible: root.adjustable
        x: root.x; y: root.y; width: root.width; height: root.height
        cursorShape: Qt.PointingHandCursor
        function pick(x) { root.moved(Math.max(0, Math.min(1, Math.round((x + root.blockWidth / 2) / width * root.blocks) / root.blocks))) }
        onPressed: mouse => pick(mouse.x)
        onPositionChanged: mouse => pick(mouse.x)
        onReleased: Sound.play("volume")
    }
}
