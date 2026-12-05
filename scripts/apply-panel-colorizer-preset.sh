#!/usr/bin/env bash
set -euo pipefail

repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
preset="${1:-Glass Islands}"
case "$preset" in
    "Glass Islands"|"Pure Glass"|"Neutral Bar") ;;
    *)
        printf 'Uso: %s "Glass Islands"|"Pure Glass"|"Neutral Bar"\n' "$0" >&2
        exit 2
        ;;
esac

settings="$repo/config/panel-colorizer/$preset.json"
[[ -r "$settings" ]] || { printf 'No existe el preset: %s\n' "$settings" >&2; exit 1; }
command -v qdbus6 >/dev/null 2>&1 || { printf 'Falta qdbus6.\n' >&2; exit 1; }
command -v kwriteconfig6 >/dev/null 2>&1 || { printf 'Falta kwriteconfig6.\n' >&2; exit 1; }
"$repo/scripts/check-panel-colorizer-compatibility.sh"
"$repo/scripts/backup-plasma-panels.sh"
plasmashell_config="${XDG_CONFIG_HOME:-$HOME/.config}/plasmashellrc"
panel_config_backups="${XDG_STATE_HOME:-$HOME/.local/state}/cachy-dots/panel-settings-backups"
mkdir -p -- "$panel_config_backups"
if [[ -r "$plasmashell_config" ]]; then
    cp -a -- "$plasmashell_config" "$panel_config_backups/plasmashellrc-$(date +%Y%m%d-%H%M%S).bak"
fi
user_preset_dir="${XDG_CONFIG_HOME:-$HOME/.config}/panel-colorizer/presets/$preset"
mkdir -p "$user_preset_dir"
install -m 0644 -- "$settings" "$user_preset_dir/settings.json"
preview="$repo/config/panel-colorizer/previews/$preset.png"
if [[ -r "$preview" ]]; then
    install -m 0644 -- "$preview" "$user_preset_dir/preview.png"
fi

js="$(python3 - "$settings" <<'PY'
import json
import sys
from pathlib import Path

