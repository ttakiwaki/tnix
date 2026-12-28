------------------
---- MONITORS ----
------------------

-- See https://wiki.hypr.land/Configuring/Basics/Monitors/
hl.monitor({
    output   = "HDMI-A-1",
    mode     = "highrr",
    position = "auto",
    scale    = "auto",
})


-------------------
---- AUTOSTART ----
-------------------

-- See https://wiki.hypr.land/Configuring/Basics/Autostart/

hl.on("hyprland.start", function()
   hl.exec_cmd("pidof hyprlock || hyprlock --grace 0 --no-fade-in")
   hl.exec_cmd("quickshell")
   hl.exec_cmd("cava")
   hl.exec_cmd("ollama serve")
   hl.exec_cmd("fcitx5 -d")
   hl.exec_cmd("blueman-applet")
   hl.exec_cmd("wl-paste --watch cliphist store")
   hl.exec_cmd("awww-daemon")
   hl.exec_cmd("systemctl --user start hyprpolkitagent")
   hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE")
   hl.exec_cmd("systemctl --user start dictate.service")
   hl.exec_cmd("hyprctl setcursor macOS 24")
 end)


-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Environment-variables/

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("XCURSOR_THEME", "macOS")
hl.env("HYPRCURSOR_THEME", "macOS")

-- Nvidia Environment Variables

hl.env("LIBVA_DRIVER_NAME", "nvidia")
hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
hl.env("GBM_BACKEND", "nvidia-drm")
