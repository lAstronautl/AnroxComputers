import QtQuick
import Quickshell
import Quickshell.Wayland

// The last screen of an old PC, then the real command.
PanelWindow {
    id: root
    anchors { top: true; bottom: true; left: true; right: true }
    color: "black"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "anrox-leaving"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    property bool last: false

    Component.onCompleted: { Sound.humAllowed = false; Sound.humVolume = 0; Sound.play("poweroff", 1.2) }
    Timer { interval: 1300; running: true; onTriggered: root.last = true }
    Timer {
        interval: 2600
        running: true
        onTriggered: {
            const how = Ui.leaving
            if (Quickshell.env("ANROX_TEST")) { console.log("test run, would do:", how); Ui.leaving = ""; return }
            // if the system refuses (an inhibitor, no rights) the desktop comes back instead of a black screen
            giveUp.start()
            Quickshell.execDetached(how === "logout" ? ["labwc", "--exit"] : ["systemctl", how])
        }
    }
    Timer { id: giveUp; interval: 20000; onTriggered: { Ui.leaving = ""; Sound.humAllowed = true } }

    Label {
        anchors.centerIn: parent
        horizontalAlignment: Text.AlignHCenter
        lineHeight: 1.4
        font.pixelSize: root.last ? 28 : 20
        color: root.last ? Theme.amber : Theme.accent
        text: !root.last ? "Сохранение журнала событий...\nОтключение каналов связи..."
            : Ui.leaving === "poweroff" ? "Теперь питание компьютера\nможно отключить."
            : Ui.leaving === "reboot" ? "Перезапуск Citadel-Sys..." : "Сеанс завершён."
    }
    Image { anchors.fill: parent; source: "assets/scanlines.png"; fillMode: Image.Tile; smooth: false }
}
