#!/bin/bash
set -euo pipefail

src=$1
out=$2
prefix=$3

version=""
if [ -f "$src/configure.ac" ]; then
    version=$(sed -n 's/^AC_INIT(\[libunibreak\],\[\([^]]*\)\].*/\1/p' "$src/configure.ac")
fi
if [ -z "$version" ] && [ -f "$src/src/unibreakbase.h" ]; then
    # UNIBREAK_VERSION 只编码主/次版本（如 0x0800 -> 8.0），仅作没有 configure.ac 时的兜底。
    raw=$(sed -n 's/^#define[[:space:]]\+UNIBREAK_VERSION[[:space:]]\+0x\([0-9A-Fa-f]\{4\}\).*/\1/p' \
        "$src/src/unibreakbase.h")
    if [ -n "$raw" ]; then
        version="$((16#$raw >> 8)).$((16#$raw & 255))"
    fi
fi
if [ -z "$version" ]; then
    echo "gen-libunibreak-pc: cannot determine libunibreak version" >&2
    exit 1
fi

cat > "$out" <<PC
prefix=$prefix
exec_prefix=\${prefix}
libdir=\${exec_prefix}/lib
includedir=\${prefix}/include

Name: libunibreak
Description: Unicode line breaking and word breaking
Version: $version
Libs: -L\${libdir} -lunibreak
Cflags: -I\${includedir}
PC
