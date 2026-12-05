#!/usr/bin/env bash
set -euo pipefail

kwin_config="${XDG_CONFIG_HOME:-$HOME/.config}/kwinrc"
desktop_manager="org.kde.KWin.VirtualDesktopManager"
kwin_service="org.kde.KWin"
desktop_manager_path="/VirtualDesktopManager"

command -v qdbus6 >/dev/null 2>&1 || exit 0
command -v kreadconfig6 >/dev/null 2>&1 || exit 0

# KWin restores the last desktop before KDE autostart jobs run. Wait briefly
# for session restoration to settle, then select the first configured desktop.
first_id=""
for _ in {1..30}; do
    first_id="$(kreadconfig6 --file "$kwin_config" --group Desktops --key Id_1 --default '')"
    if [[ "$first_id" =~ ^[[:xdigit:]-]{36}$ ]] && \
       qdbus6 "$kwin_service" "$desktop_manager_path" \
            "$desktop_manager.current" >/dev/null 2>&1; then
        break
    fi
    first_id=""
    sleep 1
done

[[ -n "$first_id" ]] || exit 0
sleep 3

current_id="$(qdbus6 "$kwin_service" "$desktop_manager_path" \
    org.kde.KWin.VirtualDesktopManager.current 2>/dev/null || true)"
if [[ "$current_id" != "$first_id" ]]; then
    qdbus6 "$kwin_service" "$desktop_manager_path" \
        org.freedesktop.DBus.Properties.Set "$desktop_manager" current "$first_id"
fi
