#!/bin/bash
# Validate/restore the build directory state, compute which package recipes
# changed, write config-changed.txt and run the CMake configure step.
set -euo pipefail

build_dir=build
fingerprints=${FINGERPRINTS_FILE:-current-fingerprints.txt}
rev0=${REV0:-}

[ -s "$fingerprints" ] || { echo "::error::缺少配置指纹文件: $fingerprints" >&2; exit 1; }

declare -A current_pkgs=()
current_global=""
while read -r kind name hash; do
    kind=${kind%$'\r'}
    name=${name%$'\r'}
    hash=${hash%$'\r'}
    [ -n "${kind:-}" ] || continue
    if [ "$kind" = "global" ]; then
        current_global=$name
    elif [ "$kind" = "package" ]; then
        current_pkgs[$name]=$hash
    fi
done < "$fingerprints"
[ -n "$current_global" ] || { echo "::error::配置指纹缺少 global 行" >&2; exit 1; }

wiped=false
need_reset=false
if [ ! -d "$build_dir" ]; then
    need_reset=true
elif [ ! -f "$build_dir/.config-global" ] || [ "$(cat "$build_dir/.config-global" 2>/dev/null || true)" != "$current_global" ]; then
    echo "全局构建配置指纹不匹配或缺失，丢弃 build 目录"
    need_reset=true
elif [ ! -f "$build_dir/.package-hashes" ]; then
    echo "build 缓存缺少包配置指纹，丢弃 build 目录"
    need_reset=true
elif [ ! -f "$build_dir/.source-rev" ] || [ "$(cat "$build_dir/.source-rev" 2>/dev/null || true)" != "$rev0" ]; then
    echo "build 对应的源码状态（$(cat "$build_dir/.source-rev" 2>/dev/null || echo 无)）与当前恢复的源码（$rev0）不一致，丢弃 build 目录"
    need_reset=true
elif [ ! -d "$build_dir/prefix/lib/pkgconfig" ]; then
    echo "build 缓存缺少安装前缀，丢弃 build 目录做一次完整构建"
    need_reset=true
fi

if [ "$need_reset" = "true" ]; then
    rm -rf "$build_dir"
    mkdir -p "$build_dir"
    : > config-changed.txt
    wiped=true
else
    declare -A old_pkgs=()
    while read -r kind name hash; do
        kind=${kind%$'\r'}
        name=${name%$'\r'}
        hash=${hash%$'\r'}
        [ "$kind" = "package" ] || continue
        old_pkgs[$name]=$hash
    done < "$build_dir/.package-hashes"

    changed=()
    for name in "${!current_pkgs[@]}"; do
        if [ -z "${old_pkgs[$name]:-}" ] || [ "${old_pkgs[$name]}" != "${current_pkgs[$name]}" ]; then
            changed+=("$name")
        fi
    done
    : > config-changed.txt
    if [ "${#changed[@]}" -gt 0 ]; then
        printf '%s\n' "${changed[@]}" | LC_ALL=C sort > config-changed.txt
        echo "配置发生变化的包：$(tr '\n' ' ' < config-changed.txt)"
    fi
fi

printf '%s\n' "$current_global" > "$build_dir/.config-global"
grep '^package ' "$fingerprints" > "$build_dir/.package-hashes"

if [ -n "${GITHUB_OUTPUT:-}" ]; then
    out=$GITHUB_OUTPUT
    if command -v cygpath >/dev/null 2>&1; then
        out=$(cygpath -u "$GITHUB_OUTPUT")
    fi
    echo "wiped=$wiped" >> "$out"
fi

if command -v cygpath >/dev/null 2>&1; then
    source_path=$(cygpath -m "$PWD/src_packages")
else
    source_path="$PWD/src_packages"
fi

cmake -G Ninja -B "$build_dir" -S . \
    -DSINGLE_SOURCE_LOCATION="$source_path" \
    -DENABLE_CCACHE=ON

if [ ! -s "$build_dir/package-deps.txt" ]; then
    echo "::error::CMake 没有导出 build/package-deps.txt" >&2
    exit 1
fi
cat "$build_dir/package-deps.txt"