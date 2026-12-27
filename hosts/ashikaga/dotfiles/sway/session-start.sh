#!/bin/sh

dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP=sway
if ! awww query >/dev/null 2>&1; then
    awww-daemon &
fi
quickshell &
exec wl-paste --watch cliphist store
