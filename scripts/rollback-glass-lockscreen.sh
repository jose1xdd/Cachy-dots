#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 || ! -d "$1" ]]; then
    printf 'Usage: %s BACKUP_DIRECTORY\n' "$0" >&2
    exit 2
fi
backup_dir="$(realpath -- "$1")"
config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
legacy_shell_id="org.cachydots.glass-lock"
shell_id="org.kde.plasma.desktop"
shell_dest="${XDG_DATA_HOME:-$HOME/.local/share}/plasma/shells/$shell_id"

for name in kscreenlockerrc plasmashellrc; do
    if [[ -f "$backup_dir/$name" ]]; then
        cp -a -- "$backup_dir/$name" "$config_home/$name"
    elif [[ -f "$backup_dir/$name.was-absent" ]]; then
        if [[ "$name" == plasmashellrc ]]; then
            kwriteconfig6 --file "$config_home/plasmashellrc" --group Shell --key ShellPackage --delete
        fi
    else
        printf 'Backup is incomplete (missing %s); nothing further restored.\n' "$name" >&2
        exit 1
    fi
done

if [[ "$(kreadconfig6 --file "$config_home/plasmashellrc" --group Shell --key ShellPackage 2>/dev/null || true)" == "$legacy_shell_id" ]]; then
    kwriteconfig6 --file "$config_home/plasmashellrc" --group Shell --key ShellPackage --delete
fi

if [[ -d "$shell_dest" && -f "$shell_dest/.cachy-dots-glass-lock-managed" ]]; then
    mv -- "$shell_dest" "$backup_dir/installed-glass-shell-package"
fi
if [[ -d "$backup_dir/previous-shell-package" ]]; then
    mv -- "$backup_dir/previous-shell-package" "$shell_dest"
fi
kbuildsycoca6 --noincremental >/dev/null
printf 'Lock-screen configuration restored from %s\n' "$backup_dir"
