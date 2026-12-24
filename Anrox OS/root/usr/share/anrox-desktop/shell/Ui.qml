pragma Singleton
import QtQuick
import Quickshell

// What is open right now, and how programs are started.
Singleton {
    id: root
    property bool booting: false
    property bool menu: false
    property bool power: false
    property bool settings: false
    property bool calendar: false
    property var context: null      // where the desktop menu is open: { screen, x, y }
    signal refreshDesktop()
    property string leaving: ""     // "", "poweroff", "reboot", "logout"

    onMenuChanged: { Sound.play(menu ? "menu" : "hover"); if (menu) calendar = false }
    onPowerChanged: if (power) { menu = false; Sound.play("error", 0.7) }
    onCalendarChanged: if (calendar) menu = false

    function run(command) {
        menu = false
        Sound.play("disk")
        Quickshell.execDetached(command)
    }

    function launch(entry) {
        const command = Array.from(entry.command)
        menu = false
        Sound.play("disk")
        Quickshell.execDetached({
            command: entry.runInTerminal ? ["anrox-term", "-e", ...command] : command,
            workingDirectory: entry.workingDirectory || Quickshell.env("HOME")
        })
    }

    function leave(how) {
        menu = false
        power = false
        leaving = how
    }
}
