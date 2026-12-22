#!/bin/bash
# Calculate a stable source fingerprint for enabled package git repositories.
# Format: sha256 of sorted "<package> <HEAD>\n" lines, 12 hex chars; prints "cold" if none.
set -euo pipefail

root=${1:-src_packages}
shopt -s nullglob
entries=()
for file in packages/*.cmake; do
    name=${file##*/}
    name=${name%.cmake}
    dir="$root/$name"
    [ -d "$dir/.git" ] || continue
    head=$(git -C "$dir" rev-parse HEAD)
    entries+=("$name $head")
done
if [ "${#entries[@]}" -eq 0 ]; then
    echo cold
    exit 0
fi
printf '%s\n' "${entries[@]}" | LC_ALL=C sort | sha256sum | cut -c1-12
