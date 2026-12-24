#!/bin/bash
# Runs the whole session on an invisible screen, away from the real desktop, and takes screenshots.
# usage: test-headless.sh <start|run 'command'|shot name|log|stop>   (on the Debian machine)
base=$HOME/anrox-test
export ANROX_TEST=1 LABWC_UPDATE_ACTIVATION_ENV=0
lib=$base/labwc/usr
case "$1" in
start)
    "$0" stop
    # nothing is shared with the real session: own runtime dir, config, cache and D-Bus
    mkdir -p "$base/config" "$base/cache" "$base/shots"
    mkdir -p -m 700 "$base/run"
    cp ~/.config/user-dirs.dirs "$base/config/" 2>/dev/null
    # a private audio server with a virtual speaker: sounds are real but never reach the hardware
    mkdir -p "$base/config/pipewire/pipewire.conf.d" "$base/config/wireplumber/wireplumber.conf.d"
    cat >"$base/config/pipewire/pipewire.conf.d/null.conf" <<F
context.objects = [ { factory = adapter args = { factory.name = support.null-audio-sink node.name = anrox_test
    node.description = "Test" media.class = Audio/Sink audio.position = [ FL FR ] monitor.channel-volumes = true } } ]
F
    cat >"$base/config/wireplumber/wireplumber.conf.d/nohw.conf" <<F
wireplumber.profiles = { main = { monitor.alsa = disabled, monitor.alsa-midi = disabled, monitor.bluez = disabled, monitor.bluez-midi = disabled, monitor.libcamera = disabled, monitor.v4l2 = disabled } }
F
    for d in pipewire wireplumber; do
        env -u DBUS_SESSION_BUS_ADDRESS WLR_BACKENDS=headless XDG_CONFIG_HOME="$base/config" XDG_STATE_HOME="$base/cache" \
            XDG_RUNTIME_DIR="$base/run" setsid $d >"$base/$d.log" 2>&1 </dev/null &
        sleep 0.4
    done
    # its own D-Bus, config and fontconfig
    cat >"$base/fonts.conf" <<F
<?xml version="1.0"?><fontconfig><include>/etc/fonts/fonts.conf</include><dir>$base/fonts</dir></fontconfig>
F
    env -u WAYLAND_DISPLAY -u DISPLAY PATH="$lib/bin:$PATH" LD_LIBRARY_PATH="$lib/lib/x86_64-linux-gnu" \
        XDG_CONFIG_HOME="$base/config" XDG_CACHE_HOME="$base/cache" XDG_RUNTIME_DIR="$base/run" FONTCONFIG_FILE="$base/fonts.conf" \
        WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 LANG=ru_RU.UTF-8 \
        setsid dbus-run-session -- "$base/root/usr/share/anrox-desktop/bin/anrox-session" -s \
        "sh -c 'env -0 >$base/env; wlr-randr --output HEADLESS-1 --custom-mode 1366x768'" \
        >"$base/log" 2>&1 </dev/null &
    ;;
run) while IFS= read -r -d '' v; do export "$v"; done <"$base/env"; eval "$2" ;;
shot) while IFS= read -r -d '' v; do export "$v"; done <"$base/env"; grim "$base/shots/$2.png" ;;
log) cat "$base/log" ;;
stop)
    # only processes that carry the test marker in their environment
    for round in TERM KILL; do
        for p in $(pgrep -u "$(id -u)"); do
            [ "$p" != $$ ] && [ "$p" != $PPID ] && ! grep -qa test-headless "/proc/$p/cmdline" 2>/dev/null &&
                grep -qzs '^WLR_BACKENDS=headless' "/proc/$p/environ" && kill -$round "$p" 2>/dev/null
        done
        sleep 0.7
    done
    rm -f "$base/env"
    ;;
esac
