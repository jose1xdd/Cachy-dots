#!/usr/bin/env bash
set -euo pipefail

desktop_id=org.gnome.Nautilus.desktop
desktop_file="/usr/share/applications/$desktop_id"
if [[ ! -f "$desktop_file" ]]; then
    printf 'Nautilus no está instalado. Instálalo con: sudo pacman -S --needed nautilus\n' >&2
    exit 1
fi
command -v xdg-mime >/dev/null 2>&1 || {
    printf 'xdg-mime no está disponible.\n' >&2
    exit 1
}

xdg-mime default "$desktop_id" inode/directory
xdg-mime default "$desktop_id" application/x-gnome-saved-search
default="$(xdg-mime query default inode/directory)"
[[ "$default" == "$desktop_id" ]] || {
    printf 'No se pudo verificar Nautilus como gestor de archivos predeterminado (actual: %s).\n' "$default" >&2
    exit 1
}
printf 'Nautilus es el gestor de archivos predeterminado.\n'
