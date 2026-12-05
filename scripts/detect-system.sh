#!/usr/bin/env bash
set -euo pipefail

section() { printf '\n%s\n' "$1"; }

section "Sistema"
if [[ -r /etc/os-release ]]; then
    . /etc/os-release
    printf 'Distribución: %s (%s)\n' "${PRETTY_NAME:-unknown}" "${ID_LIKE:-${ID:-unknown}}"
else
    printf 'Distribución: desconocida (/etc/os-release no disponible)\n'
fi
printf 'Kernel: %s\n' "$(uname -r)"

section "KDE / sesión"
if command -v plasmashell >/dev/null 2>&1; then
    plasmashell --version 2>&1 | head -n1
else
    printf 'plasmashell no encontrado\n'
fi
if command -v kwin_wayland >/dev/null 2>&1; then
    kwin_wayland --version 2>&1 | head -n1
fi
printf 'Tipo de sesión: %s\n' "${XDG_SESSION_TYPE:-desconocido}"
printf 'Escritorio: %s\n' "${XDG_CURRENT_DESKTOP:-${DESKTOP_SESSION:-desconocido}}"

section "CPU y memoria"
if command -v lscpu >/dev/null 2>&1; then
    lscpu | grep -E '^(Model name|Nombre del modelo):' | head -n1 || true
fi
if command -v free >/dev/null 2>&1; then
    free -h | awk '/^Mem:/ {print "RAM total: " $2}'
fi

section "Gráficos"
if command -v lspci >/dev/null 2>&1; then
    lspci -nnk | awk '
        /VGA compatible controller|3D controller|Display controller/ {show=1; print; next}
        show && /Kernel driver in use|Kernel modules/ {print; next}
        show {show=0}
    '
else
    printf 'lspci no disponible\n'
fi

section "Pantallas"
if command -v kscreen-doctor >/dev/null 2>&1; then
    kscreen-doctor -o 2>/dev/null |
        sed -E 's/\x1B\[[0-9;]*[[:alpha:]]//g' |
        grep -E '^(Output:|[[:space:]]*(enabled|connected|Modes:|Vrr:|HDR:|Geometry:|Scale:))' || true
else
    printf 'kscreen-doctor no disponible\n'
fi

section "Iconos y esquema activos"
if command -v kreadconfig6 >/dev/null 2>&1; then
    printf 'Iconos: '
    kreadconfig6 --file kdeglobals --group Icons --key Theme 2>/dev/null || true
    printf 'Esquema de color: '
    kreadconfig6 --file kdeglobals --group General --key ColorScheme 2>/dev/null || true
    printf 'Look and Feel: '
    kreadconfig6 --file kdeglobals --group KDE --key LookAndFeelPackage 2>/dev/null || true
fi

section "Gaming (solo detección)"
for package in steam lutris heroic-games-launcher gamemode mangohud; do
    if command -v pacman >/dev/null 2>&1 && pacman -Q "$package" >/dev/null 2>&1; then
        pacman -Q "$package"
    fi
done
