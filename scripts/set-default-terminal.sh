#!/usr/bin/env bash
set -euo pipefail

command -v konsole >/dev/null 2>&1 || {
    printf 'Konsole no está instalado.\n' >&2
    exit 1
}
command -v kwriteconfig6 >/dev/null 2>&1 || {
    printf 'kwriteconfig6 no está disponible; KDE Plasma 6 es necesario.\n' >&2
    exit 1
}
[[ -f /usr/share/applications/org.kde.konsole.desktop ]] || {
    printf 'No se encuentra /usr/share/applications/org.kde.konsole.desktop.\n' >&2
    exit 1
}

kwriteconfig6 --file kdeglobals --group General --key TerminalApplication konsole
kwriteconfig6 --file kdeglobals --group General --key TerminalService org.kde.konsole.desktop

application="$(kreadconfig6 --file kdeglobals --group General --key TerminalApplication)"
service="$(kreadconfig6 --file kdeglobals --group General --key TerminalService)"
if [[ "$application" != konsole || "$service" != org.kde.konsole.desktop ]]; then
    printf 'No se pudo verificar Konsole como terminal predeterminado.\n' >&2
    exit 1
fi
printf 'Terminal KDE predeterminado: %s (%s)\n' "$application" "$service"
