import QtQuick

Bevel {
    id: root
    property alias text: label.text
    property alias textColor: label.color
    property bool active: false
    property bool centered: true
    signal clicked()

    implicitWidth: label.implicitWidth + 24
    implicitHeight: 28
    down: area.pressed || active
    color: area.containsMouse || activeFocus ? Theme.deep : active ? "#2a0808" : Theme.panel
    Keys.onReturnPressed: { Sound.play("key"); clicked() }
    Keys.onSpacePressed: { Sound.play("key"); clicked() }

    Label {
        id: label
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        anchors.topMargin: root.down ? 1 : 0
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: root.centered ? Text.AlignHCenter : Text.AlignLeft
        elide: Text.ElideRight
        color: area.containsMouse || root.activeFocus ? Theme.white : Theme.text
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: Sound.soft("hover")
        onClicked: { Sound.play("key"); root.clicked() }
    }
}
