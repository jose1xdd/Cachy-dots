#!/usr/bin/env bash
set -euo pipefail

for cmd in gdbus qdbus6; do
    command -v "$cmd" >/dev/null 2>&1 || {
        printf '%s no está disponible.\n' "$cmd" >&2
        exit 1
    }
done

component=org.kde.spectacle.desktop
action=RectangularRegionScreenShot
object=/component/org_kde_spectacle_desktop
shortcut_info="$(qdbus6 --literal org.kde.kglobalaccel "$object" \
    org.kde.kglobalaccel.Component.allShortcutInfos)"
action_friendly=""
component_friendly=""
while IFS= read -r line; do
    if [[ "$line" =~ \"$action\",[[:space:]]*\"([^\"]*)\",[[:space:]]*\"$component\",[[:space:]]*\"([^\"]*)\" ]]; then
        action_friendly="${BASH_REMATCH[1]}"
        component_friendly="${BASH_REMATCH[2]}"
        break
    fi
done <<< "$shortcut_info"
[[ -n "$action_friendly" && -n "$component_friendly" ]] || {
    printf 'Spectacle no registró la acción de selección rectangular.\n' >&2
    exit 1
}

action_id="['$component', '$action', '$component_friendly', '$action_friendly']"
# This matches the Win+Shift+S workflow: release the generic Spectacle launcher
# binding, then bind the region selector directly to Meta+Shift+S.
gdbus call --session --dest org.kde.kglobalaccel --object-path /kglobalaccel \
    --method org.kde.KGlobalAccel.setShortcut \
    "['$component', '_launch', '$component_friendly', 'Spectacle']" '[]' 4 >/dev/null
gdbus call --session --dest org.kde.kglobalaccel --object-path /kglobalaccel \
    --method org.kde.KGlobalAccel.setShortcut "$action_id" '[301989971]' 4 >/dev/null

shortcut_info="$(qdbus6 --literal org.kde.kglobalaccel "$object" \
    org.kde.kglobalaccel.Component.allShortcutInfos)"
grep -Fq 'ai {301989971}' <<< "$shortcut_info" || {
    printf 'No se pudo verificar Meta+Shift+S para la selección rectangular.\n' >&2
    exit 1
}
printf 'Spectacle configurado: Meta+Shift+S selecciona una región rectangular.\n'
