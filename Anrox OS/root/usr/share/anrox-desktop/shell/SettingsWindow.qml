import QtQuick
import Quickshell
import Quickshell.Io

FloatingWindow {
    id: root
    title: "Параметры ANROX OS"
    color: Theme.bg
    implicitWidth: 560
    implicitHeight: 500
    minimumSize: Qt.size(560, 500)
    onVisibleChanged: if (visible) remote.ask("status"); else Ui.settings = false
    Component.onCompleted: remote.ask("status")

    // remote access (VNC) at computer start; the row is hidden where the service is not installed
    Process {
        id: remote
        property string state
        function ask(what) { if (!running) { command = [Quickshell.env("ANROX_ROOT") + "/bin/anrox-ctl", "remote", what]; running = true } }
        stdout: StdioCollector { onStreamFinished: remote.state = text.trim() }
    }

    function control(page) { Ui.run(["env", "XDG_CURRENT_DESKTOP=GNOME", "gnome-control-center", page]) }

    component Group: Item {
        id: group
        property string title
        default property alias content: box.data
        width: 528
        height: box.height + 34
        Rectangle { y: 8; width: parent.width; height: parent.height - 8; color: "transparent"; border.color: Theme.line }
        Rectangle { x: 10; width: head.width + 12; height: 16; color: Theme.bg }
        Label { id: head; x: 16; text: group.title; color: Theme.white }
        Column { id: box; x: 16; y: 24; width: parent.width - 32; spacing: 8 }
    }
    component Check: Item {
        id: check
        property string text
        property bool on
        signal toggled()
        width: 480; height: 22
        Label { text: (check.on ? "[X] " : "[ ] ") + check.text; color: area.containsMouse ? Theme.white : Theme.text; anchors.verticalCenter: parent.verticalCenter }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onEntered: Sound.soft("hover"); onClicked: { check.toggled(); Sound.play("key") } }
    }
    component Level: Item {
        id: level
        property string text
        property real value
        signal moved(real value)
        width: 480; height: 22
        Label { text: level.text; anchors.verticalCenter: parent.verticalCenter }
        Label { x: 190; text: "0"; color: Theme.dim; anchors.verticalCenter: parent.verticalCenter
            MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: level.moved(0) } }
        Meter { x: 208; anchors.verticalCenter: parent.verticalCenter; value: level.value; blocks: 20; blockWidth: 8; blockHeight: 16; adjustable: true; onMoved: v => level.moved(v) }
        Label { anchors.right: parent.right; text: level.value > 0 ? Math.round(level.value * 100) + "%" : "ВЫКЛ"; color: Theme.white; anchors.verticalCenter: parent.verticalCenter }
    }

    Column {
        x: 16; y: 14
        spacing: 12
        Group {
            title: "Экран"
            Row {
                spacing: 6
                Label { text: "Эффект монитора "; height: 28; verticalAlignment: Text.AlignVCenter }
                Repeater {
                    model: ["Выкл", "Строки", "Полный"]
                    Btn { required property string modelData; required property int index; text: modelData; active: Cfg.crt === index; onClicked: Cfg.crt = index }
                }
            }
            Check { text: "Сведения о системе на рабочем столе"; on: Cfg.sysinfo; onToggled: Cfg.sysinfo = !Cfg.sysinfo }
            Check { text: "Секунды в часах"; on: Cfg.seconds; onToggled: Cfg.seconds = !Cfg.seconds }
            Check { text: "Экран загрузки при входе"; on: Cfg.boot; onToggled: Cfg.boot = !Cfg.boot }
        }
        Group {
            title: "Звук"
            Level { text: "Звуки интерфейса"; value: Cfg.effects; onMoved: v => Cfg.effects = v }
            Level { text: "Гул машины"; value: Cfg.hum; onMoved: v => Cfg.hum = v }
        }
        Group {
            title: "Система"
            Flow {
                width: parent.width
                spacing: 6
                Repeater {
                    model: [["Экраны", "display"], ["Сеть", "network"], ["Wi-Fi", "wifi"], ["Bluetooth", "bluetooth"], ["Звук", "sound"], ["Принтеры", "printers"], ["О системе", "system"]]
                    Btn { required property var modelData; text: modelData[0]; onClicked: root.control(modelData[1]) }
                }
            }
            Check {
                visible: remote.state === "on" || remote.state === "off"
                text: "Удалённое управление: включать автоматически"
                on: remote.state === "on"
                onToggled: remote.ask(on ? "off" : "on")
            }
        }
    }
}
