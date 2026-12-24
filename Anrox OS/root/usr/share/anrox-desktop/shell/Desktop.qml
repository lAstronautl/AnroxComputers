import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Wallpaper, system summary, icons and the right-click menu.
PanelWindow {
    id: root
    anchors { top: true; bottom: true; left: true; right: true }
    color: Theme.bg
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "anrox-desktop"

    property string host: ""
    property string selected: ""
    property var files: []
    readonly property var builtin: [
        { name: "Мой компьютер", icon: "computer", command: ["xdg-open", Quickshell.env("HOME")] },
        { name: "Терминал", icon: "utilities-terminal", command: ["anrox-term"] },
        { name: "Сеть", icon: "desk-network", command: ["sh", "-c", "exec x-www-browser"] },
        { name: "Корзина", icon: "desk-trash", command: ["gio", "open", "trash:///"] },
        { name: "Параметры", icon: "desk-settings", command: ["anrox-ctl", "settings"] }
    ]

    function fileItem(path) {
        const name = path.split("/").pop()
        if (name.endsWith(".desktop")) {
            const entry = DesktopEntries.byId(name.slice(0, -8))
            return { name: entry ? entry.name : name.slice(0, -8), icon: entry ? entry.icon : "application-x-executable", command: ["gio", "launch", path] }
        }
        return { name: name, icon: path.endsWith("/") ? "desk-folder" : "desk-file", command: ["xdg-open", path] }
    }

    Process {
        id: list
        running: true
        command: ["sh", "-c", 'd=$(xdg-user-dir DESKTOP) && [ "$d" != "$HOME" ] && find "$d" -mindepth 1 -maxdepth 1 ! -name ".*" \\( -type d -printf "d%p\\n" -o -printf "f%p\\n" \\) | sort']
        stdout: StdioCollector {
            onStreamFinished: {
                const found = text.trim() ? text.trim().split("\n") : []
                if (JSON.stringify(found) === JSON.stringify(root.raw)) return
                root.raw = found
                root.files = found.map(l => {
                    const item = root.fileItem(l.slice(1))
                    if (l[0] === "d") item.icon = "desk-folder"
                    return item
                })
            }
        }
    }
    property var raw: []
    Timer { interval: 8000; running: true; repeat: true; onTriggered: list.running = true }
    Process {
        running: true
        command: ["sh", "-c", 'echo "$(id -un)@$(uname -n)"; uname -r; . /etc/os-release; echo "$PRETTY_NAME"; sed -n "s/^model name.*: //p" /proc/cpuinfo | head -1']
        stdout: StdioCollector { onStreamFinished: root.host = text.trim() }
    }

    Image { anchors.fill: parent; source: "assets/grid.png"; fillMode: Image.Tile; smooth: false; opacity: 0.45 }

    Image {
        id: logo
        anchors.horizontalCenter: parent.horizontalCenter
        y: (parent.height - Theme.panelHeight - height) / 2 - 40
        width: Math.min(362, parent.height * 0.48)
        height: width
        source: "assets/logo.png"
        sourceSize: Qt.size(width, height)
        opacity: 0.85
    }
    Logo {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: logo.bottom
        anchors.topMargin: 14
        font.pixelSize: 12
        color: Theme.red
    }

    Label {
        visible: Cfg.sysinfo
        anchors { right: parent.right; top: parent.top; margins: 22 }
        font.pixelSize: Theme.small
        lineHeight: 1.25
        color: Theme.dim
        text: {
            const h = root.host.split("\n")
            return ["ANROX CITADEL-SYS", "─".repeat(42),
                "ПОЛЬЗОВАТЕЛЬ  " + (h[0] || ""), "СИСТЕМА       " + (h[2] || ""), "ЯДРО          " + (h[1] || ""),
                "ПРОЦ          " + (h[3] || "").replace(/\((R|TM)\)|CPU| @.*/g, "").replace(/\s+/g, " ").trim(),
                "ПАМЯТЬ        " + (Sys.mem * Sys.memTotal).toFixed(1) + " / " + Sys.memTotal.toFixed(1) + " ГБ",
                "СЕТЬ          " + Sys.net, "РАБОТА        " + Sys.uptime].join("\n")
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            root.selected = ""
            if (mouse.button === Qt.RightButton) {
                Ui.context = { screen: root.screen, x: mouse.x, y: mouse.y }
                Sound.play("menu")
            }
        }
    }

    Flow {
        flow: Flow.TopToBottom
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 14; bottomMargin: Theme.panelHeight + 14 }
        width: root.width * 0.6
        spacing: 8

        Repeater {
            model: root.builtin.concat(root.files)
            Item {
                id: cell
                required property var modelData
                readonly property bool current: root.selected === modelData.name
                width: 104
                height: 88
                PixIcon { anchors.horizontalCenter: parent.horizontalCenter; y: 4; icon: cell.modelData.icon; size: 48; grid: 24 }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 55
                    width: name.width + 6
                    height: name.height + 2
                    color: cell.current ? Theme.red : hover.containsMouse ? Theme.deep : Theme.bg
                }
                Label {
                    id: name
                    y: 56
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Math.min(implicitWidth, 100)
                    text: cell.modelData.name
                    font.pixelSize: Theme.small
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    color: cell.current ? Theme.white : Theme.text
                }
                MouseArea {
                    id: hover
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: Sound.soft("hover")
                    onClicked: { root.selected = cell.modelData.name; Sound.play("key") }
                    onDoubleClicked: Ui.run(cell.modelData.command)
                }
            }
        }
    }

    Connections { target: Ui; function onRefreshDesktop() { list.running = true } }
}
