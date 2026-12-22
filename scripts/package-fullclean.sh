#!/bin/bash
# Full clean: remove all ExternalProject stamp files and build directories,
# and reset/clean in-source git trees. Generated ExternalProject scripts/logs
# are kept so the next ninja invocation can rebuild without reconfiguring CMake.
set -euo pipefail

to_unix_path() {
    if command -v cygpath >/dev/null 2>&1; then
        cygpath -u "$1"
    else
        printf '%s\n' "$1"
    fi
}

build_dir=$(to_unix_path "${1:-build}")
layout="$build_dir/package-layout.txt"

[ -s "$layout" ] || { echo "package-fullclean: missing $layout" >&2; exit 1; }

while IFS='|' read -r package src_dir bin_dir git_repo build_in_source; do
    package=${package%$'\r'}
    src_dir=${src_dir%$'\r'}
    bin_dir=${bin_dir%$'\r'}
    git_repo=${git_repo%$'\r'}
    build_in_source=${build_in_source%$'\r'}
    [ -n "$package" ] || continue
    src=$(to_unix_path "$src_dir")
    bin=$(to_unix_path "$bin_dir")
    stamp="$build_dir/packages/$package-prefix/src/$package-stamp"

    if [ -d "$stamp" ]; then
        find "$stamp" -maxdepth 1 -type f \
            ! -name '*.cmake' ! -name '*.log' ! -name '*-lastrun.txt' ! -name 'gitinfo.txt' \
            -delete
    fi

    if [ "$build_in_source" = "1" ]; then
        if [ -n "$git_repo" ] && [ -d "$src/.git" ]; then
            git -C "$src" clean -dfx
            git -C "$src" reset --hard -q
        elif [ -d "$src" ]; then
            find "$src" -mindepth 1 -delete
        fi
    elif [ -d "$bin" ]; then
        find "$bin" -mindepth 1 -delete
    fi
done < "$layout"