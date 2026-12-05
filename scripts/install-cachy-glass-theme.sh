#!/usr/bin/env bash
set -euo pipefail

repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
source_dir="$repo/themes/cachy-glass"
target_dir="${XDG_DATA_HOME:-$HOME/.local/share}/plasma/desktoptheme/cachy-glass"
state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/cachy-dots/theme-backups"

command -v python3 >/dev/null 2>&1 || { printf 'Falta python3.\n' >&2; exit 1; }
command -v plasma-apply-desktoptheme >/dev/null 2>&1 || {
    printf 'Falta plasma-apply-desktoptheme.\n' >&2
    exit 1
}
[[ -r "$source_dir/generate.py" ]] || { printf 'No existe el generador del tema.\n' >&2; exit 1; }

python3 "$repo/scripts/generate-glass-palette.py"

if [[ -d "$target_dir" ]]; then
    stamp="$(date +%Y%m%d-%H%M%S)"
    mkdir -p -- "$state_dir"
    cp -a -- "$target_dir" "$state_dir/cachy-glass-$stamp"
    printf 'Backup del tema: %s/cachy-glass-%s\n' "$state_dir" "$stamp"
fi

python3 "$source_dir/generate.py"
install -d -- "$target_dir"
cp -a -- "$source_dir/." "$target_dir/"
plasma-apply-desktoptheme default
plasma-apply-desktoptheme cachy-glass
printf 'Cachy Glass aplicado.\n'
