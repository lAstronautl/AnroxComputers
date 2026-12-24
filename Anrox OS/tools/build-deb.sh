#!/bin/bash
# Builds anrox-desktop_<version>_all.deb next to the project folder's root. Needs only dpkg-deb.
set -e
version=1.0.8
here=$(cd "$(dirname "$0")/.." && pwd)
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
cp -r "$here/root/." "$stage/"
mkdir -p "$stage/DEBIAN" "$stage/usr/bin" "$stage/usr/share/doc/anrox-desktop"
for cmd in anrox-session anrox-term anrox-ctl; do ln -s "../share/anrox-desktop/bin/$cmd" "$stage/usr/bin/$cmd"; done
cp "$here/README.md" "$stage/usr/share/doc/anrox-desktop/"
find "$stage" -type d -exec chmod 755 {} +
find "$stage" -type f -exec chmod 644 {} +
chmod 755 "$stage"/usr/share/anrox-desktop/bin/*
cat >"$stage/DEBIAN/control" <<F
Package: anrox-desktop
Version: $version
Architecture: all
Maintainer: AnroxComputers <anrox@localhost>
Installed-Size: $(du -sk "$stage/usr" | cut -f1)
Section: x11
Priority: optional
Depends: labwc, xwayland, foot, fonts-terminus, papirus-icon-theme, adwaita-icon-theme, pipewire-bin, wireplumber, network-manager, swaylock, swayidle, grim, slurp, wl-clipboard, libnotify-bin, xdg-utils, xdg-user-dirs, libglib2.0-bin, dbus
Recommends: xdg-desktop-portal-gtk, xdg-desktop-portal-wlr, lxqt-policykit, nautilus, gnome-control-center, gnome-system-monitor
Description: ANROX OS session
 A red-on-black desktop in the look of an old terminal: boot screen, panel,
 start menu, CRT effects and PC sounds. Installs next to other desktops.
 Needs Quickshell 0.3 or newer (the qs command), which Debian 13 does not package.
F
cat >"$stage/DEBIAN/postinst" <<'F'
#!/bin/sh
set -e
if [ "$1" = configure ] && ! command -v qs >/dev/null && [ ! -x /usr/local/bin/qs ]; then
    echo "anrox-desktop: Quickshell (qs) is not installed, the session will not start without it: https://quickshell.org" >&2
fi
# login screen: refresh its settings; versions 1.0.5-1.0.7 kept a systemd drop-in that Debian's greeter never reads
gdm=$(getent passwd Debian-gdm | cut -d: -f6)
[ -z "$gdm" ] || rm -rf "$gdm/.config/systemd/user/org.gnome.Shell@wayland.service.d"
[ "$1" != configure ] || [ ! -x /usr/share/gdm/generate-config ] || /usr/share/gdm/generate-config || true
F
cat >"$stage/DEBIAN/postrm" <<'F'
#!/bin/sh
set -e
[ "$1" != remove ] || [ ! -x /usr/share/gdm/generate-config ] || /usr/share/gdm/generate-config || true
F
chmod 755 "$stage/DEBIAN/postinst" "$stage/DEBIAN/postrm"
dpkg-deb --root-owner-group -Zxz -b "$stage" "$here/anrox-desktop_${version}_all.deb"
