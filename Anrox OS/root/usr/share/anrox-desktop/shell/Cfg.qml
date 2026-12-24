pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// User settings, kept in ~/.config/anrox/settings.json.
Singleton {
    id: root
    property alias crt: data.crt            // 0 off, 1 still scanlines, 2 with motion
    property alias effects: data.effects    // volume of interface sounds, 0..1
    property alias hum: data.hum            // volume of the background loop, 0..1
    property alias boot: data.boot          // show the boot screen at login
    property alias sysinfo: data.sysinfo    // system summary on the desktop
    property alias seconds: data.seconds    // seconds in the panel clock

    FileView {
        path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/anrox/settings.json"
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: data
            property int crt: 2
            property real effects: 0.6
            property real hum: 0.3
            property bool boot: true
            property bool sysinfo: true
            property bool seconds: true
        }
    }
}
