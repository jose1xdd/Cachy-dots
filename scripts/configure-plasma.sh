#!/usr/bin/env bash
set -euo pipefail

repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
widgets=false
dry_run=false
case "${1:---widgets}" in
    --widgets) widgets=true ;;
    --base) widgets=false ;;
    --dry-run) dry_run=true ;;
    -h|--help)
printf 'Uso: %s [--widgets|--base|--dry-run]\n' "$0"
        exit 0
        ;;
    *) printf 'Opción no válida: %s\n' "$1" >&2; exit 2 ;;
esac
[[ $# -le 1 ]] || { printf 'Indica solo una opción.\n' >&2; exit 2; }

[[ "${XDG_SESSION_TYPE:-}" == wayland ]] || {
    printf 'Se requiere una sesión KDE Wayland activa.\n' >&2
    exit 1
}
command -v qdbus6 >/dev/null 2>&1 || {
    printf 'qdbus6 no está disponible.\n' >&2
    exit 1
}
command -v kwriteconfig6 >/dev/null 2>&1 || {
    printf 'kwriteconfig6 no está disponible.\n' >&2
    exit 1
}
command -v gdbus >/dev/null 2>&1 || {
    printf 'gdbus no está disponible.\n' >&2
    exit 1
}
command -v python3 >/dev/null 2>&1 || {
    printf 'python3 no está disponible.\n' >&2
    exit 1
}
"$repo/scripts/check-panel-colorizer-compatibility.sh"
appgrid_plugin="$HOME/.local/lib/qt6/plugins/plasma/applets/dev.xarbit.appgrid.panel.so"
if [[ ! -f "$appgrid_plugin" && ! -f /usr/lib/qt6/plugins/plasma/applets/dev.xarbit.appgrid.panel.so ]]; then
    printf 'AppGrid Panel no está instalado. Instálalo e inicia una sesión nueva antes de aplicar el layout.\n' >&2
    exit 1
fi
appgrid_preflight="$(qdbus6 org.kde.plasmashell /PlasmaShell \
    org.kde.PlasmaShell.evaluateScript \
    'var p=panels(); var d=null; for(var i=0;i<p.length;i++){if(p[i].location=="bottom"){d=p[i];break;}} if(!d){throw new Error("No hay panel inferior para probar AppGrid");} var w=d.addWidget("dev.xarbit.appgrid.panel"); if(!w){throw new Error("AppGrid Panel no pudo cargarse en plasmashell");} w.remove(); print("AppGrid Panel disponible");')"
grep -q 'AppGrid Panel disponible' <<< "$appgrid_preflight"
kpackagetool6 --type Plasma/Applet --show luisbocanegra.panel.colorizer >/dev/null 2>&1 || \
    "$repo/scripts/install-panel-colorizer.sh"
"$repo/scripts/setup-panel-colorizer-env.sh"
liquid_plugin="${XDG_DATA_HOME:-$HOME/.local/share}/plasma/plasmoids/org.liquidglass.controlcenter/metadata.json"
if [[ "$dry_run" == false ]]; then
    "$repo/scripts/install-liquid-control-center.sh"
fi
if [[ -f "$liquid_plugin" ]]; then
    control_center_preflight="$(qdbus6 org.kde.plasmashell /PlasmaShell \
        org.kde.PlasmaShell.evaluateScript \
        'var p=panels(); var t=null; for(var i=0;i<p.length;i++){if(p[i].location=="top"){t=p[i];break;}} if(!t){throw new Error("No existe panel superior");} var w=t.addWidget("org.liquidglass.controlcenter"); if(!w){throw new Error("Liquid Glass Control Center no pudo cargarse");} w.remove(); print("Liquid Glass Control Center disponible");')"
    grep -q 'Liquid Glass Control Center disponible' <<< "$control_center_preflight"
elif [[ "$dry_run" == true ]]; then
    printf 'DRY-RUN: instalaría el plasmoid Liquid Glass Control Center.\n'
else
    printf 'No se instaló Liquid Glass Control Center.\n' >&2
    exit 1
fi
"$repo/scripts/set-screenshot-shortcut.sh"

profile=dark
profile_file="$HOME/.config/cachy-dots/profile"
[[ ! -f "$profile_file" ]] || profile="$(<"$profile_file")"
case "$profile" in light) wallpaper=light-abstract.svg ;; *) wallpaper=dark-abstract.svg ;; esac

