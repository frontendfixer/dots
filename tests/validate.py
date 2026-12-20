# █   ▄▀█ █▄▀ █▀ █░█ █▀▄▀█ █ █▄▀ ▄▀█ █▄░█ ▀█▀ ▄▀█
# █▄▄ █▀█ █░█ ▄█ █▀█ █░▀░█ █ █░█ █▀█ █░▀█ ░█░ █▀█
# Lakshmikanta Patra · https://github.com/frontendfixer/dots

"""Validate working-tree files without printing credentials in CI logs."""
import json
from pathlib import Path
import re
import subprocess
import tomllib

# Preserve strings such as URLs while removing JSONC comments and trailing commas.
tokens = re.compile(r'"(?:\\.|[^"\\])*"|//[^\n]*|/\*.*?\*/', re.S)
commas = re.compile(r'"(?:\\.|[^"\\])*"|,(?=\s*[}\]])')
secret = re.compile(rb'-----BEGIN (?:[A-Z0-9 ]+ )?PRIVATE KEY-----|(?:AKIA|ASIA)[A-Z0-9]{16}|gh[pors]_[A-Za-z0-9]{30,}|AIza[A-Za-z0-9_-]{35}|sk-[A-Za-z0-9_-]{24,}')
errors = []
paths = subprocess.check_output(["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard"]).decode().split("\0")
for name in filter(None, paths):
    path = Path(name)
    if path.is_symlink():
        if not path.exists() or not path.resolve().is_relative_to(Path.cwd()):
            errors.append(f"Broken or external link: {path}")
        continue
    if not path.is_file():
        continue
    data = path.read_bytes()
    if b"\0" not in data and secret.search(data):
        errors.append(f"Possible credential in {path}")
    try:
        if path.suffix == ".toml":
            tomllib.loads(data.decode())
        elif path.suffix in (".json", ".jsonc"):
            text = data.decode()
            if path.suffix == ".jsonc" or any(x in path.parts for x in ("VSCodium", "zed")):
                text = tokens.sub(lambda m: " " if m[0].startswith("/") else m[0], text)
                text = commas.sub(lambda m: "" if m[0] == "," else m[0], text)
            json.loads(text)
        elif name.startswith(".config/hypr/") and path.suffix == ".lua":
            for module in re.findall(r'require\("((?:config|lib)\.[\w.]+)"\)', data.decode()):
                if not Path(".config/hypr", module.replace(".", "/") + ".lua").is_file():
                    errors.append(f"Missing {module} in {path}")
    except ValueError as exc:
        errors.append(f"{name}: {exc}")
if errors:
    raise SystemExit("\n".join(errors))
print("Config, symlink and credential checks passed")
