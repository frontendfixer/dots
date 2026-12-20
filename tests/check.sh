#!/usr/bin/env bash
# █   ▄▀█ █▄▀ █▀ █░█ █▀▄▀█ █ █▄▀ ▄▀█ █▄░█ ▀█▀ ▄▀█
# █▄▄ █▀█ █░█ ▄█ █▀█ █░▀░█ █ █░█ █▀█ █░▀█ ░█░ █▀█
# Lakshmikanta Patra · https://github.com/frontendfixer/dots

set -euo pipefail
cd "$(dirname "$0")/.."
shopt -s globstar
for script in .bashrc .aliases .zsh/env *.sh omarchy/*.sh installers/*.sh scripts/*.sh tests/*.sh .scripts/**/*.sh .config/**/*.sh; do
    bash -n "$script"
done
for script in .zshrc .aliases .zsh/env .zsh/zsh-keybinding; do
    zsh -fn "$script"
done
shellcheck --severity=warning tests/check.sh *.sh scripts/*.sh installers/*.sh omarchy/*.sh
shellcheck --shell=bash --severity=warning .bashrc .aliases .zsh/env
shellcheck --shell=bash --severity=error .scripts/**/*.sh .config/**/*.sh
for file in .config/hypr/**/*.lua omarchy/home/.config/hypr/*.lua; do
    luac -p "$file"
done
python3 tests/validate.py
python3 tests/recovery.py

work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
export HOME="$work/test home" TERM=xterm-256color
export XDG_CONFIG_HOME="$HOME/.config" XDG_CACHE_HOME="$HOME/.cache" XDG_DATA_HOME="$HOME/.local/share"
unset ZDOTDIR STARSHIP_CONFIG STARSHIP_SHELL
mkdir -p "$HOME"
for profile in omarchy arch fedora debian; do
    ./install.sh "--$profile" --dry-run > "$work/plan"
    grep -q '.config/starship.toml' "$work/plan"
    grep -q 'sudo ' "$work/plan"
    ./install.sh "--$profile" --dev-tools --dry-run > "$work/plan"
    grep -q 'platform-tools' "$work/plan"
done
[[ ! -e "$HOME/.config" && ! -e "$HOME/.local" ]]
echo original > "$HOME/.bashrc"
./omarchy/restore.sh --shell-only --apply > "$work/log"
grep -qx original "$HOME"/.local/state/dots/before-*/home/.bashrc
cmp .config/starship.toml "$HOME/.config/starship.toml"
[[ ! -d "$HOME/.config/hypr" ]]
./restore.sh --omarchy --shell --apply | grep '0 of'
bash --noprofile -ic 'alias gst && declare -F extract && declare -F up && [[ $EDITOR == nvim ]]'
zsh -ic 'alias gst && whence -w extract up _zsh_highlight _zsh_autosuggest_start && [[ $EDITOR == nvim ]]'
./install.sh --omarchy --config-only --apply > "$work/log"
test -x "$HOME/.config/omarchy/hooks/theme-set.d/omazed"
test -e "$HOME/.config/hypr/omacontrol.lua"
mkdir -p "$HOME/.config/omarchy/themes/personal"
echo custom > "$HOME/.config/omarchy/themes/personal/colors.toml"
echo local > "$HOME/.aliases"
echo private > "$HOME/.env"
./backup.sh --omarchy > "$work/log"
snapshots=("$HOME"/.local/state/dots/snapshot-*)
snapshot=${snapshots[0]}
[[ ! -e "$snapshot/home/.env" && -e "$snapshot/home/.aliases" ]]
[[ $(stat -c %a "$snapshot") == 700 ]]
echo modified > "$HOME/.aliases"
echo new > "$HOME/.config/omarchy/themes/personal/colors.toml"
./restore.sh --from "$snapshot" --apply > "$work/log"
grep -qx local "$HOME/.aliases"
grep -qx custom "$HOME/.config/omarchy/themes/personal/colors.toml"
./status.sh --from "$snapshot" | grep '0 of'
mkdir "$work/redirect" "$work/fresh"
ln -s "$work/redirect" "$work/fresh/.config"
if HOME="$work/fresh" ./restore.sh --omarchy --apply > "$work/log" 2>&1; then
    echo "Unexpectedly followed a redirected config path" >&2
    exit 1
fi
[[ ! -e "$work/redirect/starship.toml" && ! -e "$work/fresh/.bashrc" ]]
for profile in arch fedora debian; do
    HOME="$work/$profile" ./restore.sh "--$profile" --apply > "$work/log"
    HOME="$work/$profile" ./status.sh "--$profile" | grep '0 of'
    [[ ! -e "$work/$profile/.config/omarchy" ]]
    if [[ $profile == arch ]]; then
        test -f "$work/$profile/.config/hypr/hyprland.lua"
    else
        test -f "$work/$profile/.config/qtile/config.py"
    fi
done
for profile in omarchy arch fedora debian; do
    target="$work/qtile-$profile"
    HOME="$target" ./restore.sh "--$profile" --qtile --apply > "$work/log"
    test -x "$target/.config/qtile/autostart.sh"
    test -f "$target/.config/picom/picom.conf"
    test -f "$target/.config/dunst/dunstrc"
    test -f "$target/.xscreensaver"
    test -x "$target/.scripts/rofiemoji.sh"
    test ! -e "$target/.config/hypr"
    python3 -B "$target/.config/qtile/colors.py"
    python3 -m compileall -q "$target/.config/qtile"
done
HOME="$work/qtile-omarchy" ./backup.sh --omarchy > "$work/log"
test -f "$work/qtile-omarchy"/.local/state/dots/snapshot-*/home/.config/qtile/config.py
python3 tests/file_actions.py "$work/arch"
# Exercise the mobile installer with fake system tools. Never invoke real sudo.
mkdir "$work/bin"
cat > "$work/bin/sudo" <<'STUB'
#!/bin/sh
echo "$@" >> "$HOME/packages.log"
STUB
printf '#!/bin/sh\nexit 0\n' > "$work/bin/omarchy"
chmod +x "$work/bin/"*
python3 - "$work/tools.zip" <<'PYTHON'
import sys
import zipfile
with zipfile.ZipFile(sys.argv[1], "w") as archive:
    script = zipfile.ZipInfo("cmdline-tools/bin/sdkmanager")
    script.external_attr = 0o100755 << 16
    archive.writestr(script, '#!/bin/sh\necho "$@" > "$HOME/android.log"\n')
PYTHON
(
    export PATH="$work/bin:/usr/bin:/bin" ANDROID_HOME="$HOME/Android/Sdk" ANDROID_TOOLS_ZIP="$work/tools.zip"
    # Some hosts already provide sdkmanager. Avoid running it in a test.
    if ! command -v sdkmanager >/dev/null; then
        ./install.sh --omarchy --dev-tools --apply > "$work/log"
        grep -q jdk17-openjdk "$HOME/packages.log"
        grep -q platform-tools "$HOME/android.log"
    fi
)
echo "Profile and restore tests passed"
