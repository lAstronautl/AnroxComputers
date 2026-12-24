import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pipewire

// Volume indicator, shown whoever changed the volume.
Scope {
    id: root
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink ? sink.audio : null
    property bool shown: false
    property bool armed: false      // the first values after start-up are not changes
    PwObjectTracker { objects: root.sink ? [root.sink] : [] }
    Timer { interval: 4000; running: true; onTriggered: root.armed = true }
    Timer { id: hide; interval: 1400; onTriggered: root.shown = false }
    Connections {
        target: root.audio
        function onVolumeChanged() { root.show() }
        function onMutedChanged() { root.show() }
    }
    function show() {
        if (!armed || Ui.booting) return
        shown = true
        hide.restart()
        Sound.soft("volume", 90)
    }

    LazyLoader {
        active: root.shown && root.audio !== null
        PanelWindow {
            anchors.bottom: true
            margins.bottom: 60
            implicitWidth: 330
            implicitHeight: 70
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            mask: Region {}
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "anrox-osd"
            Bevel {
                anchors.fill: parent
                color: Theme.bg
                Label { x: 14; y: 10; text: "ГРОМКОСТЬ"; color: Theme.dim }
                Label {
                    anchors.right: parent.right; anchors.rightMargin: 14; y: 10
                    text: root.audio.muted ? "ВЫКЛ" : Math.round(root.audio.volume * 100) + "%"
                    color: root.audio.muted ? Theme.amber : Theme.white
                }
                Meter { x: 14; y: 36; value: root.audio.muted ? 0 : root.audio.volume; blocks: 20; blockWidth: 13; blockHeight: 20 }
            }
        }
    }
}
