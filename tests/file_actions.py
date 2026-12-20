# █   ▄▀█ █▄▀ █▀ █░█ █▀▄▀█ █ █▄▀ ▄▀█ █▄░█ ▀█▀ ▄▀█
# █▄▄ █▀█ █░█ ▄█ █▀█ █░▀░█ █ █░█ █▀█ █░▀█ ░█░ █▀█
# Lakshmikanta Patra · https://github.com/frontendfixer/dots

"""Smoke-test restored actions without opening a window or touching the clipboard."""
import configparser
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET

plugin = Path.home() / ".local/share/folio/plugins/dots"
actions = json.loads((plugin / "manifest.json").read_text())["actions"]
commands = {item["id"]: item["command"] for item in actions}
assert len(commands) == len(actions)
assert all((plugin / name).stat().st_mode & 0o022 == 0 for name in ("", "manifest.json", "dots-files"))

with tempfile.TemporaryDirectory() as work:
    folder = Path(work) / "project #1"
    folder.mkdir()
    file = folder / "it's $(false) & 100%.txt"
    file.write_bytes(b"abc")
    env = dict(os.environ, FOLIO_PLUGIN_DIR=str(plugin), PATH=work)
    (Path(work) / "python3").symlink_to(sys.executable)

    def run(action, *items, target="path"):
        result = subprocess.check_output([*commands[action], *items], cwd=plugin,
                                         env=dict(env, FOLIO_TARGET=target))
        return json.loads(result)

    assert run("copy", file, folder)["copy"] == f"{file}\n{folder}"
    assert run("copy", file, target="name")["copy"] == file.name
    assert run("copy", file, target="uri")["copy"] == file.as_uri()
    assert run("checksum", file)["copy"] == hashlib.sha256(b"abc").hexdigest()

    def fake(name):
        command = Path(work) / name
        command.write_text('#!/usr/bin/env python3\nimport json, sys\nprint(json.dumps(sys.argv[1:]))\n')
        command.chmod(0o755)

    for name in ("omarchy-launch-files", "omarchy-launch-editor", "xdg-terminal-exec", "zeditor"):
        fake(name)
    assert run("terminal", file) == [f"--dir={folder}"]
    assert run("gui", file, folder) == [str(file), str(folder)]
    assert run("editor", file) == [str(file)]
    assert run("git", folder) == [f"--dir={folder}", "--hold", "--", "git", "status"]
    fake("lazygit")
    assert run("git", folder)[-1] == "lazygit"

arch = Path(sys.argv[1])
assert os.access(arch / ".local/bin/dots-files", os.X_OK)
thunar = ET.parse(arch / ".config/Thunar/uca.xml")
assert {node.text.split()[1] for node in thunar.findall("action/command")} == set(commands)
entries = list((arch / ".local/share/file-manager/actions").glob("*.desktop"))
assert len(entries) == 5
for entry in entries:
    config = configparser.ConfigParser(interpolation=None)
    config.read(entry)
    assert config["X-Action-Profile local"]["Exec"].split()[1] in commands
print("File actions passed")
