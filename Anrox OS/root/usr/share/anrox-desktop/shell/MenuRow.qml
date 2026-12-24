import QtQuick

Rectangle {
    id: root
    property alias text: label.text
    property string icon: ""
    property bool current: false
    signal clicked()
    signal hovered()
    implicitHeight: 28
    color: current || area.containsMouse ? Theme.red : "transparent"

    PixIcon { id: pic; visible: root.icon !== ""; x: 6; anchors.verticalCenter: parent.verticalCenter; size: 22; grid: 22; icon: root.icon }
    Label {
        id: label
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: root.icon ? 36 : 10; rightMargin: 6 }
        elide: Text.ElideRight
        color: root.current || area.containsMouse ? Theme.white : Theme.text
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onEntered: { Sound.soft("hover"); root.hovered() }
        onClicked: { Sound.play("key"); root.clicked() }
    }
}
