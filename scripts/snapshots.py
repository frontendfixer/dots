# █   ▄▀█ █▄▀ █▀ █░█ █▀▄▀█ █ █▄▀ ▄▀█ █▄░█ ▀█▀ ▄▀█
# █▄▄ █▀█ █░█ ▄█ █▀█ █░▀░█ █ █░█ █▀█ █░▀█ ░█░ █▀█
# Lakshmikanta Patra · https://github.com/frontendfixer/dots

"""Private, self-contained inventories for home backups and pre-change copies."""
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

# Never crawl the entire home directory. Keep account stores, caches, history
# and keyrings out of snapshots. Private configs may still contain secrets.
EXTRA = {
    "shell": (".bash_profile", ".profile", ".inputrc", ".gitconfig", ".config/git/config",
              ".config/lazygit/config.yml", ".config/tmux", ".config/mise/config.toml"),
    "terminal": (".config/foot", ".config/kitty", ".config/xdg-terminals.list",
                 ".config/btop/btop.conf", ".config/fastfetch"),
    "editors": (".config/nvim", ".config/zed/themes", ".config/zed/keymap.json",
                ".config/zed/tasks.json", ".config/zed/snippets"),
    "desktop": (".config/hypr", ".config/uwsm", ".config/environment.d",
                ".config/systemd/user", ".config/gtk-3.0", ".config/gtk-4.0",
                ".config/fontconfig", ".config/mimeapps.list", ".config/hyprland-mimeapps.list",
                ".config/folio", ".config/xdg-desktop-portal", ".config/wireplumber",
                ".config/omarchy", ".local/share/applications", ".local/share/icons/hicolor",
                ".local/state/omarchy/current", ".local/state/omarchy/defaults",
                ".local/state/omarchy/toggles", ".local/state/omarchy/monitors",
                ".local/state/omarchy/theme-backgrounds", ".local/state/omarchy/workspace-layouts"),
    "qtile": (".config/qtile", ".config/rofi", ".config/picom", ".config/dunst"),
    "file-actions": (".config/Thunar/uca.xml", ".local/share/folio/plugins",
                     ".local/share/file-manager/actions", ".local/bin/dots-files"),
}

# Selected portable reference copies. Privileged recovery is separate from
# home restores. In particular, never install PAM, passwords or keys from HOME.
ETC = (
    "fstab", "hosts", "hostname", "locale.conf", "locale.gen", "vconsole.conf",
    "environment", "pacman.conf", "pacman.d/mirrorlist", "mkinitcpio.conf",
    "mkinitcpio.conf.d/*.conf", "modprobe.d/*.conf", "sysctl.d/*.conf",
    "systemd/resolved.conf", "systemd/resolved.conf.d/*.conf", "systemd/logind.conf.d/*.conf",
    "systemd/system.conf.d/*.conf", "NetworkManager/NetworkManager.conf",
    "NetworkManager/conf.d/*.conf", "udev/rules.d/*.rules", "snapper/configs/root",
    "greetd/config.toml", "plymouth/plymouthd.conf", "conf.d/wireless-regdom",
)


def scope(rel, parts):
    return any(rel.is_relative_to(prefix) for group in parts for prefix in EXTRA.get(group, ()))


def check_path(root, rel):
    if rel.is_absolute() or not rel.parts or ".." in rel.parts or rel.is_relative_to(".local/state/dots"):
        raise ValueError(f"Invalid relative path: {rel}")
    p = root / rel
    if p.parent.resolve() != p.parent or any(d.exists() and not d.is_dir() for d in p.parents):
        raise ValueError(f"Unsafe parent directory: {p}")
    return p


def link_info(path, home):
    rel = path.relative_to(home)
    target = os.readlink(path)
    # Only restore links whose purpose and targets are known.
    if rel.is_relative_to(".config/systemd/user") and Path(target).parent == Path("/usr/lib/systemd/user"):
        return {"link": target}
    resolved = Path(os.path.normpath(path.parent / target))
    if rel.is_relative_to(".local/share/icons/hicolor") and resolved.parent == home / ".local/state/omarchy/current/icons":
        return {"link": os.path.relpath(resolved, path.parent)}
    if rel in (Path(".local/state/omarchy/current/background"), Path(".config/nvim/lua/plugins/theme.lua")):
        if resolved.is_relative_to(home / ".local/state/omarchy/current/theme"):
            return {"link": os.path.relpath(resolved, path.parent)}
    raise ValueError(f"Unsupported symlink: {path}")


