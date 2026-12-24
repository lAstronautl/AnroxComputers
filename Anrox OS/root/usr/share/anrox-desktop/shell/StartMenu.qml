import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    visible: Ui.menu
    onVisibleChanged: if (visible) { query.text = ""; group = 0; list.currentIndex = 0; list.positionViewAtBeginning(); query.forceActiveFocus() }
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "anrox-menu"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    readonly property var groups: [
        ["Все программы", null],
        ["Стандартные", ["Utility", "TextEditor", "Viewer"]],
        ["Интернет", ["Network", "WebBrowser"]],
        ["Офис", ["Office"]],
        ["Графика", ["Graphics"]],
        ["Звук и видео", ["AudioVideo", "Audio", "Video"]],
        ["Игры", ["Game"]],
        ["Разработка", ["Development"]],
        ["Система", ["System"]],
        ["Настройка", ["Settings"]]
    ]
    property int group: 0
    readonly property var apps: DesktopEntries.applications.values
        .filter(a => !a.noDisplay && !/^lxqt-(leave|lockscreen|logout|reboot|shutdown|suspend|hibernate)$/.test(a.id))
        .sort((a, b) => a.name.localeCompare(b.name))
    readonly property var found: {
        const words = query.text.toLowerCase().split(/\s+/).filter(w => w)
        if (words.length)
            return apps.filter(a => {
                const hay = [a.name, a.genericName, a.comment, a.id, ...Array.from(a.keywords)].join(" ").toLowerCase()
                return words.every(w => hay.includes(w))
            }).sort((a, b) => b.name.toLowerCase().startsWith(words[0]) - a.name.toLowerCase().startsWith(words[0]))
        const wanted = groups[group][1]
        return wanted ? apps.filter(a => Array.from(a.categories).some(c => wanted.includes(c))) : apps
    }

    MouseArea { anchors.fill: parent; onClicked: Ui.menu = false }

    Bevel {
        anchors { left: parent.left; bottom: parent.bottom; leftMargin: 4; bottomMargin: 4 }
        width: 620
        height: Math.min(500, root.height - 20)
        color: Theme.bg
        MouseArea { anchors.fill: parent }

        // the vertical strip of old start menus
        Rectangle {
            id: strip
            x: 2; y: 2; width: 34; height: parent.height - 4
            gradient: Gradient {
                GradientStop { position: 0; color: "#1a0303" }
                GradientStop { position: 1; color: Theme.red }
            }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height - 12 - height / 2 - width / 2
                rotation: -90
                text: "ANROX OS  Citadel"
                font.pixelSize: 20
                font.bold: true
                color: Theme.white
                // rotated text needs the scalable renderer
                renderType: Text.QtRendering
                antialiasing: true
            }
        }

        Bevel {
            id: search
            down: true
            color: "black"
            anchors { left: strip.right; right: parent.right; top: parent.top; margins: 8 }
            height: 32
            Label { id: prompt; x: 10; anchors.verticalCenter: parent.verticalCenter; text: "C:\\>"; color: Theme.dim }
            TextInput {
                id: query
                anchors { left: prompt.right; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 6; rightMargin: 10 }
                focus: true
                clip: true
                color: Theme.white
                font: prompt.font
                renderType: Text.NativeRendering
                selectionColor: Theme.red
                cursorDelegate: Rectangle {
                    width: 8
                    color: Theme.accent
                    SequentialAnimation on opacity {
                        loops: Animation.Infinite
                        PropertyAction { value: 1 }
                        PauseAnimation { duration: 530 }
                        PropertyAction { value: 0 }
                        PauseAnimation { duration: 530 }
                    }
                }
                onTextEdited: { Sound.soft("key", 40); list.currentIndex = 0 }
                Keys.onEscapePressed: { if (text) text = ""; else Ui.menu = false }
                Keys.onDownPressed: { list.incrementCurrentIndex(); Sound.soft("tick", 40) }
                Keys.onUpPressed: { list.decrementCurrentIndex(); Sound.soft("tick", 40) }
                Keys.onTabPressed: { root.group = (root.group + 1) % root.groups.length; list.currentIndex = 0; Sound.soft("tick", 40) }
                onAccepted: if (root.found[list.currentIndex]) Ui.launch(root.found[list.currentIndex])
                Label { visible: !parent.text; x: 14; text: "имя программы..."; color: "#5a2323" }
            }
        }

        Column {
            id: side
            anchors { left: strip.right; top: search.bottom; margins: 8 }
            width: 160
            Repeater {
                model: root.groups
                MenuRow {
                    required property var modelData
                    required property int index
                    width: side.width
                    text: (root.group === index && !query.text ? "► " : "  ") + modelData[0]
                    current: root.group === index && !query.text
                    onClicked: { query.text = ""; root.group = index; list.currentIndex = 0 }
                }
            }
        }

        Bevel {
            down: true
            anchors { left: side.right; right: parent.right; top: search.bottom; bottom: footer.top; margins: 8 }
            ListView {
                id: list
                anchors { fill: parent; margins: 3 }
                clip: true
                model: root.found
                boundsBehavior: Flickable.StopAtBounds
                highlightMoveDuration: 0
                delegate: MenuRow {
                    required property var modelData
                    required property int index
                    width: list.width - 8
                    icon: modelData.icon || "application-x-executable"
                    text: modelData.name
                    current: ListView.isCurrentItem
                    onHovered: list.currentIndex = index
                    onClicked: Ui.launch(modelData)
                }
                Rectangle {
                    visible: list.contentHeight > list.height
                    parent: list
                    anchors.right: parent.right
                    width: 5
                    height: Math.max(20, list.height * list.height / Math.max(1, list.contentHeight))
                    y: list.contentY / Math.max(1, list.contentHeight - list.height) * (list.height - height)
                    color: Theme.red
                }
                Label { visible: list.count === 0; anchors.centerIn: parent; text: "ФАЙЛ НЕ НАЙДЕН"; color: Theme.dim }
            }
        }

        Row {
            id: footer
            anchors { left: strip.right; bottom: parent.bottom; margins: 8 }
            spacing: 6
            Btn { text: "Параметры"; onClicked: { Ui.menu = false; Ui.settings = true } }
            Btn { text: "Блокировка"; onClicked: Ui.run(["anrox-ctl", "lock"]) }
            Btn { text: "Завершение работы"; onClicked: Ui.power = true }
        }
    }
}
