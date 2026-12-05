#!/usr/bin/env bash
set -euo pipefail

version=bb473188a19d6cbe89a9c1bb5b08c7ddc609375d
sha256=9c848cc619c5aa234214ccb8ba2e1c8bb13ea39f07bc3f36173baaa0756a33ff
plugin_id=KdeControlStation
cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/cachy-dots"
archive="$cache_dir/kde-control-station-$version.tar.gz"
package_dir="$cache_dir/kde-control-station-$version/package"

for cmd in curl tar sha256sum kpackagetool6; do
    command -v "$cmd" >/dev/null 2>&1 || {
        printf 'Falta el requisito: %s\n' "$cmd" >&2
        exit 1
    }
done

mkdir -p "$cache_dir"
if [[ ! -f "$archive" ]] || [[ "$(sha256sum "$archive" | cut -d' ' -f1)" != "$sha256" ]]; then
    curl --fail --location --silent --show-error \
        "https://api.github.com/repos/EliverLara/kde-control-station/tarball/$version" \
        --output "$archive"
fi
echo "$sha256  $archive" | sha256sum --check --status || {
    rm -f -- "$archive"
    printf 'La verificación SHA-256 de KDE Control Station falló.\n' >&2
    exit 1
}

mkdir -p "$package_dir"
tar --extract --gzip --file "$archive" --directory "$package_dir" \
    --strip-components=2 --wildcards '*/package/*'
[[ -f "$package_dir/metadata.json" ]] || {
    printf 'El archivo descargado no contiene un plasmoid válido.\n' >&2
    exit 1
}

# This upstream revision references representations through the removed
# Plasmoid.* API. Use the Plasma 6 PlasmoidItem properties instead.
main_qml="$package_dir/contents/ui/main.qml"
if grep -Fq 'Plasmoid.compactRepresentation' "$main_qml"; then
    sed -i \
        -e 's/Plasmoid\.compactRepresentation/compactRepresentation/' \
        -e 's/Plasmoid\.fullRepresentation/fullRepresentation/' \
        "$main_qml"
fi
sed -i '/^[[:space:]]*preferredRepresentation: inPanel ? compactRepresentation : fullRepresentation[[:space:]]*$/d' "$main_qml"

# CompactRepresentation is a separate QML component and cannot access the
# root id declared in main.qml. Forward the click as a signal instead.
python3 - "$package_dir/contents/ui/CompactRepresentation.qml" "$main_qml" <<'PY'
from pathlib import Path
import sys

compact_path, main_path = map(Path, sys.argv[1:])
compact = compact_path.read_text()
broken = "root.expanded = !root.expanded"
if broken in compact:
    compact = compact.replace(
        "Item {\n    id: compactRep",
        "Item {\n    id: compactRep\n    signal toggleRequested()",
        1,
    ).replace(broken, "compactRep.toggleRequested()")
elif "signal toggleRequested()" not in compact:
    raise SystemExit("Unexpected CompactRepresentation; refusing an unknown patch")
compact_path.write_text(compact)

main = main_path.read_text()
needle = "compactRepresentation: CompactRepresentation {}"
if needle in main:
    main = main.replace(
        needle,
        "compactRepresentation: CompactRepresentation {\n"
        "        onToggleRequested: root.expanded = !root.expanded\n"
        "    }",
        1,
    )
elif "onToggleRequested: root.expanded = !root.expanded" not in main:
    raise SystemExit("Unexpected main.qml compactRepresentation; refusing an unknown patch")
main_path.write_text(main)
PY

# Route the Control Center popup through a Plasma Dialog anchored to a point
# 10 px below the compact button. The stock PlasmoidItem popup is flush with
# the panel, so it cannot share the tray's deliberate visual gap.
python3 - "$package_dir/contents/ui" <<'PY'
from pathlib import Path
import sys

ui = Path(sys.argv[1])
main_path = ui / "main.qml"
main = main_path.read_text()

if "property bool controlCenterVisible:" not in main:
    main = main.replace(
        "    property bool editingLayout: false\n",
        "    property bool editingLayout: false\n"
        "    property bool controlCenterVisible: false\n",
        1,
    )
if "property Item popupVisualAnchor:" not in main:
    main = main.replace(
        "    property bool controlCenterVisible: false\n",
        "    property bool controlCenterVisible: false\n"
        "    property Item popupVisualAnchor: null\n",
        1,
    )
