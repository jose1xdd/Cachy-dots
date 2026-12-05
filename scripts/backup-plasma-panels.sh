#!/usr/bin/env bash
set -euo pipefail
config="${XDG_CONFIG_HOME:-$HOME/.config}/plasma-org.kde.plasma.desktop-appletsrc"
backup_dir="${XDG_STATE_HOME:-$HOME/.local/state}/cachy-dots/panel-backups"
[[ -r "$config" ]] || { printf 'No se encontró %s\n' "$config" >&2; exit 1; }
mkdir -p "$backup_dir"
if [[ "${1:-}" == --baseline ]]; then
    baseline="$backup_dir/plasma-org.kde.plasma.desktop-appletsrc-baseline.bak"
    if [[ -e "$baseline" ]]; then
        printf 'El backup original ya existe; no se sobrescribió: %s\n' "$baseline"
        exit 0
    fi
    cp --reflink=auto -- "$config" "$baseline"
    chmod 0600 "$baseline"
    printf 'Backup inicial de paneles guardado: %s\n' "$baseline"
    exit 0
fi
backup="$backup_dir/plasma-org.kde.plasma.desktop-appletsrc-$(date +%Y%m%d-%H%M%S).bak"
cp --reflink=auto -- "$config" "$backup"
chmod 0600 "$backup"
printf 'Backup de paneles guardado: %s\n' "$backup"
