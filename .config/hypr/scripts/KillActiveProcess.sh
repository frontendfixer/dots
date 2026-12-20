#!/usr/bin/env bash
# █   ▄▀█ █▄▀ █▀ █░█ █▀▄▀█ █ █▄▀ ▄▀█ █▄░█ ▀█▀ ▄▀█
# █▄▄ █▀█ █░█ ▄█ █▀█ █░▀░█ █ █░█ █▀█ █░▀█ ░█░ █▀█
# Lakshmikanta Patra · https://github.com/frontendfixer/dots

# Get id of an active window
active_pid=$(hyprctl activewindow | grep -o 'pid: [0-9]*' | cut -d' ' -f2)

# Close active window
[[ $active_pid =~ ^[1-9][0-9]+$ ]] && kill "$active_pid"
