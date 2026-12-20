# █   ▄▀█ █▄▀ █▀ █░█ █▀▄▀█ █ █▄▀ ▄▀█ █▄░█ ▀█▀ ▄▀█
# █▄▄ █▀█ █░█ ▄█ █▀█ █░▀░█ █ █░█ █▀█ █░▀█ ░█░ █▀█
# Lakshmikanta Patra · https://github.com/frontendfixer/dots

"""Plan, compare and copy a selected set of dotfiles without mirroring HOME."""
import argparse
from datetime import datetime
import os
from pathlib import Path
import shlex
import shutil
import subprocess
import sys
import tempfile
import tomllib

import snapshots as snap

ROOT = Path(__file__).resolve().parents[1]
HOME = Path.home().resolve()
PROFILES = tomllib.loads((ROOT / "packages/profiles.toml").read_text())
STANDARD = ("shell", "terminal", "editors", "desktop")
DEV = ("cli", "javascript", "mobile")
ANDROID = Path(".config/environment.d/android-sdk.conf")


def host():
    if shutil.which("omarchy"):
        return "omarchy"
    for distro, exe in (("arch", "pacman"), ("fedora", "dnf"), ("debian", "apt-get")):
        if shutil.which(exe):
            return distro
    return None


def arguments():
    parser = argparse.ArgumentParser(allow_abbrev=False)
    parser.add_argument("action", choices=("install", "restore", "backup", "status"))
    target = parser.add_mutually_exclusive_group()
    for name in PROFILES:
        target.add_argument("--" + name, dest="profile", action="store_const", const=name)
    for name in STANDARD + DEV + ("qtile",):
        flags = ["--" + name]
        if name == "shell":
            flags.append("--shell-only")
        parser.add_argument(*flags, dest="parts", action="append_const", const=name)
    parser.add_argument("--file-actions", dest="parts", action="append_const",
                        const="file-actions", help="file manager menus only")
    parser.add_argument("--dev-tools", action="store_true", help="CLI, JavaScript and mobile")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--apply", action="store_true", help="write changes")
    mode.add_argument("--dry-run", action="store_true", help="preview without writing")
    parser.add_argument("--from", type=Path, dest="snapshot", help="restore a private snapshot")
    parser.add_argument("--config-only", action="store_true", help="skip packages on install")
    parser.add_argument("--system", action="store_true", help="include selected /etc files in a private backup")
    parser.add_argument("--root-snapshot", action="store_true", help="also create a retained Snapper root snapshot")
    parser.add_argument("--undo", action="store_true", help="also remove unchanged files created by the selected run")
    parser.add_argument("--verify-only", action="store_true", help="verify a snapshot without comparing HOME")
    parser.add_argument("--legacy", action="store_true", help="read older snapshots without checksums")
    args = parser.parse_args()
    if args.root_snapshot:
        if args.action != "backup":
            parser.error("--root-snapshot requires backup")
        args.system = True
    if args.system and not (args.action == "backup" or
                            (args.action == "status" and args.snapshot and not args.legacy)):
        parser.error("--system requires backup or status --from SNAPSHOT")
    if args.undo and (args.action != "restore" or not args.snapshot):
        parser.error("--undo requires restore --from BEFORE_DIRECTORY")
    if args.verify_only and (args.action != "status" or not args.snapshot):
        parser.error("--verify-only requires status --from SNAPSHOT")
    if args.legacy and (not args.snapshot or args.verify_only or args.undo):
        parser.error("--legacy requires --from and has no integrity or undo metadata")
    if args.snapshot:
        args.snapshot = args.snapshot.resolve()
        if (args.snapshot / "profile").is_symlink():
            parser.error("unsafe snapshot profile")
    if args.snapshot and args.action not in ("restore", "status"):
        parser.error("--from requires restore or status")
    if args.config_only and args.action != "install":
        parser.error("--config-only requires install")
    if args.action == "status" and args.apply:
        parser.error("status is read-only")
    if args.snapshot:
        saved_profile = (args.snapshot / "profile").read_text().strip()
        if saved_profile not in PROFILES:
            parser.error("unknown snapshot profile")
        if args.profile and args.profile != saved_profile:
            parser.error("profile does not match the snapshot")
        args.profile = saved_profile
    args.profile = args.profile or host()
    if not args.profile:
        parser.error("select a distribution")
    args.write = args.apply or (args.action == "backup" and not args.dry_run)
    if args.write and os.geteuid() == 0:
        parser.error("run as a regular user")
    parts = (args.parts or []) + (list(DEV) if args.dev_tools else [])
    default_selection = not parts
    args.full = default_selection
    if default_selection:
        parts = list(STANDARD)
        if args.snapshot or args.action == "backup":
            parts.append("qtile")
    if args.profile in ("fedora", "debian"):
        parts = ["qtile" if part == "desktop" else part for part in parts]
    args.parts = list(dict.fromkeys(parts))
    args.packages = [part for part in args.parts if part != "file-actions"]
    if default_selection:
        args.parts.append("mobile")
    return args