main = main.replace(
    "    fullRepresentation: FullRepresentation { }",
    "    fullRepresentation: Item { }",
    1,
)
main = main.replace(
    "    compactRepresentation: CompactRepresentation {\n"
    "        onToggleRequested: root.expanded = !root.expanded\n"
    "    }\n",
    "    compactRepresentation: CompactRepresentation {\n"
    "        id: compactRep\n"
    "        onToggleRequested: function(anchor) {\n"
    "            root.popupVisualAnchor = anchor\n"
    "            root.controlCenterVisible = !controlDialog.visible\n"
    "        }\n"
    "    }\n"
    "\n"
    "    PlasmaCore.Dialog {\n"
    "        id: controlDialog\n"
    "        visualParent: root.popupVisualAnchor\n"
    "        location: Plasmoid.location\n"
    "        floating: 10\n"
    "        type: PlasmaCore.Dialog.AppletPopup\n"
    "        hideOnWindowDeactivate: true\n"
    "        visible: root.controlCenterVisible\n"
    "        mainItem: FullRepresentation { }\n"
    "        onVisibleChanged: {\n"
    "            if (!visible) root.controlCenterVisible = false\n"
    "        }\n"
    "    }\n",
    1,
)
if "visualParent: root.popupVisualAnchor" not in main:
    raise SystemExit("Unexpected KDE Control Station main.qml; popup anchor patch failed")
main_path.write_text(main)

compact_path = ui / "CompactRepresentation.qml"
compact = compact_path.read_text()
if "property alias popupAnchor:" not in compact:
    compact = compact.replace(
        "    signal toggleRequested()\n",
        "    signal toggleRequested(Item anchor)\n"
        "    property alias popupAnchor: popupAnchor\n"
        "\n"
        "    // Invisible positioning anchor: right edge of the button and a\n"
        "    // consistent 10 px gap below the panel.\n"
        "    Item {\n"
        "        id: popupAnchor\n"
        "        x: parent.width - width\n"
        "        y: parent.height + 10\n"
        "        width: 1\n"
        "        height: 1\n"
        "        visible: false\n"
        "    }\n",
        1,
    )
compact = compact.replace("compactRep.toggleRequested()", "compactRep.toggleRequested(popupAnchor)")
compact_path.write_text(compact)

full_path = ui / "FullRepresentation.qml"
full = full_path.read_text().replace(
    "    property bool expanded: root.expanded",
    "    property bool expanded: root.controlCenterVisible",
    1,
)
full_path.write_text(full)

layout_path = ui / "layouts" / "ControlCenter.qml"
layout = layout_path.read_text()
layout = layout.replace("anchors.margins: 1", "anchors.margins: 10")
layout = layout.replace("spacing: 1", "spacing: 8")
layout = layout.replace("Layout.preferredHeight: root.sectionHeight/3.3",
                        "Layout.preferredHeight: root.buttonHeight + 4")
layout_path.write_text(layout)

for relative in (
    "layouts/components/ControlCenter/LeftColumn.qml",
    "layouts/components/ControlCenter/RightColumn.qml",
):
    path = ui / relative
    text = path.read_text().replace("anchors.margins: 1", "anchors.margins: 8")
    text = text.replace("spacing: 1", "spacing: 6")
    path.write_text(text)
PY

# This is a desktop with no battery. Avoid instantiating the optional battery
# page/widget at all: the upstream component still touches battery-only models
# even when hidden, which produces QML errors on a battery-less host.
python3 - "$package_dir/contents/ui" <<'PY'
from pathlib import Path
import re
import sys

ui = Path(sys.argv[1])
full_rep = ui / "FullRepresentation.qml"
text = full_rep.read_text()
battery_page = '''    Pages.BatteryPage {
        id: batteryPage
    }

'''
if battery_page in text:
    text = text.replace(battery_page, "", 1)
elif "Pages.BatteryPage {" in text:
    raise SystemExit("Unexpected BatteryPage block; refusing to patch an unknown upstream layout")
full_rep.write_text(text)

for layout in (ui / "layouts").glob("*.qml"):
    text = layout.read_text()
    patched = re.sub(
        r"(?m)^[ \t]*Components\.Battery[ \t]*\{\n.*?^[ \t]*\}\n",
        "",
        text,
        count=1,
        flags=re.S,
    )
    if "Components.Battery {" in patched:
        raise SystemExit(f"Unpatched battery component in {layout}")
    layout.write_text(patched)

avatar = ui / "components" / "UserAvatar.qml"
text = avatar.read_text()
marker = "    KirigamiComponents.AvatarButton {\n"
if marker not in text:
    raise SystemExit("Unexpected AvatarButton block; refusing to patch an unknown upstream layout")
if "color: root.themeHighlightColor" not in text:
    text = text.replace(marker, marker + "        color: root.themeHighlightColor\n", 1)
avatar.write_text(text)
PY

if kpackagetool6 --type Plasma/Applet --show "$plugin_id" >/dev/null 2>&1; then
    backup_dir="${XDG_STATE_HOME:-$HOME/.local/state}/cachy-dots/control-station-backups"
    mkdir -p "$backup_dir"
    backup="$backup_dir/KdeControlStation-$(date +%Y%m%d-%H%M%S)"
    cp -a "$HOME/.local/share/plasma/plasmoids/$plugin_id" "$backup"
    printf 'Backup de KDE Control Station guardado: %s\n' "$backup"
    kpackagetool6 --type Plasma/Applet --upgrade "$package_dir"
else
    kpackagetool6 --type Plasma/Applet --install "$package_dir"
fi
printf 'KDE Control Station %s instalado (con ajuste de compatibilidad Plasma 6).\n' "$version"
