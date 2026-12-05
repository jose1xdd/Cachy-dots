#!/usr/bin/env bash
set -euo pipefail

mode="${1:---dry-run}"
if [[ "$mode" != --dry-run && "$mode" != --apply ]]; then
    printf 'Uso: %s [--dry-run|--apply]\n' "$0" >&2
    exit 2
fi

config_file="${XDG_CONFIG_HOME:-$HOME/.config}/CachyOS/cachyos-pi.conf"
state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/cachy-dots/software-store-backups"

[[ -r /etc/os-release ]] || { printf 'No se pudo detectar la distribución.\n' >&2; exit 1; }
# shellcheck disable=SC1091
. /etc/os-release
[[ "${ID:-}" == arch || "${ID:-}" == cachyos ]] || {
    printf 'Este módulo solo es compatible con Arch/CachyOS.\n' >&2
    exit 1
}
command -v pacman >/dev/null 2>&1 || { printf 'pacman no está disponible.\n' >&2; exit 1; }
command -v kwriteconfig6 >/dev/null 2>&1 || { printf 'kwriteconfig6 no está disponible.\n' >&2; exit 1; }
command -v kreadconfig6 >/dev/null 2>&1 || { printf 'kreadconfig6 no está disponible.\n' >&2; exit 1; }

packages=(cachyos-packageinstaller flatpak)
missing=()
for package in "${packages[@]}"; do
    pacman -Q "$package" >/dev/null 2>&1 || missing+=("$package")
done

if [[ "$mode" == --dry-run ]]; then
    if ((${#missing[@]})); then
        printf 'DRY-RUN: instalaría con Polkit/pacman: %s\n' "${missing[*]}"
    else
        printf 'La tienda y Flatpak ya están instalados.\n'
    fi
    if command -v flatpak >/dev/null 2>&1 && flatpak remotes --system --columns=name 2>/dev/null | grep -Fxq flathub; then
        printf 'Flathub ya está configurado como remoto del sistema.\n'
    else
        printf 'DRY-RUN: añadiría Flathub como remoto Flatpak del sistema.\n'
    fi
    printf 'DRY-RUN: fijaría tema Tokyo Night oscuro y desactivaría AUR/AppImage en la tienda.\n'
    printf 'DRY-RUN: guardaría una copia reversible de %s.\n' "$config_file"
    exit 0
fi

command -v pkexec >/dev/null 2>&1 || { printf 'pkexec no está disponible para la instalación autorizada.\n' >&2; exit 1; }
if ((${#missing[@]})); then
    pkexec pacman -S --needed "${missing[@]}"
fi

if ! flatpak remotes --system --columns=name | grep -Fxq flathub; then
    pkexec flatpak remote-add --system --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
fi

timestamp="$(date +%Y%m%d-%H%M%S)"
backup_dir="$state_dir/$timestamp"
mkdir -p -- "$backup_dir" "$(dirname -- "$config_file")"
if [[ -e "$config_file" ]]; then
    cp -a -- "$config_file" "$backup_dir/cachyos-pi.conf"
    printf 'present\n' > "$backup_dir/config-state"
else
    printf 'absent\n' > "$backup_dir/config-state"
fi
printf '%s\n' "$backup_dir" > "$state_dir/latest"

kwriteconfig6 --file "$config_file" --group appearance --key theme tokyonight
kwriteconfig6 --file "$config_file" --group appearance --key mode dark
kwriteconfig6 --file "$config_file" --group aur --key enabled false
kwriteconfig6 --file "$config_file" --group flatpak --key enabled true
kwriteconfig6 --file "$config_file" --group appimage --key enabled false

[[ "$(kreadconfig6 --file "$config_file" --group appearance --key theme)" == tokyonight ]]
[[ "$(kreadconfig6 --file "$config_file" --group appearance --key mode)" == dark ]]
[[ "$(kreadconfig6 --file "$config_file" --group aur --key enabled)" == false ]]
[[ "$(kreadconfig6 --file "$config_file" --group flatpak --key enabled)" == true ]]
[[ "$(kreadconfig6 --file "$config_file" --group appimage --key enabled)" == false ]]

printf 'Tienda configurada. Reinicia CachyOS Package Installer para cargar los cambios.\n'
printf 'Backup: %s\n' "$backup_dir"