data_dir="${XDG_DATA_HOME:-$HOME/.local/share}/wallpapers/Cachy-dots"
wallpaper_src="$repo/wallpapers/$wallpaper"
wallpaper_dest="$data_dir/$wallpaper"
icon_dir="${XDG_DATA_HOME:-$HOME/.local/share}/cachy-dots/icons"
app_grid_src="$repo/icons/app-grid.svg"
app_grid_dest="$icon_dir/app-grid.svg"
if [[ "$dry_run" == true ]]; then
    printf 'DRY-RUN: copiaría %s a %s\n' "$wallpaper_src" "$wallpaper_dest"
    printf 'DRY-RUN: copiaría el icono de cuadrícula a %s\n' "$app_grid_dest"
    printf 'DRY-RUN: aplicaría el layout nativo (widgets laterales: %s)\n' "$widgets"
    printf 'DRY-RUN: crearía backup del panel e instalaría Neutral Bar con Panel Colorizer\n'
    printf 'DRY-RUN: Meta mostraría el dock; la siguiente pulsación abriría AppGrid\n'
    exit 0
fi

# Capture the complete Plasma panel configuration before changing anything.
"$repo/scripts/backup-plasma-panels.sh" --baseline
"$repo/scripts/backup-plasma-panels.sh"

mkdir -p "$data_dir"
install -m 0644 "$wallpaper_src" "$wallpaper_dest"
mkdir -p "$icon_dir"
install -m 0644 "$app_grid_src" "$app_grid_dest"

launchers=()
desktop_dirs=(
    /usr/share/applications
    "$HOME/.local/share/applications"
    /var/lib/flatpak/exports/share/applications
    "$HOME/.local/share/flatpak/exports/share/applications"
)
for desktop in \
    org.kde.konsole.desktop \
    firefox.desktop \
    org.gnome.Nautilus.desktop \
    steam.desktop \
    discord.desktop \
    com.spotify.Client.desktop \
    code-oss.desktop
do
    for dir in "${desktop_dirs[@]}"; do
        if [[ -f "$dir/$desktop" ]]; then
            launchers+=("applications:$desktop")
            break
        fi
    done
done
launcher_list="$(IFS=,; printf '%s' "${launchers[*]}")"
[[ -n "$launcher_list" ]] || {
    printf 'No se encontraron aplicaciones de dock.\n' >&2
    exit 1
}
rendered="$(mktemp)"
trap 'rm -f -- "$rendered"' EXIT
sed \
    -e "s|@LAUNCHERS@|$launcher_list|g" \
    -e "s|@WALLPAPER@|$wallpaper_dest|g" \
    -e "s|@APP_GRID_ICON@|$app_grid_dest|g" \
    -e "s|@SHOW_WIDGETS@|$widgets|g" \
    "$repo/layouts/plasma6.js" > "$rendered"

qdbus6 org.kde.plasmashell /PlasmaShell \
    org.kde.PlasmaShell.evaluateScript "$(<"$rendered")" >/dev/null

# Keep the existing panel/containment IDs and use one native task manager so
# running windows cannot be repeated by independent task-manager instances.
launcher_js="$(cat <<EOF
var topPanel=null,dock=null,ps=panels();
for(var i=0;i<ps.length;i++){if(ps[i].location=="top")topPanel=ps[i];if(ps[i].location=="bottom")dock=ps[i];}
if(!topPanel||!dock)throw new Error("Falta el panel superior o el dock inferior");
 topPanel.height=28; topPanel.floating=false; topPanel.opacity="translucent"; topPanel.lengthMode="fill"; topPanel.minimumLength=100; topPanel.maximumLength=100;
topPanel.alignment="left"; topPanel.offset=0;
dock.hiding="autohide"; dock.alignment="center"; dock.lengthMode="fit";
var kick=topPanel.widgets("org.kde.plasma.kickoff");
for(var k=0;k<kick.length;k++)kick[k].remove();
var clocks=topPanel.widgets("org.kde.plasma.digitalclock");
if(clocks.length){clocks[0].currentConfigGroup=["Appearance"];clocks[0].writeConfig("autoFontAndSize","false");clocks[0].writeConfig("dateDisplayFormat","1");clocks[0].writeConfig("dateFormat","custom");clocks[0].writeConfig("customDateFormat","ddd d MMM");clocks[0].writeConfig("fontFamily","Noto Sans");clocks[0].writeConfig("fontSize","9");clocks[0].writeConfig("showDate","true");clocks[0].writeConfig("showSeconds","0");clocks[0].writeConfig("use24hFormat","2");}
var trays=topPanel.widgets("org.cachydots.plasma.systemtray");if(!trays.length)trays=topPanel.widgets("org.kde.plasma.systemtray");
 if(trays.length){trays[0].currentConfigGroup=["General"];trays[0].writeConfig("shownItems","org.kde.plasma.networkmanagement,org.kde.plasma.bluetooth,org.kde.plasma.volume,org.kde.plasma.notifications");trays[0].writeConfig("hiddenItems","Cachy-Update,steam,org.kde.plasma.clipboard,org.kde.plasma.brightness,org.kde.kscreen,org.kde.plasma.mediacontroller");trays[0].writeConfig("iconSpacing",3);trays[0].writeConfig("scaleIconsToFit",false);trays[0].reloadConfig();}
