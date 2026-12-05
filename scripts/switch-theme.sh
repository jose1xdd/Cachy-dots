#!/usr/bin/env bash
set -euo pipefail

repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
profile="${1:-}"
dry_run=false
case "$#" in
    1) ;;
    2)
        [[ "$2" == --dry-run ]] || { printf 'Opción no válida: %s\n' "$2" >&2; exit 2; }
        dry_run=true
        ;;
    *) printf 'Uso: %s light|dark|gaming [--dry-run]\n' "$0" >&2; exit 2 ;;
esac
case "$profile" in
    light)
        lookandfeel=org.kde.breeze.desktop
        colorscheme=BreezeLight
        accent='#168bff'
        icon_theme=light
        wallpaper=light-abstract.svg
        ;;
    dark)
        lookandfeel=org.kde.breezedark.desktop
        colorscheme=BreezeDark
        accent='#168bff'
        icon_theme=dark
        wallpaper=dark-abstract.svg
        ;;
    gaming)
        lookandfeel=org.kde.breezedark.desktop
        colorscheme=BreezeDark
        accent='#168bff'
        icon_theme=dark
        wallpaper=dark-abstract.svg
        ;;
    *) printf 'Uso: %s light|dark|gaming\n' "$0" >&2; exit 2 ;;
esac

for cmd in plasma-apply-lookandfeel plasma-apply-colorscheme plasma-apply-wallpaperimage \
    kwriteconfig6; do
    command -v "$cmd" >/dev/null 2>&1 || {
        printf 'Falta la herramienta requerida: %s\n' "$cmd" >&2
        exit 1
    }
done

if [[ "$dry_run" == true ]]; then
    printf 'DRY-RUN: aplicaría %s, %s, Reversal-%s y %s\n' \
        "$lookandfeel" "$colorscheme" "$icon_theme" "$wallpaper"
    exit 0
fi

wallpaper_src="$repo/wallpapers/$wallpaper"
wallpaper_dest="${XDG_DATA_HOME:-$HOME/.local/share}/wallpapers/Cachy-dots/$wallpaper"
install -d "$(dirname -- "$wallpaper_dest")"
install -m 0644 "$wallpaper_src" "$wallpaper_dest"

plasma-apply-lookandfeel --apply "$lookandfeel"
plasma-apply-colorscheme --accent-color "$accent" "$colorscheme"
"$repo/scripts/set-icon-theme.sh" "$icon_theme"
"$repo/scripts/set-gtk-theme.sh" "$profile"
"$repo/scripts/set-kitty-profile.sh" "$profile"
plasma-apply-wallpaperimage "$wallpaper_dest"

if command -v kwriteconfig6 >/dev/null 2>&1; then
    kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle Breeze
    for key in font menuFont toolBarFont; do
        kwriteconfig6 --file kdeglobals --group General --key "$key" 'Inter,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1'
    done
    kwriteconfig6 --file kdeglobals --group General --key smallestReadableFont 'Inter,8,-1,5,400,0,0,0,0,0,0,0,0,0,0,1'
    kwriteconfig6 --file kglobalshortcutsrc --group krunner --key Search 'Meta+Space,Alt+Space,Search'
    install -d "$HOME/.config/cachy-dots"
    printf '%s\n' "$profile" > "$HOME/.config/cachy-dots/profile"
fi
"$repo/scripts/set-window-decoration.sh"
printf 'Perfil %s aplicado. KRunner: Meta+Space (también Alt+Space).\n' "$profile"
