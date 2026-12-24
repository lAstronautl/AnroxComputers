import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower

PanelWindow {
    id: root
    anchors { left: true; right: true; bottom: true }
    implicitHeight: Theme.panelHeight
    color: Theme.panel
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "anrox-panel"

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool hasSink: sink !== null && sink.audio !== null
    PwObjectTracker { objects: root.sink ? [root.sink] : [] }
    SystemClock { id: clock; precision: Cfg.seconds ? SystemClock.Seconds : SystemClock.Minutes }

    Rectangle { width: parent.width; height: 2; color: Theme.red }

    component Field: Bevel {
        id: field
        default property alias content: inner.data
        signal clicked(var mouse)
        signal wheel(int step)
        down: true
        edge: 1
        color: fieldArea.containsMouse ? "#1a0707" : Theme.bg
        implicitWidth: inner.implicitWidth + 14
        Layout.fillHeight: true
        MouseArea {
            id: fieldArea
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onEntered: Sound.soft("hover")
            onClicked: mouse => { Sound.play("key"); field.clicked(mouse) }
            onWheel: event => field.wheel(event.angleDelta.y > 0 ? 1 : -1)
        }
        RowLayout { id: inner; anchors.centerIn: parent; spacing: 6 }
    }

    RowLayout {
        anchors { fill: parent; topMargin: 5; bottomMargin: 3; leftMargin: 4; rightMargin: 4 }
        spacing: 4

        Btn {
            Layout.fillHeight: true
            implicitWidth: 36
            text: ""
            active: Ui.menu
            onClicked: Ui.menu = !Ui.menu
            Image { anchors.centerIn: parent; width: 22; height: 22; source: "assets/logo-small.png" }
        }

        // window buttons share the free space
        RowLayout {
            id: tasks
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 3
            Repeater {
                model: ToplevelManager.toplevels
                Bevel {
                    id: task
                    required property var modelData
                    readonly property var entry: DesktopEntries.heuristicLookup(modelData.appId)
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumWidth: 30
                    Layout.maximumWidth: 210
                    Layout.preferredWidth: 210
                    down: modelData.activated
                    color: modelData.activated ? Theme.deep : taskArea.containsMouse ? "#2a0808" : Theme.panel
                    clip: true
                    PixIcon { x: 6; anchors.verticalCenter: parent.verticalCenter; size: 18; grid: 18; icon: task.entry ? task.entry.icon : task.modelData.appId }
                    Label {
                        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 30; rightMargin: 6 }
                        text: task.modelData.title || task.modelData.appId
                        elide: Text.ElideRight
                        font.pixelSize: Theme.small
                        color: task.modelData.activated ? Theme.white : task.modelData.minimized ? Theme.dim : Theme.text
                    }
                    MouseArea {
                        id: taskArea
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        onEntered: Sound.soft("hover")
                        onClicked: mouse => {
                            Sound.play("key")
                            if (mouse.button === Qt.MiddleButton) task.modelData.close()
                            else if (task.modelData.activated) task.modelData.minimized = true
                            else task.modelData.activate()
                        }
                    }
                }
            }
            Item { Layout.fillWidth: true; Layout.preferredWidth: 1 }
        }

        Field {
            visible: SystemTray.items.values.length > 0
            Repeater {
                model: SystemTray.items
                Item {
                    id: tray
                    required property var modelData
                    implicitWidth: 18
                    implicitHeight: 18
                    IconImage { anchors.fill: parent; source: tray.modelData.icon }
                    QsMenuAnchor { id: trayMenu; menu: tray.modelData.menu; anchor.item: tray; anchor.edges: Edges.Top; anchor.gravity: Edges.Top }
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: mouse => {
                            if ((mouse.button === Qt.RightButton || tray.modelData.onlyMenu) && tray.modelData.hasMenu) trayMenu.open()
                            else tray.modelData.activate()
                        }
                    }
                }
            }
        }

        Field {
            onClicked: Ui.run(["gnome-system-monitor"])
            Label { text: "ЦП"; font.pixelSize: Theme.small; color: Theme.dim }
            Meter { value: Sys.cpu; blocks: 6 }
            Label { text: "ОЗУ"; font.pixelSize: Theme.small; color: Theme.dim }
            Meter { value: Sys.mem; blocks: 6 }
        }
        Field {
            onClicked: Ui.run(["sh", "-c", "XDG_CURRENT_DESKTOP=GNOME gnome-control-center network || nm-connection-editor"])
            Rectangle { implicitWidth: 8; implicitHeight: 8; color: Sys.online ? Theme.green : Theme.bright }
            Label { text: Sys.net; font.pixelSize: Theme.small; Layout.maximumWidth: 90; elide: Text.ElideRight }
        }
        Field {
            visible: root.hasSink
            onClicked: root.sink.audio.muted = !root.sink.audio.muted
            onWheel: step => root.sink.audio.volume = Math.max(0, Math.min(1, root.sink.audio.volume + step * 0.05))
            Label { text: "ЗВУК"; font.pixelSize: Theme.small; color: Theme.dim }
            Label {
                text: !root.hasSink ? "" : root.sink.audio.muted ? "ВЫКЛ" : Math.round(root.sink.audio.volume * 100) + "%"
                color: root.hasSink && root.sink.audio.muted ? Theme.amber : Theme.text
                font.pixelSize: Theme.small
            }
        }
        Field {
            readonly property var battery: UPower.displayDevice
            visible: battery !== null && battery.isLaptopBattery
            Label { text: "БАТ"; font.pixelSize: Theme.small; color: Theme.dim }
            Label { text: parent.parent.visible ? Math.round(UPower.displayDevice.percentage * 100) + "%" : ""; font.pixelSize: Theme.small }
        }
        Field { visible: Sys.layout !== ""; Label { text: Sys.layout; color: Theme.amber } }
        Field {
            onClicked: Ui.calendar = !Ui.calendar
            Label { text: Qt.formatDateTime(clock.date, "dd.MM"); font.pixelSize: Theme.small; color: Theme.dim }
            Label { text: Qt.formatDateTime(clock.date, Cfg.seconds ? "HH:mm:ss" : "HH:mm"); color: Theme.white }
        }
    }
}
