pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// CPU, memory, network, uptime and the active keyboard layout.
Singleton {
    id: root
    property real cpu: 0
    property real mem: 0
    property real memTotal: 0
    property string uptime: ""
    property string net: "НЕТ"
    property bool online: false
    property string layout: ""
    property var before: [0, 0]
    readonly property var layouts: (Quickshell.env("XKB_DEFAULT_LAYOUT") || "us").split(",")

    function sample() {
        stat.reload(); memory.reload(); up.reload()
        const t = stat.text().split("\n")[0].trim().split(/\s+/).slice(1, 9).map(Number)
        const total = t.reduce((a, b) => a + b, 0), idle = t[3] + t[4]
        if (total > before[0] && before[0] > 0)
            cpu = Math.max(0, Math.min(1, 1 - (idle - before[1]) / (total - before[0])))
        before = [total, idle]

        const field = name => Number((memory.text().match(new RegExp(name + ":\\s+(\\d+)")) || [0, 0])[1])
        memTotal = field("MemTotal") / 1048576
        if (memTotal > 0)
            mem = 1 - field("MemAvailable") / field("MemTotal")

        const s = Math.floor(Number(up.text().split(" ")[0]))
        const d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60)
        uptime = (d ? d + " д " : "") + h + " ч " + m + " мин"
    }

    FileView { id: stat; path: "/proc/stat"; blockAllReads: true }
    FileView { id: memory; path: "/proc/meminfo"; blockAllReads: true }
    FileView { id: up; path: "/proc/uptime"; blockAllReads: true }
    Timer { interval: 2000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.sample() }

    // nmcli tells when something changes, so nothing is polled
    Process {
        id: netQuery
        running: true
        command: ["nmcli", "-t", "-f", "TYPE,STATE,CONNECTION", "device"]
        stdout: StdioCollector {
            onStreamFinished: {
                const up = text.split("\n").map(l => l.split(":")).filter(p => p[1] === "connected" && /^(wifi|ethernet)$/.test(p[0]))
                const wifi = up.find(p => p[0] === "wifi")
                root.online = up.length > 0
                root.net = wifi ? wifi.slice(2).join(":") : up.length ? "КАБЕЛЬ" : "НЕТ"
            }
        }
    }
    Process {
        running: true
        command: ["nmcli", "monitor"]
        stdout: SplitParser { onRead: netDelay.restart() }
    }
    Timer { id: netDelay; interval: 500; onTriggered: netQuery.running = true }

    // The compositor does not report the layout, but it lights Scroll Lock for the second one (grp_led:scroll).
    Process {
        running: root.layouts.length > 1
        command: ["sh", "-c", "ls -d /sys/class/leds/*::scrolllock 2>/dev/null"]
        stdout: StdioCollector { onStreamFinished: root.leds = text.trim() ? text.trim().split("\n") : [] }
    }
    property var leds: []
    Instantiator {
        id: ledFiles
        model: root.leds
        FileView { required property string modelData; path: modelData + "/brightness"; blockAllReads: true; printErrors: false }
    }
    Timer {
        interval: 400
        repeat: true
        running: root.leds.length > 0
        onTriggered: {
            let second = false
            for (let i = 0; i < ledFiles.count; i++) {
                const file = ledFiles.objectAt(i)
                file.reload()
                if (Number(file.text()) > 0) second = true
            }
            root.layout = root.layouts[second ? 1 : 0].toUpperCase()
        }
    }
}
