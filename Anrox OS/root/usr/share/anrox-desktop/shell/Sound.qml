pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property string dir: Quickshell.env("ANROX_ROOT") + "/sounds/"
    readonly property string sink: Quickshell.env("ANROX_SINK") || ""
    readonly property bool muted: Quickshell.env("ANROX_MUTE") === "1"
    property bool humAllowed: false     // the loop joins in after the boot screen
    property real lastSoft: 0
    property real humVolume: 0

    function play(name, gain) {
        if (muted || Cfg.effects <= 0)
            return
        const volume = Math.min(1, Cfg.effects * (gain ?? 1)).toFixed(2)
        Quickshell.execDetached(["pw-play", "--volume", volume, ...(sink ? ["--target", sink] : []), dir + name + ".wav"])
    }

    // hover and typing clicks: rate-limited, every one is a separate process
    function soft(name, gap) {
        const now = Date.now()
        if (now - lastSoft < (gap ?? 110))
            return
        lastSoft = now
        play(name)
    }

    // a dragged volume slider would restart the stream dozens of times: wait until it settles
    Timer { id: settle; interval: 350; onTriggered: root.humVolume = Cfg.hum }
    Connections { target: Cfg; function onHumChanged() { settle.restart() } }
    onHumAllowedChanged: humVolume = Cfg.hum
    onHumVolumeChanged: if (loop.running) loop.running = false

    Process {
        id: loop
        command: ["anrox-loop", root.humVolume.toFixed(2)]
    }

    // starts the loop and brings it back after a volume change or an audio server restart
    Timer {
        interval: 700
        repeat: true
        running: root.humAllowed && !root.muted && root.humVolume > 0 && !loop.running
        onTriggered: loop.running = true
    }
}