def extra_files(home, parts):
    for group in parts:
        for prefix in EXTRA.get(group, ()):
            root = check_path(home, Path(prefix))
            if root.is_symlink():
                raise ValueError(f"Redirected config: {root}")
            if not root.exists():
                continue
            paths = root.rglob("*") if root.is_dir() else [root]
            for path in paths:
                rel = path.relative_to(home)
                if any(i in (".git", "node_modules", "__pycache__", "cache", "keyrings") for i in rel.parts):
                    continue
                if path.name.startswith((".env", ".credentials")) or path.name.endswith(
                    ("~", ".bak", ".pem", ".key", ".pyc", ".swp", ".cache", ".log")
                ) or ".bak." in path.name:
                    continue
                if path.is_symlink():
                    link_info(path, home)
                elif not path.is_file():
                    continue
                yield rel, path


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def info(path, home):
    if path.is_symlink():
        return link_info(path, home)
    if not path.is_file():
        raise ValueError(f"Expected a regular file: {path}")
    return {"sha256": digest(path), "mode": path.stat().st_mode & 0o777}


def write(src, dest, record):
    dest.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=dest.parent) as work:
        stage = Path(work) / "file"
        if "link" in record:
            stage.symlink_to(record["link"])
        else:
            if src.is_symlink() or not src.is_file():
                raise ValueError(f"Missing or redirected file: {src}")
            shutil.copy2(src, stage)
            stage.chmod(record["mode"])
            if digest(stage) != record["sha256"]:
                raise ValueError(f"File changed during copy: {src}")
        os.replace(stage, dest)


def system_files():
    root = Path("/etc")
    for pattern in ETC:
        for path in root.glob(pattern):
            if path.resolve() == path and path.is_file() and os.access(path, os.R_OK):
                yield path


def record_system(folder):
    for src in system_files():
        write(src, folder / "system" / src.relative_to("/"), info(src, Path("/")))
    if shutil.which("pacman"):
        data = subprocess.check_output(["pacman", "-Qii"], env=dict(os.environ, LC_ALL="C"), text=True)
        modified = [line.split("/etc/", 1)[1].split(" [", 1)[0] for line in data.splitlines()
                    if "/etc/" in line and line.endswith(" [modified]")]
        (folder / "modified-etc.txt").write_text("".join(f"/etc/{s}\n" for s in sorted(modified)))


def finish(folder, records, created, missing):
    metadata = {}
    for path in folder.rglob("*"):
        if not path.is_relative_to(folder / "home") and path.is_file():
            metadata[str(path.relative_to(folder))] = digest(path)
    index = {"version": 1, "files": {str(k): v for k, v in records.items()},
             "created": {str(k): v for k, v in created.items()},
             "missing": sorted(map(str, missing)), "metadata": metadata}
    path = folder / "index.json"
    path.write_text(json.dumps(index, indent=2, sort_keys=True) + "\n")
    (folder / "COMPLETE").write_text(digest(path) + "\n")
    load(folder, checking=True)


def load(folder, *, checking=False):
    index = folder / "index.json"
    if folder.name.startswith(".incomplete-") and not checking:
        raise ValueError("Backup did not finish")
    if any(p.is_symlink() or not p.is_file() for p in (index, folder / "COMPLETE")):
        raise ValueError("Snapshot is incomplete or predates integrity checks")
    if digest(index) != (folder / "COMPLETE").read_text().strip():
        raise ValueError("Snapshot inventory checksum mismatch")
    data = json.loads(index.read_text())
    if data["version"] != 1:
        raise ValueError("Unsupported snapshot version")
    for name, expected in data["metadata"].items():
        path = check_path(folder, Path(name))
        if path.is_symlink() or not path.is_file() or digest(path) != expected:
            raise ValueError(f"Damaged snapshot metadata: {name}")
    home = folder / "home"
    if home.is_symlink() or not home.is_dir():
        raise ValueError("Missing snapshot home directory")
    files = {}
    for name, expected in data["files"].items():
        path = check_path(home, Path(name))
        if info(path, home) != expected:
            raise ValueError(f"Snapshot verification failed: {name}")
        files[Path(name)] = expected
    return files, {Path(k): v for k, v in data["created"].items()}


def record_root(folder):
    # No cleanup policy: a subsequent update must not silently expire this point.
    result = subprocess.check_output(
        ["sudo", "snapper", "-c", "root", "create", "--description",
         "dots: manual recovery point", "--print-number"], text=True
    ).strip()
    if not result.isdecimal():
        raise ValueError("Could not identify the new Snapper snapshot")
    (folder / "snapper-root.txt").write_text(result + "\n")
    print("Retained Snapper root snapshot:", result)


def compare_system(folder):
    metadata = json.loads((folder / "index.json").read_text())["metadata"]
    recorded = {Path("/" + name[7:]): value for name, value in metadata.items()
                if name.startswith("system/etc/")}
    if not recorded:
        raise ValueError("Snapshot contains no system reference files")
    current = set(system_files())
    changes = 0
    for path in sorted(current | recorded.keys()):
        if path not in current:
            print("missing or unreadable", path)
        elif path not in recorded:
            print("new", path)
        elif digest(path) != recorded[path]:
            print("changed", path)
        else:
            continue
        changes += 1
    print(f"System comparison: {changes} differences across {len(current | recorded.keys())} paths")
