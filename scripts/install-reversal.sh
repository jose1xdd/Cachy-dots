#!/usr/bin/env bash
set -euo pipefail

repo_url="https://github.com/yeyushengfan258/Reversal-icon-theme.git"
revision="2c8122287e3bad5a6bf860ddd8c7e3b78cf4d451"
dest="${XDG_DATA_HOME:-$HOME/.local/share}/icons"
dry_run=1

usage() {
    printf 'Uso: %s [--dry-run|--apply]\n' "$0"
}

case "${1:---dry-run}" in
    --dry-run) dry_run=1 ;;
    --apply) dry_run=0 ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
esac
[[ $# -le 1 ]] || { usage >&2; exit 2; }

for cmd in git bash gtk-update-icon-cache; do
    command -v "$cmd" >/dev/null 2>&1 || {
        printf 'Falta la dependencia requerida: %s\n' "$cmd" >&2
        exit 1
    }
done

has_light=0
has_dark=0
[[ -d "$dest/Reversal" ]] && has_light=1
[[ -d "$dest/Reversal-dark" ]] && has_dark=1
if ((has_light && has_dark)); then
    printf 'Reversal y Reversal-dark ya están instalados en %s; no hay cambios.\n' "$dest"
    exit 0
elif ((has_light || has_dark)); then
    printf 'Instalación parcial de Reversal en %s; no se sobrescribirá.\n' "$dest" >&2
    printf 'Revisa o elimina manualmente la variante incompleta.\n' >&2
    exit 1
fi

if [[ "$dry_run" == 1 ]]; then
    printf 'DRY-RUN: descargaría Reversal en %s\n' "$revision"
    printf 'DRY-RUN: instalaría Reversal y Reversal-dark en %s\n' "$dest"
    exit 0
fi

work="$(mktemp -d)"
trap 'rm -rf -- "$work"' EXIT
git clone --filter=blob:none --no-checkout "$repo_url" "$work/source"
git -C "$work/source" checkout --detach "$revision"
actual="$(git -C "$work/source" rev-parse HEAD)"
[[ "$actual" == "$revision" ]] || {
    printf 'El commit descargado no coincide con el pin esperado.\n' >&2
    exit 1
}

mkdir -p "$work/stage" "$dest"
# Upstream's installer was reviewed: it writes only to --dest and invokes the
# icon-cache updater. The destination here is a fresh temporary directory.
bash "$work/source/install.sh" --dest "$work/stage"
for name in Reversal Reversal-dark; do
    [[ -f "$work/stage/$name/index.theme" ]] || {
        printf 'El tema esperado no fue generado: %s\n' "$name" >&2
        exit 1
    }
done

cp -a "$work/stage/Reversal" "$work/stage/Reversal-dark" "$dest/"
printf 'Instalados Reversal y Reversal-dark en %s\n' "$dest"
printf 'Selecciona el tema desde Preferencias del sistema > Iconos.\n'
