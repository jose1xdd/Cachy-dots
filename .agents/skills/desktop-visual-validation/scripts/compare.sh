#!/usr/bin/env bash
set -euo pipefail
if [[ $# -lt 2 || $# -gt 3 ]]; then
    printf 'Usage: %s REFERENCE.png RESULT.png [DIFF.png]\n' "$0" >&2
    exit 2
fi
reference=$1
result=$2
diff=${3:-${result%.*}-diff.png}
if ! command -v magick >/dev/null 2>&1; then
    printf 'ImageMagick 7 (magick) is required for this optional comparison.\n' >&2
    exit 127
fi
if [[ ! -r "$reference" || ! -r "$result" ]]; then
    printf 'Both input images must exist and be readable.\n' >&2
    exit 2
fi
mkdir -p -- "$(dirname -- "$diff")"
# The metric is supporting evidence; inspect both source images and the diff visually.
if metric=$(magick compare -metric AE "$reference" "$result" "$diff" 2>&1); then
    compare_status=0
else
    compare_status=$?
fi
if [[ $compare_status -gt 1 ]]; then
    printf 'ImageMagick comparison failed (exit %s): %s\n' "$compare_status" "$metric" >&2
    exit "$compare_status"
fi
printf 'AE metric: %s\nDiff image: %s\n' "$metric" "$diff"
