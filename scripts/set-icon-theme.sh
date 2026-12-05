#!/usr/bin/env bash
set -euo pipefail

case "${1:-}" in
    light) theme=Reversal ;;
    dark) theme=Reversal-dark ;;
    *) printf 'Uso: %s light|dark\n' "$0" >&2; exit 2 ;;
esac

icon_root="${XDG_DATA_HOME:-$HOME/.local/share}/icons"
[[ -f "$icon_root/$theme/index.theme" ]] || {
    printf 'No se encuentra el tema instalado: %s\n' "$icon_root/$theme" >&2
    exit 1
}
for cmd in kwriteconfig6 awk; do
    command -v "$cmd" >/dev/null 2>&1 || {
        printf 'Falta la dependencia requerida: %s\n' "$cmd" >&2
        exit 1
    }
done

kwriteconfig6 --file kdeglobals --group Icons --key Theme "$theme"

set_gtk_icon() {
    local file="$1" dir tmp
    dir="$(dirname -- "$file")"
    mkdir -p "$dir"
    tmp="$(mktemp "$dir/.settings.XXXXXX")"
    if [[ -f "$file" ]]; then
        awk -v theme="$theme" '
            /^\[Settings\][[:space:]]*$/ {
                if (inside && !found) print "gtk-icon-theme-name=" theme
                inside=1
                seen=1
                print
                next
            }
            /^\[/ {
                if (inside && !found) print "gtk-icon-theme-name=" theme
                inside=0
            }
            inside && /^gtk-icon-theme-name[[:space:]]*=/ {
                print "gtk-icon-theme-name=" theme
                found=1
                next
            }
            { print }
            END {
                if (inside && !found) print "gtk-icon-theme-name=" theme
                if (!seen) {
                    print ""
                    print "[Settings]"
                    print "gtk-icon-theme-name=" theme
                }
            }
        ' "$file" > "$tmp"
        chmod --reference="$file" "$tmp"
    else
        printf '[Settings]\ngtk-icon-theme-name=%s\n' "$theme" > "$tmp"
        chmod 0644 "$tmp"
    fi
    mv -f -- "$tmp" "$file"
}

set_gtk_icon "$HOME/.config/gtk-3.0/settings.ini"
set_gtk_icon "$HOME/.config/gtk-4.0/settings.ini"

gtk2="$HOME/.gtkrc-2.0"
gtk2_dir="$(dirname -- "$gtk2")"
gtk2_tmp="$(mktemp "$gtk2_dir/.gtkrc.XXXXXX")"
if [[ -f "$gtk2" ]]; then
    awk -v theme="$theme" '
        /^[[:space:]]*gtk-icon-theme-name[[:space:]]*=/ {
            print "gtk-icon-theme-name=\"" theme "\""
            found=1
            next
        }
        { print }
        END { if (!found) print "gtk-icon-theme-name=\"" theme "\"" }
    ' "$gtk2" > "$gtk2_tmp"
    chmod --reference="$gtk2" "$gtk2_tmp"
else
    printf 'gtk-icon-theme-name="%s"\n' "$theme" > "$gtk2_tmp"
    chmod 0644 "$gtk2_tmp"
fi
mv -f -- "$gtk2_tmp" "$gtk2"

printf 'Tema de iconos configurado: %s\n' "$theme"
