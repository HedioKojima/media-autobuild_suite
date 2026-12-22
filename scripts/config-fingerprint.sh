#!/bin/bash
# Print global and per-package configuration fingerprints.
# Format:
#   global <16-hex>
#   package <name> <16-hex>   (one line per packages/*.cmake, sorted by name)
set -euo pipefail

root=${1:-.}

short_hash() {
    sha256sum | cut -c1-16
}

global_hash=$(
    {
        echo "global-v1"
        cat "$root/CMakeLists.txt" \
            "$root/packages/CMakeLists.txt" \
            "$root/toolchain.cmake.in" \
            "$root/meson_native.ini.in" \
            "$root/exec.in" \
            "$root/ccache_conf.in"
    } | short_hash
)
echo "global $global_hash"

shopt -s nullglob
for file in "$root"/packages/*.cmake; do
    name=${file##*/}
    name=${name%.cmake}
    package_hash=$(
        {
            echo "package-v1"
            cat "$file"
            if [ "$name" = "libunibreak" ]; then
                cat "$root/scripts/gen-libunibreak-pc.sh"
            fi
        } | short_hash
    )
    echo "package $name $package_hash"
done | LC_ALL=C sort