#!/bin/bash
# Calculate a stable source fingerprint for all git repositories under src_packages.
# Format: sha256 of sorted "<package> <HEAD>\n" lines, 12 hex chars; prints "cold" if none.
set -euo pipefail

root=${1:-src_packages}
shopt -s nullglob
git_dirs=("$root"/*/.git)
if [ "${#git_dirs[@]}" -eq 0 ]; then
    echo cold
    exit 0
fi

for git_dir in "${git_dirs[@]}"; do
    dir=${git_dir%/.git}
    name=${dir##*/}
    head=$(git -C "$dir" rev-parse HEAD)
    printf '%s %s\n' "$name" "$head"
done | LC_ALL=C sort | sha256sum | cut -c1-12