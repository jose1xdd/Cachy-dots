#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
theme_source="$repo_dir/themes/cachy-glass/plymouth"
theme_id="cachy-glass"
theme_dest="/usr/share/plymouth/themes/$theme_id"
backup_root="/var/lib/cachy-dots/plymouth-backups"
backup_dir="$backup_root/$(date -u +%Y%m%d-%H%M%S)-$theme_id"

if [[ $EUID -ne 0 ]]; then
    printf 'This boot theme needs administrator access to install into the initramfs.\n' >&2
    printf 'Run: sudo %q\n' "$0" >&2
    exit 1
fi
for command in plymouth-set-default-theme /usr/bin/mkinitcpio /usr/bin/limine-mkinitcpio lsinitcpio; do
    command -v "$command" >/dev/null || { printf 'Missing required command: %s\n' "$command" >&2; exit 1; }
done
[[ -s "$theme_source/$theme_id.plymouth" ]] || { printf 'Theme source is incomplete: %s\n' "$theme_source" >&2; exit 1; }
[[ -r /etc/plymouth/plymouthd.conf && -r /etc/mkinitcpio.conf ]] || { printf 'Plymouth or mkinitcpio configuration is unavailable.\n' >&2; exit 1; }
hooks_line="$(grep -E '^HOOKS=\(' /etc/mkinitcpio.conf | head -n 1)"
hooks_text="${hooks_line#HOOKS=(}"
hooks_text="${hooks_text%)}"
read -r -a hooks <<< "$hooks_text"
plymouth_index=-1
encrypt_index=-1
for index in "${!hooks[@]}"; do
    [[ ${hooks[$index]} == plymouth ]] && plymouth_index=$index
    [[ ${hooks[$index]} == sd-encrypt ]] && encrypt_index=$index
done
if (( plymouth_index < 0 || encrypt_index < 0 || plymouth_index >= encrypt_index )); then
    printf "Expected hooks 'plymouth' before 'sd-encrypt'; refusing to change boot theme.\n" >&2
    exit 1
fi
if [[ -e "$theme_dest" && ! -f "$theme_dest/.cachy-dots-managed" ]]; then
    printf 'Refusing to overwrite an unowned theme directory: %s\n' "$theme_dest" >&2
    exit 1
fi

install -d -m 700 "$backup_dir"
cp -a -- /etc/plymouth/plymouthd.conf "$backup_dir/plymouthd.conf"
cp -a -- /etc/mkinitcpio.conf "$backup_dir/mkinitcpio.conf"
if [[ -r /boot/limine.conf ]]; then cp -a -- /boot/limine.conf "$backup_dir/limine.conf"; fi
shopt -s nullglob
images=(/boot/initramfs*.img)
for image in "${images[@]}"; do cp -a -- "$image" "$backup_dir/"; done
shopt -u nullglob
[[ ${#images[@]} -gt 0 ]] || { printf 'No initramfs images found under /boot; refusing activation.\n' >&2; exit 1; }
if [[ -d "$theme_dest" ]]; then cp -a -- "$theme_dest" "$backup_dir/previous-theme"; fi

install -d "$theme_dest"
cp -a -- "$theme_source/." "$theme_dest/"
chown -R root:root "$theme_dest"
install -m 644 /dev/null "$theme_dest/.cachy-dots-managed"
if ! plymouth-set-default-theme --list | grep -Fx "$theme_id" >/dev/null; then
    printf 'Plymouth did not recognize the installed theme; refusing initramfs rebuild.\n' >&2
    exit 1
fi
plymouth-set-default-theme "$theme_id"
/usr/bin/mkinitcpio -P
/usr/bin/limine-mkinitcpio

machine_id="$(cat /etc/machine-id)"
verified_kernels=0
for kernel_dir in "/boot/$machine_id"/*; do
    [[ -d "$kernel_dir" && -s "$kernel_dir/initramfs" ]] || continue
    if ! lsinitcpio "$kernel_dir/initramfs" | rg -F "plymouth/themes/$theme_id/$theme_id.plymouth" >/dev/null; then
        printf 'New theme assets are missing from %s; restore the prior theme before rebooting.\n' "$kernel_dir/initramfs" >&2
        exit 1
    fi
    ((verified_kernels += 1))
done
(( verified_kernels > 0 )) || { printf 'No Limine initramfs images were found for verification.\n' >&2; exit 1; }
printf 'Plymouth theme installed. Backup: %s\n' "$backup_dir"
printf 'Existing LUKS configuration and Limine kernel command lines were preserved.\n'
