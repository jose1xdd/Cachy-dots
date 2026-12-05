#!/usr/bin/env bash
set -euo pipefail

case "${1:-}" in
    light) gtk_theme=Breeze; icon_theme=Reversal ;;
    dark|gaming) gtk_theme=Breeze-Dark; icon_theme=Reversal-dark ;;
    *) printf 'Uso: %s light|dark|gaming\n' "$0" >&2; exit 2 ;;
esac

set_ini() {
    local file="$1" key="$2" value="$3" dir tmp
    dir="$(dirname -- "$file")"
    mkdir -p "$dir"
    tmp="$(mktemp "$dir/.settings.XXXXXX")"
    if [[ -f "$file" ]]; then
        awk -v key="$key" -v value="$value" '
            /^\[Settings\][[:space:]]*$/ {
                if (inside && !found) print key "=" value
                inside=1
                seen=1
                print
                next
            }
            /^\[/ {
                if (inside && !found) print key "=" value
                inside=0
            }
            inside && index($0, key "=") == 1 {
                print key "=" value
                found=1
                next
            }
            { print }
            END {
                if (inside && !found) print key "=" value
                if (!seen) {
                    print ""
                    print "[Settings]"
                    print key "=" value
                }
            }
        ' "$file" > "$tmp"
        chmod --reference="$file" "$tmp"
    else
        printf '[Settings]\n%s=%s\n' "$key" "$value" > "$tmp"
        chmod 0644 "$tmp"
    fi
    mv -f -- "$tmp" "$file"
}

set_ini "$HOME/.config/gtk-3.0/settings.ini" gtk-theme-name "$gtk_theme"
set_ini "$HOME/.config/gtk-4.0/settings.ini" gtk-theme-name "$gtk_theme"
set_ini "$HOME/.config/gtk-3.0/settings.ini" gtk-icon-theme-name "$icon_theme"
set_ini "$HOME/.config/gtk-4.0/settings.ini" gtk-icon-theme-name "$icon_theme"
set_ini "$HOME/.config/gtk-3.0/settings.ini" gtk-font-name "Inter, 10"
set_ini "$HOME/.config/gtk-4.0/settings.ini" gtk-font-name "Inter, 10"

gtkrc="$HOME/.gtkrc-2.0"
tmp="$(mktemp "$HOME/.gtkrc.XXXXXX")"
if [[ -f "$gtkrc" ]]; then
    awk -v theme="$gtk_theme" -v icon="$icon_theme" '
        /^[[:space:]]*gtk-theme-name[[:space:]]*=/ {
            print "gtk-theme-name=\"" theme "\""; themeFound=1; next
        }
        /^[[:space:]]*gtk-icon-theme-name[[:space:]]*=/ {
            print "gtk-icon-theme-name=\"" icon "\""; iconFound=1; next
        }
        /^[[:space:]]*gtk-font-name[[:space:]]*=/ {
            print "gtk-font-name=\"Inter, 10\""; fontFound=1; next
        }
        { print }
        END {
            if (!themeFound) print "gtk-theme-name=\"" theme "\""
            if (!iconFound) print "gtk-icon-theme-name=\"" icon "\""
            if (!fontFound) print "gtk-font-name=\"Inter, 10\""
        }
    ' "$gtkrc" > "$tmp"
    chmod --reference="$gtkrc" "$tmp"
else
    printf 'gtk-theme-name="%s"\ngtk-icon-theme-name="%s"\ngtk-font-name="Inter, 10"\n' \
        "$gtk_theme" "$icon_theme" > "$tmp"
    chmod 0644 "$tmp"
fi
mv -f -- "$tmp" "$gtkrc"
