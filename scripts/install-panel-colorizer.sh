#!/usr/bin/env bash
set -euo pipefail

commit=e3c71af640bf93c291be0843924821c891221c7e
sha256=9344edd41a030ae7e2dca43fbca5f0cbaa6ce282f2aefd6c723f2cd7a2ddfe95
if [[ "${1:-}" == --dry-run ]]; then
    printf 'DRY-RUN: instalaría Panel Colorizer desde el commit fijado %s\n' "$commit"
    exit 0
fi
[[ $# -eq 0 ]] || { printf 'Uso: %s [--dry-run]\n' "$0" >&2; exit 2; }
repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
"$repo/check-panel-colorizer-compatibility.sh"
cache="${XDG_CACHE_HOME:-$HOME/.cache}/cachy-dots"
archive="$cache/plasma-panel-colorizer-$commit.tar.gz"
source="$cache/plasma-panel-colorizer-$commit"
build="$cache/plasma-panel-colorizer-build"

for cmd in curl tar sha256sum cmake kpackagetool6; do
    command -v "$cmd" >/dev/null 2>&1 || { printf 'Falta el requisito: %s\n' "$cmd" >&2; exit 1; }
done
mkdir -p "$cache"
if [[ ! -f "$archive" ]] || [[ "$(sha256sum "$archive" | cut -d' ' -f1)" != "$sha256" ]]; then
    curl --fail --location --silent --show-error \
        "https://api.github.com/repos/luisbocanegra/plasma-panel-colorizer/tarball/$commit" \
        --output "$archive"
fi
echo "$sha256  $archive" | sha256sum --check --status || {
    rm -f -- "$archive"
    printf 'Falló la verificación SHA-256 de Panel Colorizer.\n' >&2
    exit 1
}
rm -rf -- "$source"
mkdir -p "$source"
tar -xzf "$archive" -C "$source" --strip-components=1
cmake -S "$source" -B "$build" -DBUILD_PLUGIN=ON \
    -DCMAKE_INSTALL_PREFIX="$HOME/.local" -DCMAKE_BUILD_TYPE=Release
cmake --build "$build" --parallel
cmake --install "$build"
chmod 700 "$HOME/.local/share/plasma/plasmoids/luisbocanegra.panel.colorizer/contents/ui/tools/"*.sh
if kpackagetool6 --type Plasma/Applet --show luisbocanegra.panel.colorizer >/dev/null 2>&1; then
    kpackagetool6 --type Plasma/Applet --upgrade "$source/package"
else
    kpackagetool6 --type Plasma/Applet --install "$source/package"
fi
"$(dirname -- "${BASH_SOURCE[0]}")/setup-panel-colorizer-env.sh"
printf 'Panel Colorizer fijado al commit %s; plugin C++ instalado en ~/.local.\n' "$commit"
printf 'Reinicia plasmashell o vuelve a iniciar sesión antes de usar el desenfoque.\n'
