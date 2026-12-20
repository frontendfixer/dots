# My Omarchy customizations

Captured from Omarchy 4.6.1-1. The files under `home/` are the local
customizations identified on this machine. They include Hyprland bindings,
gestures and monitor settings, the custom clock and theme scheduler, the bar
and dock layout, terminal and shell edits, Neovim overrides, Zed settings,
and the Notes and WhatsApp launchers.

Before formatting, save this repo and your personal files, unpushed projects,
credentials, browser or app data, and any local database exports to a separate
private backup. The Bash snapshot omits the live Stitch API key.

## Restore

From the repo root on a fresh Omarchy desktop, run the preview first.

```bash
./omarchy/restore.sh
./omarchy/restore.sh --apply
```

The script saves replaced files under the printed backup directory. Log out
and back in, then check `hyprctl configerrors` and the bar layout. Review
`home/.config/hypr/monitors.lua` for other hardware and
`home/.config/environment.d/android-sdk.conf` if the username or SDK location
changed.

The saved shell layout references the third-party Netspeed, Notification Center,
Lock Explorer and Cursor Accent plugins. Install the ones you want through
Omarchy's Shell Plugins menu, or remove their entries from `shell.json`.
Install `omazed` if using the Zed theme hook. The interactive Bash setup
switches to Zsh when available. The Zsh keybindings load if you copy the
repo's existing `.zsh/zsh-keybinding` to your home directory.
