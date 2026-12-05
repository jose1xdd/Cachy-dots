#!/usr/bin/env bash
set -euo pipefail
config="${XDG_CONFIG_HOME:-$HOME/.config}/plasma-org.kde.plasma.desktop-appletsrc"
repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
backup="${1:-}"
if [[ -z "$backup" ]]; then
    backup_dir="${XDG_STATE_HOME:-$HOME/.local/state}/cachy-dots/panel-backups"
    baseline="$backup_dir/plasma-org.kde.plasma.desktop-appletsrc-baseline.bak"
    if [[ -r "$baseline" ]]; then
        backup="$baseline"
    else
        backup="$(find "$backup_dir" -maxdepth 1 -type f -name 'plasma-org.kde.plasma.desktop-appletsrc-*.bak' -printf '%T@ %p\n' 2>/dev/null | sort -nr | head -1 | cut -d' ' -f2-)"
    fi
fi
[[ -n "$backup" && -r "$backup" ]] || { printf 'Uso: %s [archivo-backup]\n' "$0" >&2; exit 1; }
printf 'Esto reemplazará la configuración de paneles activa con:\n  %s\n' "$backup"
read -r -p '¿Continuar? [s/N] ' answer
[[ "$answer" == [sS] ]] || { printf 'Cancelado.\n'; exit 1; }
"$repo/scripts/backup-plasma-panels.sh"
kquitapp6 plasmashell 2>/dev/null || true
install -m 0600 -- "$backup" "$config"
kstart plasmashell >/dev/null 2>&1 &
printf 'Configuración de paneles restaurada. El estado anterior quedó respaldado; el dock y los demás paneles vuelven al backup.\n'