def manifest(profile, parts):
    # Only tracked files can join a directory group. No recursive home scans.
    tracked = subprocess.check_output(["git", "ls-files", "-z"], cwd=ROOT)
    files = {Path(os.fsdecode(p)) for p in tracked.split(b"\0") if p}

    selected = {}
    omarchy = profile == "omarchy"
    snapshot = Path("omarchy/home")
    for rel in sorted(files):
        src = ROOT / rel
        if not src.is_file() or src.is_symlink():
            continue
        saved = rel.is_relative_to(snapshot)
        if saved and not omarchy:
            continue
        dest = rel.relative_to(snapshot) if saved else rel
        name = str(dest)
        if dest == ANDROID:
            group = "mobile"
        elif name in (".bashrc", ".aliases", ".zshrc", ".config/starship.toml") or name.startswith(".zsh/"):
            group = "shell"
        elif name.startswith((".config/kitty/", ".config/foot/")):
            if omarchy and not saved:
                continue
            group = "terminal"
        elif name.startswith((".config/zed/", ".config/nvim/")):
            if omarchy and not saved:
                continue
            group = "editors"
        elif saved:
            group = "desktop"
        elif name.startswith((".config/qtile/", ".config/dunst/", ".config/picom/")) or name in (
            ".xscreensaver", ".scripts/redshift-on", ".scripts/redshift-off"
        ):
            group = "qtile"
        elif name == ".scripts/rofiemoji.sh" or name.startswith((
            ".background/", ".config/rofi/", ".config/user-color-palette/"
        )):
            if "qtile" not in parts and profile != "arch":
                continue
            group = "qtile" if "qtile" in parts else "desktop"
        elif profile == "arch" and name.startswith((
            ".config/hypr/", ".config/waybar/", ".config/swaync/", ".config/wlogout/", ".config/uwsm/"
        )):
            group = "desktop"
        else:
            continue
        if group in parts:
            selected[dest] = src
    # Folio runs the helper inside its plugin. Thunar and libfm use ~/.local/bin.
    helper = ROOT / ".local/bin/dots-files"
    native = "desktop" in parts or "file-actions" in parts
    if omarchy and native:
        plugin = Path(".local/share/folio/plugins/dots")
        selected[plugin / "manifest.json"] = ROOT / plugin / "manifest.json"
        selected[plugin / "dots-files"] = helper
    if "qtile" in parts or (not omarchy and native):
        selected[Path(".local/bin/dots-files")] = helper
        uca = Path(".config/Thunar/uca.xml")
        selected[uca] = ROOT / uca
        for name in ("terminal", "editor", "gui", "git", "copy"):
            entry = Path(".local/share/file-manager/actions") / (name + ".desktop")
            selected[entry] = ROOT / entry
    if "mobile" in parts:
        selected[ANDROID] = ROOT / snapshot / ANDROID
    if "shell" in parts:
        for required in (".bashrc", ".zshrc", ".aliases", ".zsh/env", ".zsh/zsh-keybinding", ".config/starship.toml"):
            if Path(required) not in selected:
                raise ValueError(f"Missing required file: {required}")
    return selected


