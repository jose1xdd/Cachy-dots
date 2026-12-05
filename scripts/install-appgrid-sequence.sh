#!/usr/bin/env bash
set -euo pipefail

repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
command -v kwriteconfig6 >/dev/null 2>&1 || { printf 'Falta kwriteconfig6.\n' >&2; exit 1; }
command -v systemctl >/dev/null 2>&1 || { printf 'Falta systemctl.\n' >&2; exit 1; }
python3 -c 'import dbus, gi' >/dev/null 2>&1 || {
    printf 'El servicio de atajos requiere los módulos Python dbus y gi.\n' >&2
    exit 1
}

chmod 0755 "$repo/scripts/appgrid-shortcut-service.py"
unit_dir="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
mkdir -p "$unit_dir"
cat > "$unit_dir/cachy-dots-appgrid-sequence.service" <<EOF
[Unit]
Description=Cachy-dots AppGrid two-press shortcut handler
After=graphical-session.target

[Service]
Type=simple
ExecStart=$repo/scripts/appgrid-shortcut-service.py
Restart=on-failure

[Install]
WantedBy=default.target
EOF
if [[ "$(qdbus6 org.kde.KWin /Scripting org.kde.kwin.Scripting.isScriptLoaded cachy-dots-appgrid-sequence 2>/dev/null || true)" == true ]]; then
    qdbus6 org.kde.KWin /Scripting \
        org.kde.kwin.Scripting.unloadScript cachy-dots-appgrid-sequence >/dev/null
fi
# The Meta-only binding now belongs to the user service's KGlobalAccel D-Bus
# component. Leave the old KWin package installed but disable only this script;
# never flip this plugin on/off during a key cycle.
kwriteconfig6 --file kwinrc --group Plugins \
    --key cachy-dots-appgrid-sequenceEnabled false --type bool --notify
gdbus call --session \
    --dest org.kde.kglobalaccel \
    --object-path /kglobalaccel \
    --method org.kde.KGlobalAccel.setForeignShortcutKeys \
    "['kwin', 'Cachy-dots AppGrid sequence', '', '']" \
    '[]' >/dev/null
systemctl --user daemon-reload
systemctl --user enable cachy-dots-appgrid-sequence.service
systemctl --user restart cachy-dots-appgrid-sequence.service
printf 'Meta registrada en el servicio KGlobalAccel; el script KWin antiguo queda inactivo.\n'
