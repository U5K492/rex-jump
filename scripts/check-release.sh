#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
if [ "$#" -ne 1 ] || ! printf '%s\n' "$1" | LC_ALL=C grep -Exq 'v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)'; then
    echo "Expected a tag like v1.2.3" >&2
    exit 1
fi
for file in rex-jump.lua pick.lua paths.lua editors.lua README.md README.ja.md LICENSE SECURITY.md docs/THREAT_MODEL.md docs/RELEASING.md assets/rex-jump.svg media/preview.svg; do
    if [ ! -s "$file" ]; then
        echo "Missing or empty: $file" >&2
        exit 1
    fi
done
