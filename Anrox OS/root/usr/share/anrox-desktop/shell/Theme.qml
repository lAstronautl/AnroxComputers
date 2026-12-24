pragma Singleton
import QtQuick
import Quickshell

// Palette of the site: themes/_anco.scss and the red phosphor of the console page.
Singleton {
    readonly property color bg: "#050000"
    readonly property color panel: "#0d0d0d"
    readonly property color line: "#3a1414"
    readonly property color deep: "#620505"
    readonly property color red: "#9e0000"
    readonly property color bright: "#d21e1e"
    readonly property color text: "#ff6b6b"
    readonly property color accent: "#f05a5a"
    readonly property color dim: "#b45a5a"
    readonly property color white: "#fff1f1"
    readonly property color amber: "#ffb000"
    readonly property color green: "#5dff95"
    readonly property string font: "Terminus (TTF)"
    readonly property int size: 16
    readonly property int small: 14
    readonly property int panelHeight: 36
}
