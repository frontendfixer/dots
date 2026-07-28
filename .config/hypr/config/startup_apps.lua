-- Commands & Apps to be executed at launch

hl.on("hyprland.start", function()
	hl.exec_cmd("bash -c 'command -v numlockx >/dev/null && numlockx on'")

	hl.exec_cmd(
		"bash -c 'if command -v gammastep >/dev/null; then gammastep -O 4800 & elif command -v wlsunset >/dev/null; then wlsunset -T 4800 & fi'"
	)

	hl.exec_cmd(
		'bash -c \'command -v awww-daemon >/dev/null || exit 0; pidof awww-daemon >/dev/null 2>&1 || { awww-daemon & sleep 0.3; }; wall=$(find /usr/share/backgrounds/fantasy -type f | shuf -n1); [ -n "$wall" ] && awww img "$wall"\''
	)
end)
