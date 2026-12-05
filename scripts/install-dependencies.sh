#!/usr/bin/env bash
set -euo pipefail

dry_run=false
if [[ "${1:-}" == --dry-run ]]; then
    dry_run=true
elif [[ $# -gt 0 && "$1" != --apply ]]; then
    printf 'Uso: %s [--dry-run|--apply]\n' "$0" >&2
    exit 2
fi

[[ -r /etc/os-release ]] || { printf 'No se pudo detectar la distribución.\n' >&2; exit 1; }
. /etc/os-release
[[ "${ID:-}" == arch || "${ID:-}" == cachyos ]] || {
    printf 'Este instalador solo gestiona paquetes en Arch/CachyOS.\n' >&2
    exit 1
}

packages=(inter-font gamemode nautilus ddcutil)
if command -v pacman >/dev/null 2>&1; then
    missing=()
    for package in "${packages[@]}"; do
        pacman -Q "$package" >/dev/null 2>&1 || missing+=("$package")
    done
else
    printf 'pacman no está disponible.\n' >&2
    exit 1
fi

if ((${#missing[@]} == 0)); then
    printf 'Las dependencias opcionales ya están instaladas.\n'
    exit 0
fi
if [[ "$dry_run" == true ]]; then
    printf 'DRY-RUN: instalaría con pacman: %s\n' "${missing[*]}"
    exit 0
fi

command -v sudo >/dev/null 2>&1 || { printf 'sudo no está disponible.\n' >&2; exit 1; }
sudo pacman -S --needed "${missing[@]}"
