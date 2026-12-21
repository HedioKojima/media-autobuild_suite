#!/bin/bash
# Calculate a stable source fingerprint for all git repositories under src_packages.
# Format: sha256 of sorted "<package> <HEAD>\n" lines, 12 hex chars; prints "cold" if none.
set -euo pipefail

root=${1:-src_packages}
shopt -s nullglob
dirs=("$root"/*/)
lines=""
for d in "${dirs[@]}"; do
    [ -d "$d/.git" ] || continue
    name=$(basename "$d")
    head=$(git -C "$d" rev-parse HEAD)
    lines+="${name} ${head}"$'\n'
done
if [ -z "$lines" ]; then
    echo cold
else
    printf '%s' "$lines" | LC_ALL=C sort | sha256sum | cut -c1-12
fi
