#!/usr/bin/env bash
set -euo pipefail

config_dir="${XDG_CONFIG_HOME:-$HOME/.config}"
data_dir="${XDG_DATA_HOME:-$HOME/.local/share}"
qml_plugin_target="$HOME/.local/lib/qml/org/cachydots/workspace"
startup_script_target="$config_dir/autostart-scripts/cachy-start-on-first-desktop.sh"
backup_marker="$config_dir/cachy-workspace-indicator-last-backup"
[[ -r "$backup_marker" ]] || { printf 'No se encontró el marcador del respaldo.\n' >&2; exit 1; }
backup="$(<"$backup_marker")"
[[ -r "$backup/plasma-org.kde.plasma.desktop-appletsrc" && -r "$backup/kwinrc" && -r "$backup/kglobalshortcutsrc" ]] || {
    printf 'El respaldo está incompleto: %s\n' "$backup" >&2
    exit 1
}

js='var ps=panels();for(var i=0;i<ps.length;i++){var ws=ps[i].widgets("org.cachydots.workspace-indicator");for(var j=0;j<ws.length;j++)ws[j].remove();}print("Selector retirado del panel");'
qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$js" >/dev/null || true
repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
python3 "$repo/scripts/configure-workspace-shortcuts.py" restore || true
qdbus6 org.kde.KWin /Scripting org.kde.kwin.Scripting.unloadScript cachy-workspace-follow >/dev/null || true
cp -a -- "$backup/plasma-org.kde.plasma.desktop-appletsrc" "$config_dir/plasma-org.kde.plasma.desktop-appletsrc"
cp -a -- "$backup/kwinrc" "$config_dir/kwinrc"
cp -a -- "$backup/kglobalshortcutsrc" "$config_dir/kglobalshortcutsrc"
if [[ -e "$backup/widget-package" ]]; then
    rm -rf -- "$data_dir/plasma/plasmoids/org.cachydots.workspace-indicator"
    cp -a -- "$backup/widget-package" "$data_dir/plasma/plasmoids/org.cachydots.workspace-indicator"
else
    rm -rf -- "$data_dir/plasma/plasmoids/org.cachydots.workspace-indicator"
fi
if [[ -e "$backup/qml-plugin" ]]; then
    rm -rf -- "$qml_plugin_target"
    cp -a -- "$backup/qml-plugin" "$qml_plugin_target"
else
    rm -rf -- "$qml_plugin_target"
fi
if [[ -e "$backup/kwin-script" ]]; then
    rm -rf -- "$data_dir/kwin/scripts/cachy-workspace-follow"
    cp -a -- "$backup/kwin-script" "$data_dir/kwin/scripts/cachy-workspace-follow"
else
    rm -rf -- "$data_dir/kwin/scripts/cachy-workspace-follow"
fi
if [[ -e "$backup/startup-desktop-script" ]]; then
    install -d -- "$(dirname -- "$startup_script_target")"
    cp -a -- "$backup/startup-desktop-script" "$startup_script_target"
else
    rm -f -- "$startup_script_target"
fi
qdbus6 org.kde.KWin /KWin reconfigure
target_count="$(kreadconfig6 --file "$config_dir/kwinrc" --group Desktops --key Number --default 1)"
current_count="$(qdbus6 org.kde.KWin /VirtualDesktopManager org.kde.KWin.VirtualDesktopManager.count)"
while (( current_count > target_count )); do
    desktops="$(qdbus6 --literal org.kde.KWin /VirtualDesktopManager org.kde.KWin.VirtualDesktopManager.desktops)"
    last_id="$(python3 -c 'import re,sys; ids=re.findall(r"[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}",sys.argv[1]); print(ids[-1] if ids else "")' "$desktops")"
    [[ -n "$last_id" ]] || { printf 'No se pudo encontrar el UUID del último escritorio para restaurar el conteo.\n' >&2; exit 1; }
    qdbus6 org.kde.KWin /VirtualDesktopManager org.kde.KWin.VirtualDesktopManager.removeDesktop "$last_id"
    sleep 0.15
    current_count="$(qdbus6 org.kde.KWin /VirtualDesktopManager org.kde.KWin.VirtualDesktopManager.count)"
done
while (( current_count < target_count )); do
    qdbus6 org.kde.KWin /VirtualDesktopManager org.kde.KWin.VirtualDesktopManager.createDesktop "$current_count" "Espacio $((current_count + 1))"
    sleep 0.15
    current_count="$(qdbus6 org.kde.KWin /VirtualDesktopManager org.kde.KWin.VirtualDesktopManager.count)"
done
mapfile -t desktop_ids < <(qdbus6 --literal org.kde.KWin /VirtualDesktopManager \
    org.kde.KWin.VirtualDesktopManager.desktops | python3 -c \
    'import re,sys; print("\n".join(re.findall(r"[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}", sys.stdin.read())))')
for index in "${!desktop_ids[@]}"; do
    position=$((index + 1))
    desktop_name="$(kreadconfig6 --file "$config_dir/kwinrc" --group Desktops --key "Name_$position" --default "Desktop $position")"
    qdbus6 org.kde.KWin /VirtualDesktopManager org.kde.KWin.VirtualDesktopManager.setDesktopName \
        "${desktop_ids[$index]}" "$desktop_name"
done
printf 'Configuraciones y cantidad de escritorios restauradas desde %s. Las ventanas que hubiera en escritorios adicionales migran mediante KWin.\n' "$backup"
