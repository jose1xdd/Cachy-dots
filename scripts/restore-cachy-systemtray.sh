#!/usr/bin/env bash
set -euo pipefail

state_root="${XDG_STATE_HOME:-$HOME/.local/state}/cachy-dots/systemtray-backups"
environment_dir="${XDG_CONFIG_HOME:-$HOME/.config}/environment.d"
environment_file="$environment_dir/90-cachy-glass-systemtray.conf"
config_file="${XDG_CONFIG_HOME:-$HOME/.config}/plasma-org.kde.plasma.desktop-appletsrc"

backup="${1:-}"
if [[ -z "$backup" ]]; then
    backup="$(find "$state_root" -mindepth 1 -maxdepth 1 -type d -printf '%p\n' 2>/dev/null | sort | tail -n 1)"
fi
[[ -n "$backup" && -r "$backup/plasma-org.kde.plasma.desktop-appletsrc" ]] || {
    printf 'No se encontró un backup válido de System Tray en %s.\n' "$state_root" >&2
    exit 1
}

cp -- "$backup/plasma-org.kde.plasma.desktop-appletsrc" "$config_file"
plugin_target="${HOME}/.local/lib/qt6/plugins/plasma/applets/org.cachydots.plasma.systemtray.so"
if [[ -e "$backup/plugin-existed" ]]; then
    install -D -m 0644 -- "$backup/systemtray-plugin.so" "$plugin_target"
elif [[ -e "$backup/plugin-missing" ]]; then
    rm -f -- "$plugin_target"
fi
if [[ -e "$backup/environment-file-existed" ]]; then
    cp -- "$backup/environment.d.conf" "$environment_file"
else
    rm -f -- "$environment_file"
fi
old_plugin_path="$(cat "$backup/qt-plugin-path-before")"
if [[ -n "$old_plugin_path" ]]; then
    systemctl --user set-environment "QT_PLUGIN_PATH=$old_plugin_path"
else
    systemctl --user unset-environment QT_PLUGIN_PATH
fi
systemctl --user restart plasma-plasmashell.service
printf 'System Tray nativo restaurado desde %s. El plugin local queda instalado pero inactivo.\n' "$backup"