def private_dir(label):
    parent = HOME / ".local/state/dots"
    if parent.resolve() != parent:
        raise ValueError(f"Refusing redirected backup location: {parent}")
    parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    return Path(tempfile.mkdtemp(prefix=datetime.now().strftime(f"{label}-%Y%m%d-%H%M%S-"), dir=parent))


def inventory(folder, profile):
    commands = {
        "arch": ["pacman", "-Qqe"], "omarchy": ["pacman", "-Qqe"],
        "fedora": ["rpm", "-qa", "--qf", "%{NAME}\n"], "debian": ["apt-mark", "showmanual"],
    }
    cmd = commands[profile]
    if shutil.which(cmd[0]):
        names = subprocess.check_output(cmd, text=True).splitlines()
        (folder / "packages.txt").write_text("".join(f"{n}\n" for n in sorted(set(names))))


def packages(args):
    names = []
    for part in args.packages:
        group = PROFILES[args.profile]
        names.extend((group[part] if part in group else PROFILES["arch"][part]).split())
    if not names:
        return
    manager = {"fedora": ["dnf", "install"], "debian": ["apt-get", "install"]}.get(
        args.profile, ["pacman", "-S", "--needed"])
    if "mobile" in args.packages:
        sdk = Path(os.environ.get("ANDROID_HOME") or HOME / "Android/Sdk")
        latest = sdk / "cmdline-tools/latest"
        sdkmanager = Path(shutil.which("sdkmanager") or latest / "bin/sdkmanager")
        archive = Path(os.environ.get("ANDROID_TOOLS_ZIP", ""))
        if args.write and not sdkmanager.is_file():
            if not archive.is_file():
                raise ValueError("Set ANDROID_TOOLS_ZIP to the official Linux command-line tools archive.")
            if latest.exists() or latest.resolve() != latest:
                raise ValueError(f"Refusing to replace {latest}")
    cmd = ["sudo", *manager, *dict.fromkeys(names)]
    print(shlex.join(cmd), flush=True)
    if args.write:
        if host() != args.profile:
            raise ValueError("Package profile differs from host. Use --config-only for files.")
        subprocess.run(cmd, check=True)
    if "mobile" in args.packages:
        if not sdkmanager.is_file():
            print("Bootstrap sdkmanager from ANDROID_TOOLS_ZIP")
            if args.write:
                latest.parent.mkdir(parents=True, exist_ok=True)
                with tempfile.TemporaryDirectory(dir=latest.parent) as work:
                    subprocess.run(["unzip", "-q", str(archive.resolve()), "-d", work], check=True)
                    tools = Path(work) / "cmdline-tools"
                    if not (tools / "bin/sdkmanager").is_file():
                        raise ValueError("Missing cmdline-tools/bin/sdkmanager in archive")
                    tools.rename(latest)
        cmd = [str(sdkmanager), f"--sdk_root={sdk}", "platform-tools",
               "platforms;android-35", "build-tools;35.0.0"]
        print(shlex.join(cmd))
        if args.write:
            subprocess.run(cmd, check=True)


def save(label, args, records, created, missing):
    folder = private_dir(".incomplete")
    (folder / "profile").write_text(args.profile + "\n")
    (folder / "home").mkdir()
    # A trusted copy can recover the complete inventory without a Git checkout.
    for name in ("restore.sh", "status.sh", "scripts/dots.py", "scripts/snapshots.py",
                 "packages/profiles.toml"):
        source = ROOT / name
        snap.write(source, folder / "recovery" / name, snap.info(source, ROOT))
    for rel, record in records.items():
        snap.write(snap.check_path(HOME, rel), folder / "home" / rel, record)
    if label == "snapshot" or args.action == "install":
        inventory(folder, args.profile)
    if args.system:
        snap.record_system(folder)
    if args.root_snapshot:
        snap.record_root(folder)
    snap.finish(folder, records, created, missing)
    final = folder.with_name(folder.name.replace(".incomplete-", label + "-", 1))
    folder.rename(final)
    print("Backup:", final, flush=True)
    return final


