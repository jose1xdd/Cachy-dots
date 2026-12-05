#!/usr/bin/env bash
set -euo pipefail

repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
package="$repo/widgets/org.liquidglass.controlcenter"
target="${XDG_DATA_HOME:-$HOME/.local/share}/plasma/plasmoids/org.liquidglass.controlcenter"
command -v kpackagetool6 >/dev/null 2>&1 || { printf 'Falta kpackagetool6.\n' >&2; exit 1; }
command -v python3 >/dev/null 2>&1 || { printf 'Falta python3.\n' >&2; exit 1; }
[[ -r "$package/metadata.json" ]] || { printf 'No está el paquete versionado: %s\n' "$package" >&2; exit 1; }
python3 "$repo/scripts/generate-glass-palette.py"
if [[ -d "$target" ]]; then
    state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/cachy-dots/control-center-backups"
    stamp=$(date +%Y%m%d-%H%M%S)
    mkdir -p "$state_dir"
    cp -a "$target" "$state_dir/installed-$stamp"
    kpackagetool6 --type Plasma/Applet --upgrade "$package"
    printf 'Backup anterior: %s/installed-%s\n' "$state_dir" "$stamp"
else
    kpackagetool6 --type Plasma/Applet --install "$package"
fi
printf 'Cachy Liquid Glass Control Center instalado para el usuario con diálogo anclado y fondo de cristal sin contorno duplicado.\n'
