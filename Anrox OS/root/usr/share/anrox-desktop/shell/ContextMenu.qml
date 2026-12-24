import QtQuick
import Quickshell
import Quickshell.Wayland

// The right-click menu of the desktop, above the windows.
PanelWindow {
    id: root
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "anrox-context"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    property real atX: 0
    property real atY: 0
    Component.onCompleted: { screen = Ui.context.screen; atX = Ui.context.x; atY = Ui.context.y }

    MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: Ui.context = null }
    Bevel {
        x: Math.min(root.atX, root.width - width)
        y: Math.max(0, Math.min(root.atY, root.height - height))
        width: 250
        height: items.height + 8
        focus: true
        Keys.onEscapePressed: Ui.context = null
        Column {
            id: items
            x: 4; y: 4
            width: parent.width - 8
            Repeater {
                model: [
                    ["Терминал", () => Ui.run(["anrox-term"])],
                    ["Файлы", () => Ui.run(["anrox-ctl", "files"])],
                    ["Обновить", () => Ui.refreshDesktop()],
                    ["Эффект монитора: " + ["выкл", "строки", "полный"][Cfg.crt], () => Cfg.crt = (Cfg.crt + 1) % 3],
                    ["Параметры", () => Ui.settings = true],
                    ["Завершение работы", () => Ui.power = true]
                ]
                MenuRow {
                    required property var modelData
                    width: items.width
                    text: modelData[0]
                    onClicked: { const act = modelData[1]; act(); Ui.context = null }
                }
            }
        }
    }
}
