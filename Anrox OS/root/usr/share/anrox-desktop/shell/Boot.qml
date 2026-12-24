import QtQuick
import Quickshell
import Quickshell.Wayland

// The site's boot screen: logo, self-test lines, "access granted". Any key or click skips it.
PanelWindow {
    id: root
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "anrox-boot"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    readonly property var lines: [
        ["Anrox OS // ЗАКРЫТАЯ КОРПОРАТИВНАЯ СЕТЬ", "title"],
        ["версия: Anrox Citadel-Sys", ""],
        ["METADATA COMPRESSOR", ""],
        ["Память: " + Math.round(Sys.memTotal * 1024) + " МБ", "ok"],
        ["Проверка каналов связи", "ok"],
        ["Шифрование", "ok"],
        ["Целостность ядра Citadel-Sys", "ok"],
        ["Сжатие метаданных", "ok"],
        ["Журнал событий", "ok"],
        ["Реестр сотрудников", "ok"],
        ["Архив документов", "ok"],
        ["Протокол допуска", "ok"],
        ["Периметр безопасности", "ok"],
        ["", ""],
        ["ДОСТУП К СЕТИ ОТКРЫТ", "title"]
    ]
    property int shown: 0
    readonly property bool complete: shown >= lines.length

    function finish() {
        if (fade.running) return
        shown = lines.length
        fade.start()
    }

    Component.onCompleted: { Sound.play("post"); sting.start() }
    Timer { id: sting; interval: 350; onTriggered: Sound.play("start", 1.3) }
    Timer {
        running: !root.complete
        repeat: true
        interval: root.shown === 0 ? 700 : 170
        onTriggered: { root.shown++; if (root.complete) hold.start() }
    }
    Timer { id: hold; interval: 650; onTriggered: root.finish() }

    Rectangle {
        id: screen
        anchors.fill: parent
        color: "black"
        focus: true
        Keys.onPressed: root.finish()
        MouseArea { anchors.fill: parent; cursorShape: Qt.BlankCursor; onClicked: root.finish() }

        Column {
            x: Math.max(16, (parent.width - logo.width) / 2)
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            Logo { id: logo; bottomPadding: 14 }
            Repeater {
                model: root.lines
                Row {
                    required property var modelData
                    required property int index
                    opacity: index < root.shown ? 1 : 0
                    Label {
                        text: modelData[1] === "ok" ? (modelData[0] + " ").padEnd(38, ".") : modelData[0] || " "
                        color: modelData[1] === "title" ? Theme.white : Theme.accent
                    }
                    Label { visible: modelData[1] === "ok"; text: " OK"; color: Theme.green }
                }
            }
        }
        Image { anchors.fill: parent; source: "assets/scanlines.png"; fillMode: Image.Tile; smooth: false }
    }
    // an old tube switching over: the picture collapses into a line
    SequentialAnimation {
        id: fade
        ScriptAction { script: Sound.humAllowed = true }
        NumberAnimation { target: collapse; property: "yScale"; to: 0.004; duration: 170; easing.type: Easing.InQuad }
        NumberAnimation { target: collapse; property: "xScale"; to: 0; duration: 130 }
        ScriptAction { script: Ui.booting = false }
    }
    Component.onDestruction: Sound.humAllowed = true
    Scale { id: collapse; origin.x: root.width / 2; origin.y: root.height / 2 }
    Binding { target: screen; property: "transform"; value: collapse }
}
