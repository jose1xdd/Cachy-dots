#!/usr/bin/env bash
set -euo pipefail

usage() { printf 'Usage: %s before|after LABEL [full|active|region] [OUTPUT_DIR]\n' "$0" >&2; }
if [[ $# -lt 2 || $# -gt 4 ]]; then usage; exit 2; fi
phase=$1
label=$2
mode=${3:-full}
out_dir=${4:-visual-evidence}
case "$phase" in before|after) ;; *) usage; exit 2 ;; esac
case "$mode" in full|active|region) ;; *) usage; exit 2 ;; esac
if [[ ! "$label" =~ ^[A-Za-z0-9._-]+$ ]]; then
    printf 'Label may contain only letters, digits, dot, underscore and dash.\n' >&2
    exit 2
fi
if ! command -v spectacle >/dev/null 2>&1; then
    printf 'Spectacle is not installed or not on PATH.\n' >&2
    exit 127
fi
if command -v qdbus6 >/dev/null 2>&1 && ! qdbus6 --session >/dev/null 2>&1; then
    printf 'Cannot access the KDE session bus from this process; run outside the sandbox or provide a manual screenshot.\n' >&2
    exit 1
fi
mkdir -p -- "$out_dir"
stamp=$(date +%Y%m%d-%H%M%S)
out="$out_dir/${phase}-${label}-${stamp}.png"
case "$mode" in
    full) spectacle --background --nonotify --fullscreen --output "$out" ;;
    active) spectacle --background --nonotify --activewindow --output "$out" ;;
    region) spectacle --region --output "$out" ;;
esac
if [[ ! -s "$out" ]]; then
    printf 'Spectacle did not create a non-empty image: %s\n' "$out" >&2
    exit 1
fi
printf '%s\n' "$out"
