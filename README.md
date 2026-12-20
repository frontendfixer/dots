# Lakshmi’s dotfiles

```text
█   ▄▀█ █▄▀ █▀ █░█ █▀▄▀█ █ █▄▀ ▄▀█ █▄░█ ▀█▀ ▄▀█
█▄▄ █▀█ █░█ ▄█ █▀█ █░▀░█ █ █░█ █▀█ █░▀█ ░█░ █▀█
```
[Lakshmikanta Patra · frontendfixer/dots](https://github.com/frontendfixer/dots)


I use Qtile on X11 and Hyprland on Wayland. These dotfiles cover Omarchy,
standalone Arch, Fedora and Debian, with Zsh, Starship, Kitty, Foot, Neovim and Zed.

## First run

Start from a Git checkout as your regular user with Git and Python 3.11+
installed. Run the following commands from the checkout. Preview first,
especially on a machine with existing Hyprland settings.

```bash
./status.sh --omarchy
./backup.sh --omarchy
./install.sh --omarchy --dry-run
./install.sh --omarchy --apply
```

The installer assumes an existing Linux installation. It prints the exact
package command, lets the package manager ask for approval, then applies
the selected dotfiles. Only package operations use sudo. Install and restore
default to preview. Omit the profile to detect it from the host.

| Profile | Desktop files | Packages |
| --- | --- | --- |
| `--omarchy` | [Omarchy overrides](omarchy/README.md), clock, theme scheduler, bar, dock and launchers | pacman on an existing Omarchy desktop |
| `--arch` | Standalone Hyprland, Waybar, SwayNC, UWSM and wallpapers | pacman |
| `--fedora` | Qtile, Rofi, Dunst, Picom and XScreenSaver | DNF |
| `--debian` | Qtile, Rofi, Dunst, Picom and XScreenSaver | APT |

The old distro installers have been retired. These profiles leave bootloader,
network, power, login manager and system services under your control. Review package
names for your release in [packages/profiles.toml](packages/profiles.toml).
The smaller Fedora and Debian package lists omit some tools, including Zed,
Bun and fnm. Debian also omits Starship. Shell integrations load when installed.

## Choose components

Without component flags, install includes shell, terminal, editors and
desktop, plus the Android environment file. Development packages are opt-in.
Combine component flags to install just those groups.

```bash
./install.sh --shell --terminal --apply
./install.sh --editors --desktop --apply
./install.sh --arch --desktop --config-only --dry-run
./restore.sh --qtile --dry-run
./install.sh --arch --desktop --qtile --dry-run
./install.sh --cli --javascript --apply
./install.sh --dev-tools --dry-run
```

- `--shell` includes Bash, Zsh, aliases, completion, keybindings, plugin
  fallbacks and Starship. On Omarchy new interactive Bash terminals switch
  to Zsh when available.
- `--terminal` uses Omarchy’s Foot and Kitty overrides or standalone Kitty.
- `--editors` uses Omarchy’s Neovim overrides and Zed settings or the
  standalone Neovim and Zed trees.
- `--desktop` selects Hyprland on Omarchy and Arch, or Qtile on Fedora and
  Debian. Some shortcuts target optional software such as WebStorm or wlogout.
- `--qtile` selects the Qtile X11 setup on any profile. Combine it with
  `--desktop` on Arch or Omarchy to deploy both. The Arch and Omarchy
  package plans include Qtile. Fedora and Debian assume an existing Qtile
  installation. Install `qtile-extras` in Qtile’s Python environment for the
  widgets and power menu. The default backup includes existing Qtile files.
- `--dev-tools` combines `--cli`, `--javascript` and `--mobile`. On Omarchy
  these include eza, bat, fd, ripgrep, fzf, zoxide, lazygit, Node.js, npm,
  fnm, pnpm, Bun, Java 17 and Android build prerequisites. Run Expo through
  the project's local CLI with `npx expo`.

For mobile builds, use an existing `sdkmanager` or download the
[official Android command-line tools for Linux](https://developer.android.com/studio#command-tools).
Review the license and verify the archive before supplying its path.
The installer requests platform tools, Android 35 and build tools 35.0.0.
SDK license prompts remain interactive. The default SDK is `~/Android/Sdk`.

```bash
ANDROID_TOOLS_ZIP="$HOME/Downloads/android-tools.zip" ./install.sh --mobile --apply
```

## File manager actions

Run `./restore.sh --file-actions` to preview just the right-click menus.
Add `--apply` to install them. The desktop profiles include these files.
On Omarchy, press F5 in Folio to reload plugins. For Thunar on Omarchy
use `./restore.sh --arch --file-actions --apply`, then restart Thunar.
Thunar and libfm need `~/.local/bin` on the desktop session's PATH.

- **Open Terminal Here** uses the selected directory or the file's parent.
  Omarchy follows its configured terminal. Other profiles prefer Kitty.
- **Open in Default Editor** follows Omarchy's editor or launches Neovim.
  **Open in GUI Editor** tries Zed, then VSCodium.
- **Git Here** opens lazygit when available, with Git status as a fallback.
- **Copy Full Path** and **Copy SHA-256** use the native Folio clipboard
  or wl-copy on Wayland and xsel on X11. Folio's **Copy As** submenu also
  offers filenames and file URLs. Multiple selections use one line per item.

The restore backs up and replaces Thunar's custom actions XML. It leaves
unmanaged files alone. If you installed the old libfm actions manually,
remove `codium.desktop` and `openAsRoot.desktop` from
`~/.local/share/file-manager/actions/` to retire their menu entries.

## Backup, compare and restore

Run as your regular user. A plain `./backup.sh` saves home settings. Add
`--system` to include selected readable system files. On this Omarchy setup
the home and root subvolumes are separate. For both layers of recovery run

```bash
./backup.sh --root-snapshot --dry-run
./backup.sh --root-snapshot
```

This also runs `sudo snapper -c root create` and records the snapshot
number in `snapper-root.txt`. The manual snapshot is retained until you
remove it. Monitor disk space. A root snapshot does not protect separate
mounts or subvolumes such as home, the EFI partition or other drives.

### Verify a backup

Use the exact folder printed by the backup command. Replace the sample name
below. The status command checks the complete inventory even for a partial restore.

```bash
snapshot="$HOME/.local/state/dots/snapshot-REPLACE-WITH-PRINTED-NAME"
./status.sh --from "$snapshot" --verify-only
./status.sh --from "$snapshot" --system  # Compare home and saved /etc files
./status.sh                            # Compare against this checkout
```

Each private directory has mode 0700. `index.json` lists SHA-256 hashes,
permissions, selected symlinks, and absent candidates. An absent candidate
can be an optional Qtile file on a Hyprland machine. `COMPLETE` records the
inventory hash. Interrupted backups remain under `.incomplete-*` and cannot
be restored. Checksums detect damage. They cannot authenticate an untrusted
backup. Use `--legacy` only with trusted older snapshots without an index.

Full backups include managed configurations, app defaults, launchers,
Hyprland and Qtile settings, Omarchy themes and toggles, Folio, editors,
terminals, and supported systemd user links. See [the selection rules](scripts/snapshots.py).
Package lists are informational. This is not a backup of personal documents,
project files, passwords, browser profiles or databases. Configuration files
can contain secrets. Keep a private off-device copy of the whole folder,
preserving permissions and symlinks. Never commit a snapshot.

### Recover home files

```bash
./restore.sh --from "$snapshot"          # Preview first
./restore.sh --from "$snapshot" --shell  # Or select a component
./restore.sh --from "$snapshot" --apply
```

For a full recovery without a Git checkout, run the trusted copy inside
the backup with Python 3.11 or later.

```bash
"$snapshot/recovery/status.sh" --from "$snapshot" --verify-only
"$snapshot/recovery/restore.sh" --from "$snapshot"
"$snapshot/recovery/restore.sh" --from "$snapshot" --apply
```

Before changing home files the installer and restore tool save and verify
the originals in a unique `before-*` directory. A failed run can leave some
files changed. To roll it back, use the printed recovery command. Normal
restore leaves newly created files alone. `--undo` also removes files the
run created **only if they still match**. It stops if one has been edited.
Review any subsequent edits to pre-existing files before restoring them.

```bash
before="$HOME/.local/state/dots/before-REPLACE-WITH-PRINTED-NAME"
./restore.sh --from "$before" --undo
./restore.sh --from "$before" --undo --apply
```

### Recover system files separately

Home restores never write to `/etc` or remove packages. `system/etc/` holds
selected reference copies. `modified-etc.txt` lists modified files reported
by pacman, including ones outside the portable selection. The root snapshot
covers protected configuration on the root subvolume.

To recover one file from a **local Snapper snapshot**, first check the ID
on the original machine and inspect the diff. For example, to recover fstab
use the following after confirming the saved disks and UUIDs still apply.

```bash
omarchy snapshot list
id=$(cat "$snapshot/snapper-root.txt")
sudo snapper -c root diff "$id..0" /etc/fstab
```

Only after reviewing the changes, save the current state and restore just
that file. Do not omit the filename.

```bash
sudo snapper -c root create --description "Before fstab recovery" --print-number
sudo snapper -c root undochange "$id..0" /etc/fstab
sudo findmnt --verify
sudo systemctl daemon-reload
```

The mount helper backs up fstab under `/var/backups/dots-fstab-*`, validates
the candidate table and mounts the drive before replacing fstab. For NTFS
it prefers the kernel ntfs3 driver and falls back to mount.ntfs-3g when
installed. Optional theme and font installers skip existing files.

### Configure DNS

Run `./scripts/dns.sh` in a terminal. Choose 1–3 for public AdGuard,
4 for an AdGuard device ID or link, 5 for NextDNS, 6 to paste raw settings,
or 7 to inspect current servers. At the preview, enter `b` to go back,
`y` to apply, or press Enter to cancel. Use `--dry-run` to preview only.

Piped input skips the menu. For example, run
`echo adguard | ./scripts/dns.sh --dry-run` or supply any shortcut below.

| Input | Profile |
| --- | --- |
| `adguard` | AdGuard public ad and tracker blocking |
| `adguard-family` | AdGuard Family Protection |
| `adguard-unfiltered` | AdGuard without filtering |
| `adguard:DEVICE_ID` | Private AdGuard DNS device |
| `tls://DEVICE_ID.d.adguard-dns.com` | Private AdGuard DNS link |
| `https://d.adguard-dns.com/dns-query/DEVICE_ID` | Same private device over TLS |
| `abcdef` | Six hexadecimal characters select NextDNS |

AdGuard shortcuts use strict DNS-over-TLS on port 853 and clear the inherited
fallback list. AdGuard and NextDNS presets route ordinary queries through
the global resolver with `Domains=~.`. More specific VPN domains take precedence.
HTTPS and QUIC links select the equivalent TLS hostname.
The preview and system-wide drop-in include the device ID.

Alternatively paste a systemd-resolved configuration like the
example below, then enter `END` on its own line. Review the preview and
confirm with `y`.

```ini
[Resolve]
DNS=1.1.1.1#cloudflare-dns.com 1.0.0.1#cloudflare-dns.com
FallbackDNS=9.9.9.9#dns.quad9.net
DNSOverTLS=yes
```

For saved configurations use `./scripts/dns.sh --dry-run < provider.conf`
to preview or `./scripts/dns.sh --apply < provider.conf` to skip confirmation.
In raw DNS= lines use IP addresses with optional TLS names.
The script replaces each supplied server or domain list. Omit FallbackDNS
to inherit distribution defaults or use an empty `FallbackDNS=` to clear it.
Other supported keys are Domains, DNSSEC, Cache, LLMNR and MulticastDNS.

The script writes `/etc/systemd/resolved.conf.d/90-dots-dns.conf` or reuses
the legacy `90-dots-nextdns.conf` if present. When Omarchy’s
`20-omarchy-dns.conf` exists, the script also backs up and updates its
global server list for the provider menu. Individual connection profiles
stay unchanged. Raw settings need an explicit `Domains=~.` to prefer the
global resolver over default link DNS. It saves the previous drop-in or an absence marker under
`/var/backups/dots-dns-*` and rolls back if installation, restart or
`resolvectl dns` fails. Check actual connectivity with
`resolvectl query example.org`. VPNs may supply per-link DNS.

## Nishi theme

[Nishi](themes/omarchy/nishi/README.md) uses your Dracula colors and six
static wallpapers named by scene. Install and apply it from this repository.

```bash
mkdir -p "$HOME/.config/omarchy/themes/nishi"
cp -a themes/omarchy/nishi/colors.toml themes/omarchy/nishi/backgrounds "$HOME/.config/omarchy/themes/nishi/"
omarchy theme set Nishi
```

Cycle wallpapers with `omarchy theme bg next`. For updates and choosing a
specific wallpaper, see the [theme instructions](themes/omarchy/nishi/README.md).

## Maintenance

- [scripts/dots.py](scripts/dots.py) selects tracked files for each profile.
  Add new managed files to Git before testing a fresh installation.
- [installers](installers/) holds optional font and GTK installers.
  [scripts](scripts/) also contains standalone DNS and drive utilities.
  These can change system settings and run only when invoked directly.
- [themes](themes/) contains artwork and theme files.
- Run `./tests/check.sh` with Bash, Zsh, Lua, jq and ShellCheck as a regular user.
  GitHub Actions runs these checks on pushes and pull requests. They use
  temporary homes and never install desktop packages.
