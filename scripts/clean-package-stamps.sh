#!/bin/bash
# Remove the configure/build/install/copy stamps of the given packages so
# ninja rebuilds them (and keeps their build directories for incremental work).
set -euo pipefail

[ "$#" -gt 0 ] || exit 0

for p in "$@"; do
    echo "清理受影响包: $p"
    for s in mkdir configure build install copy-binary; do
        rm -f "build/packages/$p-prefix/src/$p-stamp/$p-$s"
    done
done