#!/usr/bin/env bash
set -euo pipefail

command -v plasmashell >/dev/null 2>&1 || {
    printf 'No se encontró plasmashell; no se puede comprobar compatibilidad.\n' >&2
    exit 1
}
version="$(plasmashell --version 2>/dev/null | sed -nE 's/.* ([0-9]+\.[0-9]+(\.[0-9]+)?).*/\1/p' | head -n1)"
[[ -n "$version" ]] || {
    printf 'No se pudo detectar la versión de KDE Plasma.\n' >&2
    exit 1
}
major="${version%%.*}"
(( major >= 6 )) || {
    printf 'Panel Colorizer requiere Plasma 6 en esta configuración (detectado: %s).\n' "$version" >&2
    exit 1
}
metadata="${XDG_DATA_HOME:-$HOME/.local/share}/plasma/plasmoids/luisbocanegra.panel.colorizer/metadata.json"
if [[ -r "$metadata" ]]; then
    read -r plugin_version minimum_plasma < <(python3 - "$metadata" <<'PY'
import json
import sys
from pathlib import Path

data = json.loads(Path(sys.argv[1]).read_text())
print(data["KPlugin"].get("Version", "unknown"), data.get("X-Plasma-API-Minimum-Version", "unknown"))
PY
    )
    printf 'KDE Plasma %s / Panel Colorizer %s (API mínima %s) detectados.\n' \
        "$version" "$plugin_version" "$minimum_plasma"
else
    printf 'KDE Plasma %s detectado; Panel Colorizer se instalará desde la revisión fijada.\n' "$version"
fi
printf 'El plugin incluye código C++; la compatibilidad binaria debe reevaluarse tras actualizar Plasma.\n'
