#!/usr/bin/env bash
set -euo pipefail

repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
case "${1:-}" in
    enable)
        "$repo/scripts/switch-theme.sh" gaming
        # Remove optional telemetry side panels; the dock's native
        # dodge-windows behavior keeps it out of fullscreen games.
        "$repo/scripts/configure-plasma.sh" --base
        printf 'Gaming mode enabled. No kernel, driver, VRR, HDR or KWin performance settings were changed.\n'
        ;;
    disable)
        profile="${2:-dark}"
        case "$profile" in light|dark) ;; *) printf 'Uso: %s disable [light|dark]\n' "$0" >&2; exit 2 ;; esac
        "$repo/scripts/switch-theme.sh" "$profile"
        "$repo/scripts/configure-plasma.sh" --widgets
        printf 'Gaming mode disabled; profile %s restored.\n' "$profile"
        ;;
    *)
        printf 'Uso: %s enable|disable [light|dark]\n' "$0" >&2
        exit 2
        ;;
esac