data = json.loads(Path(sys.argv[1]).read_text())
global_settings = json.dumps(data["globalSettings"], separators=(",", ":"))
values = {
    "globalSettings": global_settings,
    "islandsEnabled": data.get("islandsEnabled", False),
    "islandSeparatorPairing": data.get("islandSeparatorPairing", True),
    "islandSeparatorWidget": data.get("islandSeparatorWidget", "org.kde.plasma.panelspacer"),
    "blacklistIslandSeparator": data.get("blacklistIslandSeparator", True),
    "lastPreset": Path(sys.argv[1]).stem,
}
print("""
var islandMode = %s;
var ps = panels(), top = null;
for (var i = 0; i < ps.length; ++i) if (ps[i].location === "top") { top = ps[i]; break; }
if (!top) throw new Error("No se encontró el panel superior");
// Use a full-width, edge-attached 28 px top panel; keep margins inside the surface at zero.
top.height = 28;
top.floating = false;
top.opacity = "translucent";
top.lengthMode = "fill";
top.minimumLength = 100;
top.maximumLength = 100;
top.alignment = "left";
top.offset = 0;
var spacers = top.widgets("org.kde.plasma.panelspacer"), expanding = 0;
for (var s = 0; s < spacers.length; ++s) {
    spacers[s].currentConfigGroup = ["General"];
    if (spacers[s].readConfig("expanding", true)) expanding++;
    else spacers[s].remove();
}
if (expanding < 2) throw new Error("El panel debe conservar sus dos separadores expansibles centrales");
if (expanding !== 2) throw new Error("El panel requiere exactamente dos separadores expansibles");
var cs = top.widgets("luisbocanegra.panel.colorizer"), w = cs.length ? cs[0] : top.addWidget("luisbocanegra.panel.colorizer");
if (!w) throw new Error("No se pudo cargar Panel Colorizer");
w.currentConfigGroup = ["General"];
""" % ("true" if data.get("islandsEnabled", False) else "false") + "\n" + "\n".join(
    "w.writeConfig(%s, %s);" % (json.dumps(k), json.dumps(v))
    for k, v in values.items()
) + """
w.writeConfig("hideWidget", true);
w.writeConfig("isEnabled", true);
if (islandMode) {
    var cfg = JSON.parse(w.readConfig("globalSettings", "{}"));
    if (!cfg.configurationOverrides) cfg.configurationOverrides = {overrides:{},associations:[]};
    if (!cfg.configurationOverrides.overrides) cfg.configurationOverrides.overrides = {};
    if (!cfg.configurationOverrides.associations) cfg.configurationOverrides.associations = [];
    var widgets = top.widgets(), launcher = null, clock = null, tray = null, control = null;
    for (var j = 0; j < widgets.length; ++j) {
        if (widgets[j].type === "org.kde.plasma.kickoff") launcher = widgets[j];
        if (widgets[j].type === "org.kde.plasma.digitalclock") clock = widgets[j];
        if (widgets[j].type === "org.kde.plasma.systemtray" || widgets[j].type === "org.cachydots.plasma.systemtray") tray = widgets[j];
        if (widgets[j].type === "org.liquidglass.controlcenter") control = widgets[j];
    }
    function wideSettings(leftMargin, rightMargin, topMargin, bottomMargin) {
        var settings = JSON.parse(JSON.stringify(cfg.widgets.normal));
        settings.margin.enabled = true;
        settings.margin.side.left = leftMargin;
        settings.margin.side.right = rightMargin;
        if (topMargin !== undefined) settings.margin.side.top = topMargin;
        if (bottomMargin !== undefined) settings.margin.side.bottom = bottomMargin;
        return {normal:settings};
    }
    cfg.configurationOverrides.overrides.wideLauncher = wideSettings(72,72);
    cfg.configurationOverrides.overrides.wideClock = wideSettings(38,38);
    cfg.configurationOverrides.overrides.wideTray = wideSettings(16,0,1,1);
    cfg.configurationOverrides.overrides.wideControl = wideSettings(0,16);
    cfg.configurationOverrides.associations = cfg.configurationOverrides.associations.filter(function (a) {
        return ["org.kde.plasma.kickoff","org.kde.plasma.digitalclock","org.kde.plasma.systemtray","org.cachydots.plasma.systemtray","org.liquidglass.controlcenter","KdeControlStation"].indexOf(a.name) < 0;
    });
    if (launcher) cfg.configurationOverrides.associations.push({id:launcher.id,name:launcher.type,presets:["wideLauncher"]});
    if (clock) cfg.configurationOverrides.associations.push({id:clock.id,name:clock.type,presets:["wideClock"]});
    if (tray) cfg.configurationOverrides.associations.push({id:tray.id,name:tray.type,presets:["wideTray"]});
    if (control) cfg.configurationOverrides.associations.push({id:control.id,name:control.type,presets:["wideControl"]});
    w.writeConfig("globalSettings", JSON.stringify(cfg));
} else {
    // Remove old per-widget island styling so the continuous panel surface is clean.
    var cfg = JSON.parse(w.readConfig("globalSettings", "{}"));
    if (!cfg.configurationOverrides) cfg.configurationOverrides = {overrides:{},associations:[]};
    if (!cfg.configurationOverrides.associations) cfg.configurationOverrides.associations = [];
    cfg.configurationOverrides.associations = cfg.configurationOverrides.associations.filter(function (a) {
        return ["org.kde.plasma.kickoff","org.kde.plasma.digitalclock","org.kde.plasma.systemtray","org.cachydots.plasma.systemtray","org.liquidglass.controlcenter","KdeControlStation"].indexOf(a.name) < 0;
    });
    cfg.configurationOverrides.overrides = {};
    w.writeConfig("globalSettings", JSON.stringify(cfg));
}
w.writeConfig("blacklistSpacers", true);
w.reloadConfig();
var clocks = top.widgets("org.kde.plasma.digitalclock");
if (clocks.length) {
    clocks[0].currentConfigGroup = ["Appearance"];
    clocks[0].writeConfig("autoFontAndSize", false);
    clocks[0].writeConfig("fontFamily", "Noto Sans");
    clocks[0].writeConfig("fontSize", 9);
}
print("PANEL_ID=" + top.id);
print("Panel Colorizer preset aplicado");
""")
PY
)"
result="$(qdbus6 org.kde.plasmashell /PlasmaShell \
    org.kde.PlasmaShell.evaluateScript "$js")"
grep -q 'Panel Colorizer preset aplicado' <<< "$result" || {
    printf 'No se pudo aplicar el preset Colorizer.\n%s\n' "$result" >&2
    exit 1
}
panel_id="$(sed -n 's/^PANEL_ID=\([0-9][0-9]*\).*$/\1/p' <<< "$result" | tail -n 1)"
[[ -n "$panel_id" ]] || { printf 'No se pudo identificar el panel superior para persistir su grosor.\n' >&2; exit 1; }
kwriteconfig6 --file "$plasmashell_config" --group PlasmaViews --group "Panel $panel_id" \
    --group Defaults --key thickness 28
# Plasma keeps a per-resolution thickness override; update the active output profile too.
screen_width="$(kscreen-doctor -o 2>/dev/null \
    | sed -E 's/\x1B\[[0-9;]*[[:alpha:]]//g' \
    | awk '/Geometry:/ {split($3, size, "x"); print size[1]; exit}')"
if [[ "$screen_width" =~ ^[0-9]+$ ]]; then
    kwriteconfig6 --file "$plasmashell_config" --group PlasmaViews --group "Panel $panel_id" \
        --group "Horizontal$screen_width" --key thickness 28
fi
printf 'Preset %s aplicado al panel superior.\n' "$preset"
