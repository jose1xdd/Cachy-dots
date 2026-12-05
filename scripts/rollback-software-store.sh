#!/usr/bin/env bash
set -euo pipefail

state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/cachy-dots/software-store-backups"
config_file="${XDG_CONFIG_HOME:-$HOME/.config}/CachyOS/cachyos-pi.conf"
latest="$state_dir/latest"

[[ -r "$latest" ]] || { printf 'No se encontró un backup de la tienda en %s.\n' "$state_dir" >&2; exit 1; }
backup_dir="$(<"$latest")"
case "$backup_dir" in
    "$state_dir"/*) ;;
    *) printf 'La ruta del backup no es válida.\n' >&2; exit 1 ;;
esac
[[ -r "$backup_dir/config-state" ]] || { printf 'El backup está incompleto: %s\n' "$backup_dir" >&2; exit 1; }

if [[ "$(<"$backup_dir/config-state")" == present ]]; then
    [[ -f "$backup_dir/cachyos-pi.conf" ]] || { printf 'Falta el archivo de configuración respaldado.\n' >&2; exit 1; }
    mkdir -p -- "$(dirname -- "$config_file")"
    cp -a -- "$backup_dir/cachyos-pi.conf" "$config_file"
else
    rm -f -- "$config_file"
fi

printf 'Configuración de CachyOS Package Installer restaurada desde %s.\n' "$backup_dir"
printf 'El paquete Flatpak y el remoto Flathub se conservan; no se elimina software instalado.\n'
