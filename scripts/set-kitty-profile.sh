#!/usr/bin/env bash
set -euo pipefail

repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
profile="${1:-}"
case "$profile" in
    light|dark|gaming) ;;
    *) printf 'Uso: %s light|dark|gaming\n' "$0" >&2; exit 2 ;;
esac

source="$repo/profiles/$profile/kitty.conf"
target="$HOME/.config/kitty/current-theme.conf"
[[ -f "$source" ]] || {
    printf 'No existe el perfil Kitty: %s\n' "$source" >&2
    exit 1
}
mkdir -p "$(dirname -- "$target")"
install -m 0644 -- "$source" "$target"
printf 'Perfil Kitty: %s. Abre una nueva ventana o recarga kitty.conf.\n' "$profile"
