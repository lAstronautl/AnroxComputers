import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root
    anchors { top: true; bottom: true; left: true; right: true }
    color: "#a0000000"
    visible: Ui.power
    onVisibleChanged: if (visible) { current = 5; list.forceActiveFocus() }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "anrox-power"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    readonly property var options: [
        ["Выключить компьютер", () => Ui.leave("poweroff")],
        ["Перезагрузить", () => Ui.leave("reboot")],
        ["Спящий режим", () => { Ui.power = false; if (!Quickshell.env("ANROX_TEST")) Quickshell.execDetached(["systemctl", "suspend"]) }],
        ["Заблокировать", () => { Ui.power = false; Ui.run(["anrox-ctl", "lock"]) }],
        ["Выйти из сеанса", () => Ui.leave("logout")],
        ["Отмена", () => Ui.power = false]
    ]
    property int current: 5

    MouseArea { anchors.fill: parent; onClicked: Ui.power = false }
    Bevel {
        anchors.centerIn: parent
        width: 440
        height: 270
        MouseArea { anchors.fill: parent }
        Rectangle {
            x: 2; y: 2; width: parent.width - 4; height: 28
            color: Theme.deep
            Label { x: 10; anchors.verticalCenter: parent.verticalCenter; text: "Завершение работы ANROX OS"; font.bold: true; color: Theme.white }
        }
        Image { x: 24; y: 74; width: 120; height: 120; source: "assets/logo.png"; sourceSize: Qt.size(120, 120) }
        Column {
            id: list
            x: 168; y: 46
            width: 250
            spacing: 6
            focus: true
            Keys.onDownPressed: { root.current = (root.current + 1) % 6; Sound.play("tick") }
            Keys.onUpPressed: { root.current = (root.current + 5) % 6; Sound.play("tick") }
            Keys.onReturnPressed: root.options[root.current][1]()
            Keys.onEscapePressed: Ui.power = false
            Repeater {
                model: root.options
                Btn {
                    required property var modelData
                    required property int index
                    width: 250
                    centered: false
                    text: (root.current === index ? "► " : "  ") + modelData[0]
                    textColor: root.current === index ? Theme.white : Theme.text
                    onClicked: modelData[1]()
                }
            }
        }
    }
}
