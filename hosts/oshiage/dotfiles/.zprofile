# Auto-start Hyprland on tty1 login (locks immediately via hyprlock in startup.lua).
if [[ -z "${DISPLAY:-}" && -z "${WAYLAND_DISPLAY:-}" && "${XDG_VTNR:-}" == "1" ]]; then
    exec /usr/bin/start-hyprland
fi
