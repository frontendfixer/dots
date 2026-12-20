# Omarchy desktop

```text
█   ▄▀█ █▄▀ █▀ █░█ █▀▄▀█ █ █▄▀ ▄▀█ █▄░█ ▀█▀ ▄▀█
█▄▄ █▀█ █░█ ▄█ █▀█ █░▀░█ █ █░█ █▀█ █░▀█ ░█░ █▀█
```
[Lakshmikanta Patra · frontendfixer/dots](https://github.com/frontendfixer/dots)


Captured on Omarchy 4.6.1-1. Start with the [main guide](../README.md).
Run these commands from the repository root on an existing Omarchy desktop.

```bash
./backup.sh --omarchy
./omarchy/restore.sh --shell-only
./omarchy/restore.sh --apply
```

The second command previews the shell. The third restores **all** managed
Omarchy files. Add `--shell-only` to the third command for just the shell.
Use `./install.sh --omarchy --apply` when you also need packages.

The shell and Starship files live at the repository root and under
`.config/starship.toml`. The overrides in `home/` include the three-finger
gesture, shortcuts, monitor scaling, bar, dock, clock and theme scheduler,
Neovim overrides, Zed settings, and Notes and WhatsApp launchers.

Review [monitor settings](home/.config/hypr/monitors.lua) for your hardware.
The Android environment uses `${HOME}/Android/Sdk`. Adjust it for a custom SDK.
The Zed theme hook uses omazed. Install Netspeed, Notification Center,
Lock Explorer and Cursor Accent through the Shell Plugins menu if you use
those widgets. Log out and back in, then check `hyprctl configerrors`,
the bar and your monitor layout.
