#!/bin/sh
# █   ▄▀█ █▄▀ █▀ █░█ █▀▄▀█ █ █▄▀ ▄▀█ █▄░█ ▀█▀ ▄▀█
# █▄▄ █▀█ █░█ ▄█ █▀█ █░▀░█ █ █░█ █▀█ █░▀█ ░█░ █▀█
# Lakshmikanta Patra · https://github.com/frontendfixer/dots

set -eu
cache=${XDG_CACHE_HOME:-"$HOME/.cache"}/emojis.txt
if [ "$#" -gt 0 ]; then
    emoji=$(printf '%s\n' "$1" | awk 'NR == 1 {print $1}')
    if [ -n "${WAYLAND_DISPLAY:-}" ] && command -v wl-copy >/dev/null; then
        printf %s "$emoji" | wl-copy
    else
        printf %s "$emoji" | xsel -bi
    fi
    exit 0
fi
if [ ! -s "$cache" ]; then
    mkdir -p "$(dirname "$cache")"
    tmp=$(mktemp "$cache.XXXXXXXX")
    trap 'rm -f -- "$tmp"' EXIT
    curl -fsSL --compressed https://www.unicode.org/Public/emoji/13.1/emoji-test.txt -o "$tmp"
    sed -nE 's/^.+fully-qualified\s+#\s(\S+) E[0-9.]+ /\1 /p' "$tmp" > "$cache"
fi
cat "$cache"
