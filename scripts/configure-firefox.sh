#!/usr/bin/env bash
set -euo pipefail

repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
profiles_ini="${XDG_CONFIG_HOME:-$HOME/.config}/mozilla/firefox/profiles.ini"
source_pref="$repo/config/firefox/user.js"

[[ -f "$profiles_ini" ]] || {
    printf 'No se encontró profiles.ini de Firefox: %s\n' "$profiles_ini" >&2
    exit 1
}

profile_path="$(python3 - "$profiles_ini" <<'PY'
import configparser
from pathlib import Path
import sys

ini = Path(sys.argv[1])
config = configparser.ConfigParser()
config.read(ini)

def resolve(section):
    if "path" not in config[section]:
        return None
    path = Path(config[section]["path"])
    if config[section].get("isrelative", "1") == "1":
        path = ini.parent / path
    return path

# Prefer the profile Firefox selected for this installation.
install_defaults = [
    config[section]["default"]
    for section in config.sections()
    if section.startswith("Install") and config[section].get("default")
]
for section in config.sections():
    if section.startswith("Profile") and config[section].get("path") in install_defaults:
        candidate = resolve(section)
        if candidate and (candidate / "prefs.js").exists():
            print(candidate)
            raise SystemExit(0)

# Fall back to the profile marked Default in profiles.ini.
for section in config.sections():
    if section.startswith("Profile") and config[section].get("Default") == "1":
        candidate = resolve(section)
        if candidate and (candidate / "prefs.js").exists():
            print(candidate)
            raise SystemExit(0)

raise SystemExit("No se pudo identificar un perfil activo de Firefox")
PY
)"

mkdir -p "$profile_path"
target="$profile_path/user.js"
python3 - "$source_pref" "$target" <<'PY'
from pathlib import Path
import re
import sys

source = Path(sys.argv[1]).read_text().strip()
target = Path(sys.argv[2])
current = target.read_text() if target.exists() else ""
pref = re.compile(r'(?m)^\s*user_pref\("browser\.tabs\.inTitlebar",.*?\);\s*$')
if pref.search(current):
    current = pref.sub(source, current)
else:
    current = current.rstrip() + ("\n\n" if current.strip() else "") + source + "\n"
target.write_text(current)
PY
chmod 0600 "$target"
printf 'Firefox usará la barra de título de KWin. Reinicia Firefox para ver los botones CachyRound.\n'
