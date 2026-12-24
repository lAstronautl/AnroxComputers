import QtQuick
import Quickshell
import Quickshell.Wayland

// The glass of the monitor. The still part is one surface that never repaints; motion lives in small
// separate surfaces, so a weak GPU recomposes a strip instead of the whole screen.
Scope {
    id: root
    required property var screen
    readonly property bool covered: ToplevelManager.toplevels.values.some(t => t.fullscreen)
    readonly property bool moving: Cfg.crt > 1 && !covered && !Ui.booting

    component Glass: PanelWindow {
        screen: root.screen
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        mask: Region {}
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "anrox-crt"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    }

    LazyLoader {
        active: Cfg.crt > 0 && !root.covered
        Glass {
            anchors { top: true; bottom: true; left: true; right: true }
            Image { anchors.fill: parent; source: "assets/scanlines.png"; fillMode: Image.Tile; smooth: false }
            Image { anchors.fill: parent; source: "assets/vignette.png" }
        }
    }

    // the bright band that rolls down now and then
    property bool rolling: false
    Timer { interval: 16000; repeat: true; running: root.moving; onTriggered: root.rolling = true }
    LazyLoader {
        active: root.rolling && root.moving
        Glass {
            id: band
            property int pos: -120
            anchors { top: true; left: true; right: true }
            implicitHeight: 120
            margins.top: pos
            Timer {
                interval: 40; running: true; repeat: true
                onTriggered: { band.pos += 14; if (band.pos > root.screen.height) root.rolling = false }
            }
            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop { position: 0; color: "#00f05a5a" }
                    GradientStop { position: 0.5; color: "#16f05a5a" }
                    GradientStop { position: 1; color: "#00f05a5a" }
                }
            }
        }
    }

    // short bursts of interference
    property bool glitch: false
    Timer {
        id: nextGlitch
        interval: 9000; running: root.moving; repeat: true
        onTriggered: { root.glitch = true; interval = 7000 + Math.random() * 14000 }
    }
    Timer { interval: 170; running: root.glitch; onTriggered: root.glitch = false }
    LazyLoader {
        active: root.glitch && root.moving
        Glass {
            anchors { top: true; left: true; right: true }
            implicitHeight: 46
            margins.top: Math.random() * (root.screen.height - 60)
            Rectangle { anchors.fill: parent; color: "#24ff4646" }
            Image { width: parent.width; height: 12; y: 8; source: "assets/noise.png"; fillMode: Image.Tile; smooth: false }
            Rectangle { width: parent.width; height: 2; y: 30; color: "#70f05a5a" }
        }
    }
}
