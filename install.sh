#!/usr/bin/env bash
set -euo pipefail

repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
dry_run=0
modules=()

usage() {
    cat <<'EOF'
Uso: ./install.sh [--kitty] [--icons] [--panel-colorizer] [--glass-theme] [--glass-tray] [--software-store] [--dry-run]
     ./install.sh --detect

Solo se aplican módulos seleccionados. Reversal no cambia automáticamente el
tema activo. Dry-run no modifica archivos; Panel Colorizer respalda el panel antes
de aplicarse. No requiere root.
EOF
}

while (($#)); do
    case "$1" in
        --kitty) modules+=(kitty) ;;
        --icons) modules+=(icons) ;;
        --panel-colorizer) modules+=(panel-colorizer) ;;
        --glass-theme) modules+=(glass-theme) ;;
        --glass-tray) modules+=(glass-tray) ;;
        --software-store) modules+=(software-store) ;;
        --detect) exec "$repo/scripts/detect-system.sh" ;;
        --dry-run) dry_run=1 ;;
        -h|--help) usage; exit 0 ;;
        *) usage >&2; exit 2 ;;
    esac
    shift
done

[[ ${#modules[@]} -gt 0 ]] || { usage >&2; exit 2; }

for module in "${modules[@]}"; do
    case "$module" in
        kitty)
            source="$repo/config/kitty/kitty.conf"
            target="$HOME/.config/kitty/kitty.conf"
            if [[ "$dry_run" == 1 ]]; then
                printf 'DRY-RUN: instalaría %s en %s\n' "$source" "$target"
                if [[ ! -e "$HOME/.config/kitty/current-theme.conf" ]]; then
                    printf 'DRY-RUN: establecería Kitty Dark como perfil inicial\n'
                fi
                printf 'DRY-RUN: establecería Kitty como terminal KDE predeterminado\n'
                continue
            fi
            if [[ -e "$target" ]] && cmp -s "$source" "$target"; then
                printf 'El archivo kitty.conf ya coincide; verificaré el perfil y el terminal predeterminado.\n'
            else
                mkdir -p "$(dirname -- "$target")"
                install -m 0644 -- "$source" "$target"
            fi
            if [[ ! -e "$HOME/.config/kitty/current-theme.conf" ]]; then
                install -m 0644 -- "$repo/profiles/dark/kitty.conf" "$HOME/.config/kitty/current-theme.conf"
            fi
            "$repo/scripts/set-default-terminal.sh"
            printf 'Kitty configurado como terminal predeterminado.\n'
            ;;
        icons)
            if [[ "$dry_run" == 1 ]]; then
                "$repo/scripts/install-reversal.sh" --dry-run
            else
                "$repo/scripts/install-reversal.sh" --apply
            fi
            ;;
        panel-colorizer)
            if [[ "$dry_run" == 1 ]]; then
                "$repo/scripts/install-panel-colorizer.sh" --dry-run
                printf 'DRY-RUN: haría backup del panel superior y aplicaría Glass Islands.\n'
                continue
            fi
            "$repo/scripts/check-panel-colorizer-compatibility.sh"
            "$repo/scripts/install-panel-colorizer.sh"
            "$repo/scripts/apply-panel-colorizer-preset.sh" "Glass Islands"
            ;;
        glass-theme)
            if [[ "$dry_run" == 1 ]]; then
                printf 'DRY-RUN: generaría y aplicaría Cachy Glass con backup fechado.\n'
            else
                "$repo/scripts/install-cachy-glass-theme.sh"
            fi
            ;;
        glass-tray)
            if [[ "$dry_run" == 1 ]]; then
                printf 'DRY-RUN: compilaría e instalaría el fork QML local de System Tray con backup y rollback.\n'
            else
                "$repo/scripts/install-cachy-systemtray.sh"
            fi
            ;;
        software-store)
            if [[ "$dry_run" == 1 ]]; then
                "$repo/scripts/configure-software-store.sh" --dry-run
            else
                "$repo/scripts/configure-software-store.sh" --apply
            fi
            ;;
    esac
done
