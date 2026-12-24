//@ pragma UseQApplication
//@ pragma IconTheme Papirus
//@ pragma AppId anrox-settings
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic
//@ pragma Env QSG_RENDER_LOOP=basic
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root

    Component.onCompleted: {
        Ui.booting = Cfg.boot && Quickshell.env("ANROX_BOOT") === "1"
        if (!Ui.booting) Sound.humAllowed = true
    }

    Variants {
        model: Quickshell.screens
        Scope {
            id: perScreen
            required property var modelData
            Desktop { screen: perScreen.modelData }
            Panel { screen: perScreen.modelData }
            Crt { screen: perScreen.modelData }
        }
    }

    LazyLoader { active: Ui.booting; Boot {} }
    StartMenu {}       // stays loaded: it must take key presses the moment it opens
    LazyLoader { active: Ui.context !== null; ContextMenu {} }
    LazyLoader { active: Ui.calendar; CalendarBox {} }
    PowerBox {}
    LazyLoader { active: Ui.settings; SettingsWindow {} }
    LazyLoader { active: Ui.leaving !== ""; Leaving {} }
    Notifications {}
    Osd {}

    // relay clicks when windows open and close
    Connections {
        target: ToplevelManager.toplevels
        function onObjectInsertedPost() { if (!Ui.booting) Sound.play("open", 0.7) }
        function onObjectRemovedPost() { if (!Ui.leaving) Sound.play("close", 0.7) }
    }

    IpcHandler {
        target: "shell"
        function menu(): void { if (!Ui.booting) Ui.menu = !Ui.menu }
        function settings(): void { Ui.settings = !Ui.settings }
        function power(): void { Ui.power = !Ui.power }
        function calendar(): void { Ui.calendar = !Ui.calendar }
        function crt(): void { Cfg.crt = (Cfg.crt + 1) % 3; Sound.play("key") }
    }
}
