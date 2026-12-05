#!/usr/bin/env bash
set -euo pipefail

repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
source_dir="$repo/widgets/cachy-glass-systemtray"
build_dir="${XDG_CACHE_HOME:-$HOME/.cache}/cachy-dots/systemtray-build"
plugin_root="${HOME}/.local/lib/qt6/plugins"
plugin_target="$plugin_root/plasma/applets/org.cachydots.plasma.systemtray.so"
config_file="${XDG_CONFIG_HOME:-$HOME/.config}/plasma-org.kde.plasma.desktop-appletsrc"
environment_dir="${XDG_CONFIG_HOME:-$HOME/.config}/environment.d"
environment_file="$environment_dir/90-cachy-glass-systemtray.conf"
state_root="${XDG_STATE_HOME:-$HOME/.local/state}/cachy-dots/systemtray-backups"

for command_name in cmake plasmashell qdbus6 kwriteconfig6 systemctl; do
    command -v "$command_name" >/dev/null 2>&1 || { printf 'Falta %s.\n' "$command_name" >&2; exit 1; }
done
command -v python3 >/dev/null 2>&1 || { printf 'Falta python3.\n' >&2; exit 1; }
python3 "$repo/scripts/generate-glass-palette.py"
plasma_version="$(plasmashell --version | awk '{print $2}')"
[[ "$plasma_version" == 6.8.* ]] || {
    printf 'Este fork está fijado a Plasma 6.8; se detectó %s.\n' "$plasma_version" >&2
    exit 1
}
[[ -r "$config_file" ]] || { printf 'No existe la configuración activa del panel.\n' >&2; exit 1; }

tray_info="$(qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '
var p=panels();
for (var i=0;i<p.length;i++) {
    if (p[i].location !== "top") continue;
    var t=p[i].widgets("org.kde.plasma.systemtray");
    if (!t.length) t=p[i].widgets("org.cachydots.plasma.systemtray");
    if (t.length) { print("TRAY="+p[i].id+":"+t[0].id+":"+t[0].type); break; }
}')"
tray_line="$(sed -n 's/^TRAY=//p' <<< "$tray_info" | head -n 1)"
[[ -n "$tray_line" ]] || { printf 'No se encontró la bandeja en el panel superior.\n' >&2; exit 1; }
IFS=: read -r panel_id tray_id tray_plugin <<< "$tray_line"

stamp="$(date +%Y%m%d-%H%M%S)"
backup="$state_root/$stamp"
mkdir -p -- "$backup" "$environment_dir" "$(dirname -- "$plugin_target")"
cp -a -- "$config_file" "$backup/plasma-org.kde.plasma.desktop-appletsrc"
if [[ -e "$plugin_target" ]]; then
    cp -a -- "$plugin_target" "$backup/systemtray-plugin.so"
    : > "$backup/plugin-existed"
else
    : > "$backup/plugin-missing"
fi
if [[ -e "$environment_file" ]]; then
    cp -a -- "$environment_file" "$backup/environment.d.conf"
    : > "$backup/environment-file-existed"
else
    : > "$backup/environment-file-missing"
fi
systemd_environment="$(systemctl --user show-environment)"
old_plugin_path="$(sed -n 's/^QT_PLUGIN_PATH=//p' <<< "$systemd_environment" | head -n 1)"
printf '%s\n' "$old_plugin_path" > "$backup/qt-plugin-path-before"
printf '%s\n' "$plugin_root" > "$backup/plugin-root"

rollback_install() {
    cp -- "$backup/plasma-org.kde.plasma.desktop-appletsrc" "$config_file"
    if [[ -e "$backup/plugin-existed" ]]; then
        cp -a -- "$backup/systemtray-plugin.so" "$plugin_target"
    else
        rm -f -- "$plugin_target"
    fi
    if [[ -e "$backup/environment-file-existed" ]]; then
        cp -- "$backup/environment.d.conf" "$environment_file"
    else
        rm -f -- "$environment_file"
    fi
    if [[ -n "$old_plugin_path" ]]; then
        systemctl --user set-environment "QT_PLUGIN_PATH=$old_plugin_path"
    else
        systemctl --user unset-environment QT_PLUGIN_PATH
    fi
    systemctl --user restart plasma-plasmashell.service || true
}

cmake -S "$source_dir" -B "$build_dir" -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF
cmake --build "$build_dir" --target org.cachydots.plasma.systemtray -j "$(nproc)"
plugin_build="$build_dir/bin/plasma/applets/org.cachydots.plasma.systemtray.so"
[[ -s "$plugin_build" ]] || { printf 'No se generó el plugin local.\n' >&2; exit 1; }
install -m 0644 -- "$plugin_build" "$plugin_target"

if [[ -n "$old_plugin_path" && ":$old_plugin_path:" != *":$plugin_root:"* ]]; then
    printf 'QT_PLUGIN_PATH=%s:%s\n' "$plugin_root" "$old_plugin_path" > "$environment_file"
else
    cp -- "$repo/config/environment.d/90-cachy-glass-systemtray.conf" "$environment_file"
fi
systemctl --user set-environment "QT_PLUGIN_PATH=$plugin_root${old_plugin_path:+:$old_plugin_path}"

if [[ "$tray_plugin" != "org.cachydots.plasma.systemtray" ]]; then
    kwriteconfig6 --file "$config_file" --group Containments --group "$panel_id" \
        --group Applets --group "$tray_id" --key plugin org.cachydots.plasma.systemtray
fi

if ! systemctl --user restart plasma-plasmashell.service; then
    printf 'Plasma Shell no reinició. Restaurando automáticamente el estado anterior.\n' >&2
    rollback_install
    exit 1
fi
sleep 3
loaded_type="$(qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript '
var p=panels();
for (var i=0;i<p.length;i++) if (p[i].location === "top") {
    var t=p[i].widgets("org.cachydots.plasma.systemtray");
    if (t.length) print("LOADED="+t[0].type);
}')"
if ! grep -q 'LOADED=org.cachydots.plasma.systemtray' <<< "$loaded_type"; then
    printf 'El plasmoid local no cargó. Restaurando configuración y entorno.\n' >&2
    rollback_install
    exit 1
fi

printf 'Cachy Glass System Tray activo en Plasma %s.\n' "$plasma_version"
printf 'Backup reversible: %s\n' "$backup"
