-- Commands & Apps to be executed at launch

hl.on("hyprland.start", function()
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
    hl.exec_cmd("systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
    hl.exec_cmd("gnome-keyring-daemon --start")

    hl.exec_cmd("systemctl --user start hyprpolkitagent")
    hl.exec_cmd("waybar")
    hl.exec_cmd("nm-applet --indicator")
    hl.exec_cmd("swaync")
    hl.exec_cmd(
        "bash -c 'command -v awww-daemon >/dev/null || exit 0; "
            .. "pidof awww-daemon >/dev/null 2>&1 || { awww-daemon & sleep 0.3; }; "
            .. "wall=$(find /usr/share/backgrounds/fantasy -type f 2>/dev/null | shuf -n1); "
            .. "[ -n \"$wall\" ] && awww img \"$wall\"'"
    )

    hl.exec_cmd("bash -c 'command -v numlockx >/dev/null && numlockx on'")
    hl.exec_cmd(
        "bash -c 'if command -v gammastep >/dev/null; then gammastep -O 4800 &"
            .. " elif command -v wlsunset >/dev/null; then wlsunset -T 4800 &"
            .. " fi'"
    )

    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")

    hl.exec_cmd("pidof hypridle || hypridle -q")
    hl.exec_cmd("pypr")
end)
