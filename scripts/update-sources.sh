#!/bin/bash
# Fetch/reset every git source repository in parallel, merge source changes
# with recipe changes from config-changed.txt, expand the reverse dependency
# closure and output the packages that must be rebuilt as "pkgs".
set -euo pipefail

build_dir=build
changed_file=config-changed.txt
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

declare -A affected=()
if [ -s "$changed_file" ]; then
    while read -r name; do
        [ -n "$name" ] || continue
        affected[$name]=1
    done < "$changed_file"
fi

[ -s "$build_dir/package-layout.txt" ] || { echo "::error::build/package-layout.txt 缺失" >&2; exit 1; }
declare -A active=()
while IFS='|' read -r p _rest; do
    p=${p%$'\r'}
    [ -n "$p" ] && active[$p]=1
done < "$build_dir/package-layout.txt"

repos=()
pids=()
if [ -d src_packages ]; then
    for d in src_packages/*/; do
        [ -d "$d/.git" ] || continue
        name=${d%/}
        name=${name##*/}
        if [ -z "${active[$name]:-}" ]; then
            echo "::notice title=prune stale source::$name"
            rm -rf "$d"
            continue
        fi
        repos+=("$name")
        (
            export GIT_TERMINAL_PROMPT=0
            old=$(git -C "$d" rev-parse HEAD)
            ref=$(git -C "$d" rev-parse --abbrev-ref HEAD)
            if [ "$ref" = "HEAD" ]; then
                # tag 浅克隆（比如 luajit v2.1）：跟随同名 tag
                tag=$(git -C "$d" describe --tags --exact-match 2>/dev/null || true)
                [ -n "$tag" ] || { echo "::error::detached HEAD without tag: $name" >&2; exit 1; }
                git -C "$d" fetch -q --depth 1 --force origin "+refs/tags/$tag:refs/tags/$tag" \
                    || { echo "::error::fetch failed: $name" >&2; exit 1; }
                new=$(git -C "$d" rev-parse "refs/tags/$tag^{commit}")
            else
                git -C "$d" fetch -q --depth 1 --force origin "+refs/heads/$ref:refs/remotes/origin/$ref" \
                    || { echo "::error::fetch failed: $name" >&2; exit 1; }
                new=$(git -C "$d" rev-parse "refs/remotes/origin/$ref")
            fi
            git -C "$d" reset -q --hard "$new" \
                || { echo "::error::reset failed: $name" >&2; exit 1; }
            new=$(git -C "$d" rev-parse HEAD)
            if [ "$old" != "$new" ]; then
                echo "::notice title=source updated::$name ${old:0:8} -> ${new:0:8}"
                printf '%s\n' "$name" > "$tmp/$name.changed"
            fi
        ) &
        pids+=("$!")
    done
fi

failed=0
for pid in "${pids[@]}"; do
    if ! wait "$pid"; then
        failed=1
    fi
done
if [ "$failed" -ne 0 ]; then
    echo "::error::源码更新失败" >&2
    exit 1
fi

for name in "${repos[@]}"; do
    if [ -f "$tmp/$name.changed" ]; then
        affected[$name]=1
    fi
done

# 变更包 + 所有下游依赖者（含 mpv）的闭包。
# 依赖表由 CMake 从目标的 _EP_DEPENDS 生成。
[ -s "$build_dir/package-deps.txt" ] || { echo "::error::build/package-deps.txt 缺失" >&2; exit 1; }
declare -A deps=()
while read -r p q; do
    p=${p%$'\r'}
    q=${q%$'\r'}
    [ -n "${p:-}" ] || continue
    deps[$p]="${deps[$p]:-} $q"
done < "$build_dir/package-deps.txt"

while :; do
    added=0
    for p in "${!deps[@]}"; do
        [ -n "${affected[$p]:-}" ] && continue
        for q in ${deps[$p]:-}; do
            if [ -n "${affected[$q]:-}" ]; then
                affected[$p]=1
                added=1
                break
            fi
        done
    done
    if [ "$added" = "0" ]; then
        break
    fi
done

set_pkgs=""
if [ "${#affected[@]}" -gt 0 ]; then
    mapfile -t sorted_pkgs < <(printf '%s\n' "${!affected[@]}" | LC_ALL=C sort)
    set_pkgs="${sorted_pkgs[*]}"
fi

if [ -n "${GITHUB_OUTPUT:-}" ]; then
    out=$GITHUB_OUTPUT
    if command -v cygpath >/dev/null 2>&1; then
        out=$(cygpath -u "$GITHUB_OUTPUT")
    fi
    echo "pkgs=$set_pkgs" >> "$out"
fi
echo "本轮变更包：${set_pkgs:-无}"