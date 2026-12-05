#!/usr/bin/env bash
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    printf 'Run this rollback with administrator access: sudo %q BACKUP_DIRECTORY\n' "$0" >&2
    exit 1
fi
if [[ $# -ne 1 || ! -d "$1" ]]; then
    printf 'Usage: %s BACKUP_DIRECTORY\n' "$0" >&2
    exit 2
fi
backup_dir="$(realpath -- "$1")"
[[ -s "$backup_dir/plymouthd.conf" && -s "$backup_dir/mkinitcpio.conf" ]] || {
    printf 'Backup is incomplete; refusing rollback.\n' >&2
    exit 1
}
cp -a -- "$backup_dir/plymouthd.conf" /etc/plymouth/plymouthd.conf
cp -a -- "$backup_dir/mkinitcpio.conf" /etc/mkinitcpio.conf
/usr/bin/mkinitcpio -P
/usr/bin/limine-mkinitcpio
printf 'Plymouth configuration restored and Limine entries rebuilt with the previous theme. Backup: %s\n' "$backup_dir"
