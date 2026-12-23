#!/bin/bash
# 验证 ThinLTO 参数是否真正进入了各包生成的编译/链接命令。
# ExternalProject 的日志默认重定向到单独文件，这里直接检查构建系统产物，
# 避免出现"配置里写了但实际没有生效"的静默回退。
set -euo pipefail

root=${1:-build}
failed=0

ninja_packages=(
    # Meson 包：-Db_lto=true -Db_lto_mode=thin
    dav1d
    freetype2
    fribidi
    harfbuzz
    lcms2
    zstd
    libass
    libplacebo
    mpv
    # CMake 包：CMAKE_INTERPROCEDURAL_OPTIMIZATION=ON
    xz
    uchardet
    xxhash
    libarchive
    spirv-cross
)
# zlib-ng 上游在 WITH_NATIVE_INSTRUCTIONS=OFF 时会强制关闭 IPO/LTO，
# 保持运行期 CPU 分派的可移植性，因此不列入 LTO 验证列表。

for pkg in "${ninja_packages[@]}"; do
    file="$root/packages/$pkg-prefix/src/$pkg-build/build.ninja"
    if [ ! -f "$file" ]; then
        echo "FAIL $pkg: missing $file"
        failed=1
        continue
    fi
    if grep -Eq '^[[:space:]]*(ARGS|FLAGS) = .*-flto=thin' "$file"; then
        echo "OK   $pkg: -flto=thin in compile flags"
    else
        echo "FAIL $pkg: no -flto=thin in compile flags ($file)"
        failed=1
    fi
done

# mpv 最终链接必须带 -flto=thin，否则静态库里的 ThinLTO bitcode 不会做跨模块优化。
mpv_ninja="$root/packages/mpv-prefix/src/mpv-build/build.ninja"
if [ -f "$mpv_ninja" ] && grep -Eq '^[[:space:]]*LINK_ARGS = .*-flto=thin' "$mpv_ninja"; then
    echo "OK   mpv: -flto=thin in link flags"
else
    echo "FAIL mpv: no -flto=thin in link flags"
    failed=1
fi

# FFmpeg 把 --enable-lto=thin 写入 config.mak 的 CFLAGS/LDFLAGS。
ffmpeg_cfg=$(find "$root/packages/ffmpeg-prefix/src" -maxdepth 3 -path '*/ffbuild/config.mak' -print -quit 2>/dev/null || true)
if [ -n "$ffmpeg_cfg" ] && grep -q -- '-flto=thin' "$ffmpeg_cfg"; then
    echo "OK   ffmpeg: -flto=thin in ${ffmpeg_cfg#"$root"/}"
else
    echo "FAIL ffmpeg: no -flto=thin in ffbuild/config.mak"
    failed=1
fi

# libiconv 通过 configure 环境变量注入 LTO，构建日志里能看到实际编译命令。
libiconv_log="$root/packages/libiconv-prefix/src/libiconv-stamp/libiconv-build-out.log"
if [ -f "$libiconv_log" ] && grep -q -- '-flto=thin' "$libiconv_log"; then
    echo "OK   libiconv: -flto=thin in build commands"
else
    echo "FAIL libiconv: no -flto=thin in build log"
    failed=1
fi

# libunibreak 走手写 Makefile，编译命令会打印到 ExternalProject 的构建日志。
libunibreak_log="$root/packages/libunibreak-prefix/src/libunibreak-stamp/libunibreak-build-out.log"
libunibreak_cmd="$root/packages/libunibreak-prefix/src/libunibreak-stamp/libunibreak-build-.cmake"
if { [ -f "$libunibreak_log" ] && grep -q -- '-flto=thin' "$libunibreak_log"; } ||
    { [ -f "$libunibreak_cmd" ] && grep -q -- '-flto=thin' "$libunibreak_cmd"; }; then
    echo "OK   libunibreak: -flto=thin in build commands"
else
    echo "FAIL libunibreak: no -flto=thin in build log/commands"
    failed=1
fi

if [ "$failed" -ne 0 ]; then
    echo "ThinLTO verification failed." >&2
    exit 1
fi
echo "OK: ThinLTO flags verified for all expected packages."