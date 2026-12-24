import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications

Scope {
    id: root
    NotificationServer {
        id: server
        bodySupported: true
        actionsSupported: true
        imageSupported: true
        onNotification: n => {
            n.tracked = true
            Sound.play(n.urgency === NotificationUrgency.Critical ? "error" : "notify")
        }
    }

    LazyLoader {
        active: server.trackedNotifications.values.length > 0
        PanelWindow {
            anchors { top: true; right: true }
            margins { top: 12; right: 12 }
            implicitWidth: 360
            implicitHeight: Math.max(1, column.height)
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "anrox-notify"

            Column {
                id: column
                width: parent.width
                spacing: 8
                Repeater {
                    model: server.trackedNotifications
                    Bevel {
                        id: card
                        required property var modelData
                        readonly property bool critical: modelData.urgency === NotificationUrgency.Critical
                        width: column.width
                        height: body.height + 44
                        color: Theme.bg
                        light: critical ? Theme.amber : Theme.red
                        Timer {
                            running: !card.critical && !area.containsMouse
                            interval: card.modelData.expireTimeout > 0 ? card.modelData.expireTimeout : 6000
                            onTriggered: card.modelData.expire()
                        }
                        MouseArea {
                            id: area
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                Sound.play("key")
                                const main = Array.from(card.modelData.actions).find(a => a.identifier === "default")
                                if (main) main.invoke()
                                card.modelData.dismiss()
                            }
                        }
                        Rectangle {
                            x: 2; y: 2; width: parent.width - 4; height: 24
                            color: Theme.deep
                            Label { x: 8; width: parent.width - 34; anchors.verticalCenter: parent.verticalCenter; elide: Text.ElideRight; font.pixelSize: Theme.small; color: Theme.white; text: "▓ " + (card.modelData.appName || "СООБЩЕНИЕ") }
                            Label { anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } text: "×"; color: Theme.white }
                        }
                        Column {
                            id: body
                            x: 10; y: 34
                            width: parent.width - 20
                            spacing: 4
                            Label { width: parent.width; text: card.modelData.summary; color: Theme.white; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight }
                            Label { visible: text !== ""; width: parent.width; text: card.modelData.body.replace(/<[^>]*>/g, ""); wrapMode: Text.Wrap; maximumLineCount: 5; elide: Text.ElideRight; font.pixelSize: Theme.small }
                            Row {
                                spacing: 6
                                Repeater {
                                    model: Array.from(card.modelData.actions).filter(a => a.identifier !== "default")
                                    Btn { required property var modelData; text: modelData.text; onClicked: modelData.invoke() }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
