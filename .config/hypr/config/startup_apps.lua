-- █   ▄▀█ █▄▀ █▀ █░█ █▀▄▀█ █ █▄▀ ▄▀█ █▄░█ ▀█▀ ▄▀█
-- █▄▄ █▀█ █░█ ▄█ █▀█ █░▀░█ █ █░█ █▀█ █░▀█ ░█░ █▀█
-- Lakshmikanta Patra · https://github.com/frontendfixer/dots

-- Commands & Apps to be executed at launch

hl.on("hyprland.start", function()
	hl.exec_cmd("bash -c 'command -v numlockx >/dev/null && numlockx on'")

	hl.exec_cmd(
		"bash -c 'if command -v gammastep >/dev/null; then gammastep -O 4800 & elif command -v wlsunset >/dev/null; then wlsunset -T 4800 & fi'"
	)

    hl.exec_cmd("bash -c 'pidof waybar >/dev/null || waybar'")
    hl.exec_cmd("bash -c 'pidof swaync >/dev/null || swaync'")
    hl.exec_cmd("bash -c 'pidof hypridle >/dev/null || hypridle'")
    hl.exec_cmd("bash -c 'pidof awww-daemon >/dev/null || awww-daemon &'")
    hl.exec_cmd([[bash -c 'wall=$(find "$HOME/.background" -type f | shuf -n1)
        for attempt in {1..20}; do
            awww query >/dev/null 2>&1 && break
            sleep 0.1
        done
        [ -n "$wall" ] && awww img "$wall"']])
end)
