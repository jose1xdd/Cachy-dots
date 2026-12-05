#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
shell_id="org.cachydots.glass-lock"
plasma_shell_id="org.kde.plasma.desktop"
shell_source="$repo_dir/shells/$shell_id"
plasma_shell_source="/usr/share/plasma/shells/$plasma_shell_id"
data_home="${XDG_DATA_HOME:-$HOME/.local/share}"
config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
shell_dest="$data_home/plasma/shells/$plasma_shell_id"
backup_root="$HOME/.local/state/cachy-dots/lockscreen-backups"
backup_dir="$backup_root/$(date -u +%Y%m%d-%H%M%S)-install-glass-lockscreen"
wallpaper="/usr/share/wallpapers/cachyos-wallpapers/Liquid.png"

for command in kwriteconfig6 kbuildsycoca6; do
    command -v "$command" >/dev/null || { printf 'Missing required command: %s\n' "$command" >&2; exit 1; }
done
[[ -s "$shell_source/contents/lockscreen/LockScreen.qml" ]] || {
    printf 'Lock-screen package source is incomplete: %s\n' "$shell_source" >&2
    exit 1
}
[[ -s "$plasma_shell_source/metadata.json" && -s "$plasma_shell_source/contents/main.js" ]] || {
    printf 'Installed Plasma desktop shell is incomplete: %s\n' "$plasma_shell_source" >&2
    exit 1
}
[[ -r "$wallpaper" ]] || { printf 'Expected wallpaper not found: %s\n' "$wallpaper" >&2; exit 1; }

install -d -m 700 "$backup_dir"
for name in kscreenlockerrc plasmashellrc; do
    if [[ -e "$config_home/$name" ]]; then
        cp -a -- "$config_home/$name" "$backup_dir/$name"
    else
        : > "$backup_dir/$name.was-absent"
    fi
done
if [[ -e "$shell_dest" ]]; then
    cp -a -- "$shell_dest" "$backup_dir/previous-shell-package"
else
    : > "$backup_dir/shell-package.was-absent"
fi

install -d "$shell_dest"
cp -a -- "$plasma_shell_source/." "$shell_dest/"
cp -a -- "$shell_source/contents/lockscreen/." "$shell_dest/contents/lockscreen/"
: > "$shell_dest/.cachy-dots-glass-lock-managed"

kwriteconfig6 --file "$config_home/plasmashellrc" --group Shell --key ShellPackage "$shell_id"
kwriteconfig6 --file "$config_home/kscreenlockerrc" --group Greeter --key WallpaperPlugin org.kde.image
kwriteconfig6 --file "$config_home/kscreenlockerrc" \
    --group Greeter --group Wallpaper --group org.kde.image --group General \
    --key Image "file://$wallpaper"
# Older revisions incorrectly selected an incomplete lock-only package as the
# global shell. Clear only that known-bad value; the installed overlay keeps
# Plasma's native shell ID and full desktop contents.
if [[ "$(kreadconfig6 --file "$config_home/plasmashellrc" --group Shell --key ShellPackage 2>/dev/null || true)" == "$shell_id" ]]; then
    kwriteconfig6 --file "$config_home/plasmashellrc" --group Shell --key ShellPackage --delete
fi
kbuildsycoca6 --noincremental >/dev/null

printf 'Glass lock-screen QML overlaid on the complete native Plasma shell. Backup: %s\n' "$backup_dir"
printf 'Preview with: /usr/lib/kscreenlocker_greet --testing --shell %q\n' "$shell_dest"
