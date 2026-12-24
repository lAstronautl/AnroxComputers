#!/bin/bash
# Interaction checks inside the running test session (see test-headless.sh run). Steps: input, leave, load
export LD_LIBRARY_PATH=$HOME/anrox-test/labwc/usr/lib/x86_64-linux-gnu
cd "$HOME/anrox-test" || exit
shot() { grim "shots/$1.png"; }
ticks() { awk '{print $14+$15}' "/proc/$1/stat"; }
load() { # average CPU of the shell and the compositor over $2 seconds
    q=$(pgrep -f "^qs -p $ANROX_ROOT") l=$(pgrep -f "^labwc -C $ANROX_ROOT")
    a=$(ticks "$q") b=$(ticks "$l"); sleep "$2"
    echo "$1: shell $((($(ticks "$q") - a) / $2))% of a core, labwc $((($(ticks "$l") - b) / $2))%, shell memory $(($(awk '/^Pss:/{print $2}' "/proc/$q/smaps_rollup") / 1024)) MB"
}
for step in "$@"; do case $step in
input)
    wtype -k Super_L; sleep 0.35; wtype "терм"; sleep 0.9; shot k-search
    wtype -k Return; sleep 1.6
    wtype "echo ПРОВЕРКА" -k Return; sleep 0.4
    wlrctl pointer move -2000 -2000; wlrctl pointer move 200 560; wlrctl pointer click right; sleep 0.9; shot k-context
    wlrctl pointer click left; sleep 0.3
    anrox-ctl volume 30%-; sleep 0.6; shot k-osd; anrox-ctl volume mute; sleep 0.4; wpctl get-volume @DEFAULT_AUDIO_SINK@; anrox-ctl volume mute
    wlrctl pointer move -2000 -2000; wlrctl pointer move 66 420; wlrctl pointer click left; wlrctl pointer click left; sleep 1.5; shot k-doubleclick
    ;;
leave)
    qs -p "$ANROX_ROOT/shell" ipc call shell power; sleep 1.5; wtype -k Down; sleep 0.4; shot k-off0; wtype -k Return; sleep 0.8; shot k-off1; sleep 1.3; shot k-off2; sleep 1.2; shot k-off3
    ;;
load) load "idle, full CRT effect" 20 ;;
apps) gnome-terminal 2>/dev/null & sleep 3; shot k-gterm; anrox-ctl settings; sleep 1.2; shot k-settings ;;
lock) anrox-ctl lock; sleep 1.5; shot k-lock; wtype x; sleep 0.3; shot k-lock2; pkill -f '^swaylock -f -c 050000' ;;
esac; done