def read_snapshot(args, selected):
    base = args.snapshot
    if args.legacy:
        if (base / "index.json").exists() or base.name.startswith(".incomplete"):
            raise ValueError("Cannot bypass snapshot verification")
        print("Warning: legacy snapshot has no checksums", file=sys.stderr)
        old = base / "home"
        if old.is_symlink() or not old.is_dir():
            raise ValueError("Missing legacy home directory")
        files = {rel: snap.info(path, old) for rel in selected
                 if (path := snap.check_path(old, rel)).is_file()}
        files.update((rel, snap.info(path, old)) for rel, path in snap.extra_files(old, args.parts))
        created = {}
    else:
        files, created = snap.load(base)
        print(f"Verified {len(files)} home entries and snapshot metadata.")
    if args.system and not args.verify_only:
        snap.compare_system(base)
    if args.verify_only:
        return {}, {}
    if not args.full:
        def matches(rel):
            return rel in selected or snap.scope(rel, args.parts)
        files = {p: r for p, r in files.items() if matches(p)}
        created = {p: r for p, r in created.items() if matches(p)}
    if not args.undo:
        created = {}
    if not files and not created:
        raise ValueError("No matching files. For a creation-only backup use --undo.")
    return files, created


def current(rel):
    dest = snap.check_path(HOME, rel)
    if dest.is_symlink() or dest.exists():
        return snap.info(dest, HOME)
    return None


def main():
    args = arguments()
    # A full recovery must still work when the checkout has changed.
    selected = {} if args.snapshot and args.full and not args.legacy else manifest(args.profile, args.parts)
    if args.action == "backup":
        groups = list(args.parts)
        if args.full or "desktop" in groups:
            groups.append("file-actions")
        selected.update(snap.extra_files(HOME, groups))
        records = {rel: record for rel in selected if (record := current(rel)) is not None}
        missing = selected.keys() - records.keys()
        print(f"{args.profile} backup: {len(records)} home entries, {len(missing)} absent candidates")
        if args.system:
            print(f"System reference copies: {len(set(snap.system_files()))} readable files")
        if args.root_snapshot:
            print("Also create a Snapper snapshot for the root subvolume (requires sudo).")
        if args.write:
            if not records and not args.system:
                raise ValueError("No files selected for backup")
            save("snapshot", args, records, {}, missing)
        return

    if args.snapshot:
        desired, remove = read_snapshot(args, selected)
        if args.verify_only:
            return
        sources = {p: args.snapshot / "home" / p for p in desired}
    else:
        sources = selected
        desired = {p: snap.info(src, ROOT) for p, src in sources.items()}
        remove = {}

    previous, changes = {}, {}
    for rel, record in desired.items():
        actual = current(rel)
        if actual == record:
            continue
        print("changed" if actual else "missing", rel)
        previous[rel] = actual
        changes[rel] = record
    for rel, expected in remove.items():
        actual = current(rel)
        if actual is None:
            continue
        if actual != expected or rel in desired:
            raise ValueError(f"Will not remove a modified file: {rel}")
        print("remove", rel)
        previous[rel] = actual
        changes[rel] = None

    print(f"{args.profile} {args.action}: {len(changes)} of {len(desired) + len(remove)} files")
    installing = args.action == "install" and not args.config_only
    if not args.write:
        if installing:
            packages(args)
        return

    if changes:
        before = {p: r for p, r in previous.items() if r is not None}
        created = {p: changes[p] for p in changes if previous[p] is None}
        folder = save("before", args, before, created, [])
        print("Recovery preview:", shlex.join(["./restore.sh", "--from", str(folder), "--undo"]), flush=True)
    if installing:
        packages(args)
    for rel, record in changes.items():
        if current(rel) != previous[rel]:
            raise ValueError(f"File changed after backup. Stopping at {rel}")
        dest = snap.check_path(HOME, rel)
        if record is None:
            dest.unlink()
        else:
            snap.write(sources[rel], dest, record)
        if current(rel) != record:
            raise ValueError(f"Post-restore verification failed: {rel}")


if __name__ == "__main__":
    try:
        main()
    except (ValueError, KeyError, TypeError, OSError, subprocess.CalledProcessError) as error:
        sys.exit(str(error))