var tasks=dock.widgets("org.kde.plasma.icontasks");
for(var t=0;t<tasks.length;t++)tasks[t].remove();
var oldIcons=dock.widgets("org.kde.plasma.icon");
for(var o=0;o<oldIcons.length;o++)oldIcons[o].remove();
var existingGrid=dock.widgets("dev.xarbit.appgrid.panel");
for(var g=0;g<existingGrid.length;g++)existingGrid[g].remove();
var grid=dock.addWidget("dev.xarbit.appgrid.panel");
grid.currentConfigGroup=["General"];
grid.writeConfig("customButtonImage","");
grid.writeConfig("icon","$app_grid_dest");
grid.writeConfig("useCustomButtonImage","false");
var taskManager=dock.addWidget("org.kde.plasma.icontasks");
taskManager.currentConfigGroup=["General"];
taskManager.writeConfig("groupingStrategy","1");
taskManager.writeConfig("indicateAudioStreams","true");
taskManager.writeConfig("launchers","$launcher_list");
taskManager.writeConfig("maxStripes","1");
taskManager.writeConfig("showOnlyCurrentActivity","false");
taskManager.writeConfig("showOnlyCurrentDesktop","false");
taskManager.writeConfig("showOnlyCurrentScreen","false");
grid.index=0; taskManager.index=1;
grid.currentConfigGroup=["Shortcuts"]; grid.writeConfig("global","");
print("APPGRID_WIDGET_ID="+grid.id); print("TOP_PANEL_ID="+topPanel.id);
print("DOCK_TASK_MANAGERS="+dock.widgets("org.kde.plasma.icontasks").length);
EOF
)"
launcher_state="$(qdbus6 org.kde.plasmashell /PlasmaShell \
    org.kde.PlasmaShell.evaluateScript "$launcher_js")"
appgrid_widget_id="$(sed -n 's/.*APPGRID_WIDGET_ID=\([0-9][0-9]*\).*/\1/p' <<< "$launcher_state" | tail -1)"
[[ "$appgrid_widget_id" =~ ^[0-9]+$ ]] || {
    printf 'No se pudo configurar el atajo del botón AppGrid.\n' >&2
    exit 1
}
gdbus call --session \
    --dest org.kde.kglobalaccel \
    --object-path /kglobalaccel \
    --method org.kde.KGlobalAccel.setForeignShortcutKeys \
    "['plasmashell', 'activate widget $appgrid_widget_id', '', '']" '[]' >/dev/null

# Reset the AppGrid action and let the KWin sequence own Meta initially.
gdbus call --session \
    --dest org.kde.kglobalaccel \
    --object-path /kglobalaccel \
    --method org.kde.KGlobalAccel.setForeignShortcutKeys \
    "['plasmashell', 'activate application launcher', '', '']" '[]' >/dev/null
"$repo/scripts/install-appgrid-sequence.sh"

"$repo/scripts/apply-panel-colorizer-preset.sh" "Neutral Bar"

layout_dump="$(qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.dumpCurrentLayoutJS)"
if grep -q 'org.kde.plasma.kickoff' <<< "$layout_dump"; then
    printf 'El lanzador Kickoff no debe estar en el panel superior.\n' >&2
    exit 1
fi
widget_counts="$(qdbus6 org.kde.plasmashell /PlasmaShell \
    org.kde.PlasmaShell.evaluateScript \
    'var p=panels(); var top=null; var bottom=null; var left=null; var right=null; for(var i=0;i<p.length;i++){if(p[i].location=="top")top=p[i];if(p[i].location=="bottom")bottom=p[i];if(p[i].location=="left")left=p[i];if(p[i].location=="right")right=p[i];} var trayCount=top?top.widgets("org.cachydots.plasma.systemtray").length:0;if(!trayCount&&top)trayCount=top.widgets("org.kde.plasma.systemtray").length; print("tray="+trayCount+";appgrid="+(bottom?bottom.widgets("dev.xarbit.appgrid.panel").length:0)+";tasks="+(bottom?bottom.widgets("org.kde.plasma.icontasks").length:0)+";cpu="+(left?left.widgets("org.kde.plasma.systemmonitor.cpu").length:0)+";media="+(right?right.widgets("org.kde.plasma.mediacontroller").length:0));')"
grep -q 'tray=1' <<< "$widget_counts"
grep -q 'appgrid=1' <<< "$widget_counts"
grep -q 'tasks=1' <<< "$widget_counts"
if [[ "$widgets" == true ]]; then
    grep -q 'cpu=1' <<< "$widget_counts"
    grep -q 'media=1' <<< "$widget_counts"
fi
printf 'Barra Neutral Bar aplicada; paneles existentes y dock preservados. Widgets laterales: %s\n' "$widgets"
printf 'Meta: primera pulsación muestra el dock; segunda abre AppGrid.\n'
printf 'Aplicaciones fijadas: %s\n' "$launcher_list"
