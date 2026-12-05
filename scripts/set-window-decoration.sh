#!/usr/bin/env bash
set -euo pipefail

source_theme="${HOME}/.local/share/aurorae/themes/WhiteSurLiquid-dark"
target_theme="${HOME}/.local/share/aurorae/themes/CachyRound"

command -v kwriteconfig6 >/dev/null 2>&1 || {
    printf 'kwriteconfig6 no está disponible.\n' >&2
    exit 1
}
command -v qdbus6 >/dev/null 2>&1 || {
    printf 'qdbus6 no está disponible; se guardará la configuración, pero no se recargará KWin.\n' >&2
}

if [[ ! -d "$source_theme" ]]; then
    printf 'Falta el tema Aurorae WhiteSurLiquid-dark; instala ese tema y vuelve a ejecutar este script.\n' >&2
    exit 1
fi

if [[ ! -d "$target_theme" ]]; then
    install -d "$target_theme"
    cp -a -- "$source_theme/." "$target_theme/"
    # Keep the upstream GPL attribution and change only the installed theme ID.
    mv -- "$target_theme/WhiteSurLiquid-darkrc" "$target_theme/CachyRoundrc"
    sed -i \
        -e 's/WhiteSurLiquid-dark/CachyRound/g' \
        -e 's/WhiteSurLiquid dark/CachyRound/g' \
        "$target_theme/metadata.desktop" "$target_theme/metadata.json"
    sed -i \
        -e 's/#e9524a/#ed6058/Ig' \
        -e 's/#f1ae1b/#f4bf4f/Ig' \
        -e 's/#59c837/#61c554/Ig' \
        "$target_theme/close.svg" \
        "$target_theme/minimize.svg" \
        "$target_theme/maximize.svg" \
        "$target_theme/restore.svg"
fi

# Aurorae uses the theme's button SVGs, with the same conventional right-side
# order as Breeze: minimize, maximize/restore, close. This makes no left/right
# placement change and leaves the button actions untouched.
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key library org.kde.kwin.aurorae
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key theme __aurorae__svg__CachyRound
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnLeft ''
kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnRight IAX

if command -v qdbus6 >/dev/null 2>&1; then
    qdbus6 org.kde.KWin /KWin org.kde.KWin.reconfigure
fi
printf 'Decoración CachyRound aplicada: controles circulares a la derecha (minimizar, maximizar, cerrar).\n'
