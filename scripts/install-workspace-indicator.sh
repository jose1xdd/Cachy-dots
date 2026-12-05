#!/usr/bin/env bash
set -euo pipefail

repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
widget_id="org.cachydots.workspace-indicator"
kwin_script_id="cachy-workspace-follow"
config_dir="${XDG_CONFIG_HOME:-$HOME/.config}"
data_dir="${XDG_DATA_HOME:-$HOME/.local/share}"
state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/cachy-dots/workspace-indicator-backups/$(date +%Y%m%d-%H%M%S)"
panel_config="$config_dir/plasma-org.kde.plasma.desktop-appletsrc"
kwin_config="$config_dir/kwinrc"
shortcuts_config="$config_dir/kglobalshortcutsrc"
widget_target="$data_dir/plasma/plasmoids/$widget_id"
script_target="$data_dir/kwin/scripts/$kwin_script_id"
qml_plugin_target="$HOME/.local/lib/qml/org/cachydots/workspace"
startup_script_target="$config_dir/autostart-scripts/cachy-start-on-first-desktop.sh"
build_dir="${XDG_CACHE_HOME:-$HOME/.cache}/cachy-dots/workspace-qml-plugin"

for command_name in qdbus6 kwriteconfig6 cmake c++ python3; do
    command -v "$command_name" >/dev/null 2>&1 || {
        printf 'Falta el comando requerido: %s\n' "$command_name" >&2
        exit 1
    }
done
python3 -c 'import dbus' >/dev/null 2>&1 || {
    printf 'Falta el módulo dbus-python requerido para configurar KGlobalAccel.\n' >&2
    exit 1
}
[[ -r "$panel_config" && -r "$kwin_config" && -r "$shortcuts_config" ]] || {
    printf 'No se encontraron las configuraciones activas del panel, KWin o atajos.\n' >&2
    exit 1
}

mkdir -p -- "$state_dir"
cp -a -- "$panel_config" "$state_dir/"
cp -a -- "$kwin_config" "$state_dir/"
cp -a -- "$shortcuts_config" "$state_dir/"
if [[ -e "$widget_target" ]]; then cp -a -- "$widget_target" "$state_dir/widget-package"; fi
if [[ -e "$script_target" ]]; then cp -a -- "$script_target" "$state_dir/kwin-script"; fi
if [[ -e "$qml_plugin_target" ]]; then cp -a -- "$qml_plugin_target" "$state_dir/qml-plugin"; fi
if [[ -e "$startup_script_target" ]]; then cp -a -- "$startup_script_target" "$state_dir/startup-desktop-script"; fi
chmod -R go-rwx -- "$state_dir"
printf '%s\n' "$state_dir" > "$config_dir/cachy-workspace-indicator-last-backup"

install -d -- "$widget_target"
cp -a -- "$repo/widgets/$widget_id/metadata.json" "$widget_target/"
cp -a -- "$repo/widgets/$widget_id/contents" "$widget_target/"
install -d -- "$script_target/contents/code"
install -m 0644 -- "$repo/kwin/workspace-follow/metadata.json" "$script_target/metadata.json"
install -m 0644 -- "$repo/kwin/workspace-follow/contents/code/main.js" "$script_target/contents/code/main.js"
install -d -- "$(dirname -- "$startup_script_target")"
install -m 0755 -- "$repo/scripts/start-on-first-desktop.sh" "$startup_script_target"
cmake -S "$repo/widgets/$widget_id/plugin" -B "$build_dir" \
    -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$HOME/.local"
cmake --build "$build_dir" --parallel
cmake --install "$build_dir"

# KWin reloads the requested seven-desktop layout through its native config path.
kwriteconfig6 --file "$kwin_config" --group Desktops --key Number 7
qdbus6 org.kde.KWin /KWin reconfigure
count="$(qdbus6 org.kde.KWin /VirtualDesktopManager org.kde.KWin.VirtualDesktopManager.count)"
while (( count < 7 )); do
    qdbus6 org.kde.KWin /VirtualDesktopManager org.kde.KWin.VirtualDesktopManager.createDesktop \
        "$count" "Espacio $((count + 1))"
    sleep 0.15
    count="$(qdbus6 org.kde.KWin /VirtualDesktopManager org.kde.KWin.VirtualDesktopManager.count)"
done
mapfile -t desktop_ids < <(qdbus6 --literal org.kde.KWin /VirtualDesktopManager \
    org.kde.KWin.VirtualDesktopManager.desktops | python3 -c \
    'import re,sys; print("\n".join(re.findall(r"[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}", sys.stdin.read())))')
for index in "${!desktop_ids[@]}"; do
    qdbus6 org.kde.KWin /VirtualDesktopManager org.kde.KWin.VirtualDesktopManager.setDesktopName \
        "${desktop_ids[$index]}" "Espacio $((index + 1))"
done

# Keep Kickoff optional; place the selector first when the panel has no launcher.
js='var panels=panels(),top=null;for(var i=0;i<panels.length;i++){if(panels[i].location==="top"){top=panels[i];break;}}if(!top)throw new Error("No existe el panel superior");var launchers=top.widgets("org.kde.plasma.kickoff");var items=top.widgets("org.cachydots.workspace-indicator");for(var j=0;j<items.length;j++)items[j].remove();var w=top.addWidget("org.cachydots.workspace-indicator");if(!w)throw new Error("No se pudo cargar el selector");w.index=launchers.length?launchers[0].index+1:0;print("Selector de escritorios integrado");'
result="$(qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$js")"
grep -q 'Selector de escritorios integrado' <<<"$result" || {
    printf 'Plasma Shell no confirmó la integración del widget.\n%s\n' "$result" >&2
    exit 1
}

kwriteconfig6 --file "$kwin_config" --group Plugins --key "${kwin_script_id}Enabled" true
script_path="$script_target/contents/code/main.js"
qdbus6 org.kde.KWin /Scripting org.kde.kwin.Scripting.unloadScript "$kwin_script_id" >/dev/null 2>&1 || true
load_result="$(qdbus6 org.kde.KWin /Scripting org.kde.kwin.Scripting.loadScript "$script_path" "$kwin_script_id")"
qdbus6 org.kde.KWin /Scripting org.kde.kwin.Scripting.start >/dev/null
if [[ "$load_result" == "-1" ]]; then
    printf 'KWin no pudo cargar los atajos de mover y seguir. Revisa %s.\n' "$script_path" >&2
    exit 1
fi
python3 "$repo/scripts/configure-workspace-shortcuts.py" apply

printf 'Selector instalado; respaldo: %s\n' "$state_dir"
printf 'Escritorios KWin actuales: %s\n' "$(qdbus6 org.kde.KWin /VirtualDesktopManager org.freedesktop.DBus.Properties.Get org.kde.KWin.VirtualDesktopManager count)"
