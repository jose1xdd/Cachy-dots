#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 1 ]]; then
    printf 'Usage: %s FILE.qml [FILE.qml ...]\n' "$0" >&2
    exit 2
fi

if command -v qmllint >/dev/null 2>&1; then
    qmllint_bin=$(command -v qmllint)
elif [[ -x /usr/lib/qt6/bin/qmllint ]]; then
    qmllint_bin=/usr/lib/qt6/bin/qmllint
else
    printf 'qmllint is unavailable; install the qt6-declarative package.\n' >&2
    exit 127
fi

status=0
for file in "$@"; do
    if [[ ! -f "$file" || ! -r "$file" ]]; then
        printf 'Not a readable QML file: %s\n' "$file" >&2
        status=2
        continue
    fi
    "$qmllint_bin" "$file" || status=1
done
exit "$status"
