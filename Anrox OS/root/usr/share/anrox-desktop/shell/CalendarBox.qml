import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "anrox-calendar"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    SystemClock { id: clock; precision: SystemClock.Hours }
    property int shift: 0
    readonly property date first: new Date(clock.date.getFullYear(), clock.date.getMonth() + shift, 1)
    readonly property int lead: (first.getDay() + 6) % 7
    readonly property int days: new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate()
    readonly property var months: ["ЯНВАРЬ", "ФЕВРАЛЬ", "МАРТ", "АПРЕЛЬ", "МАЙ", "ИЮНЬ", "ИЮЛЬ", "АВГУСТ", "СЕНТЯБРЬ", "ОКТЯБРЬ", "НОЯБРЬ", "ДЕКАБРЬ"]

    MouseArea { anchors.fill: parent; onClicked: Ui.calendar = false }
    Bevel {
        anchors { right: parent.right; bottom: parent.bottom; margins: 4 }
        width: 270
        height: 268
        color: Theme.bg
        focus: true
        Keys.onEscapePressed: Ui.calendar = false
        MouseArea { anchors.fill: parent; onWheel: event => root.shift += event.angleDelta.y > 0 ? -1 : 1 }
        Btn { x: 8; y: 8; width: 30; text: "<"; onClicked: root.shift-- }
        Btn { anchors.right: parent.right; anchors.rightMargin: 8; y: 8; width: 30; text: ">"; onClicked: root.shift++ }
        Label { anchors.horizontalCenter: parent.horizontalCenter; y: 14; color: Theme.white; text: root.months[root.first.getMonth()] + " " + root.first.getFullYear() }
        Grid {
            x: 9; y: 46
            columns: 7
            Repeater {
                model: ["ПН", "ВТ", "СР", "ЧТ", "ПТ", "СБ", "ВС"]
                Label { required property string modelData; width: 36; height: 28; text: modelData; color: Theme.dim; horizontalAlignment: Text.AlignHCenter; font.pixelSize: Theme.small }
            }
            Repeater {
                model: 42
                Rectangle {
                    required property int index
                    readonly property int day: index - root.lead + 1
                    readonly property bool today: root.shift === 0 && day === clock.date.getDate()
                    width: 36; height: 30
                    color: today ? Theme.red : "transparent"
                    Label {
                        anchors.centerIn: parent
                        text: parent.day > 0 && parent.day <= root.days ? parent.day : ""
                        color: parent.today ? Theme.white : parent.index % 7 > 4 ? Theme.bright : Theme.text
                    }
                }
            }
        }
    }
}
