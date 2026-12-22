# mpv for Windows x64 (MSYS2 clang64, static + LuaJIT DLL)

自包含的 mpv 构建仓库：用 CMake ExternalProject 驱动 26 个上游包，在本机
**MSYS2 clang64** 环境里原生编译，除 LuaJIT 按上游 Windows 建议以动态库 `lua51.dll` 提供外，
全部依赖静态链接进 `mpv.exe`；发布包会同时附带 `lua51.dll`（与 `mpv.exe` 放在同一目录）。

结构参考 [HedioKojima/mpv-win](https://github.com/HedioKojima/mpv-win)
（其自身修改自 [Kosm8/mpv-winbuild](https://github.com/Kosm8/mpv-winbuild/tree/rm)，
MIT，见 `LICENSE`），差别在于**工具链层整体换掉**：

| 参考仓库（mpv-win） | 本仓库 |
|---|---|
| Linux 上交叉编译到 `x86_64-w64-mingw32` | Windows 上原生编译 |
| 下载 llvm-mingw（Kosm8）当工具链 | 直接用 MSYS2 `clang64` 的 clang / lld / llvm-ar |
| `llvm-compiler.in`、`llvm-ld.in`、`llvm-mingw-wrapper.cmake` 注入 `-target`/`--sysroot`/ThinLTO | 全部删除，编译器参数直接写进 `toolchain.cmake.in` |
| `meson_cross.txt.in` 交叉文件 | `meson_native.ini.in` 原生文件 |
| Rust 交叉编译 `x86_64-pc-windows-gnullvm` | 不编译 Rust 依赖，`subrandr` 暂不提供 |
| `create_symlink` 拼 third_party 目录 | `copy_directory`（Windows 无 symlink 权限保证） |
| 命令直接执行 `exec` / `reset_head.sh` 等 bash 脚本 | 一律 `bash exec ...`（Windows 没有 shebang 执行） |
| 打完包就 `postremovebuild` 删构建目录、`git restore` | 清理只保留为手动 `package-fullclean` 目标 |

## 分支与发布

- 只有 `clang64` 一条流水线（`.github/workflows/build.yml`），默认架构
  `-DGCC_ARCH=x86-64-v3`。
- 只出 Actions artifact（`mpv-x64-clang64-<UTC 时间戳>.7z`）。想要滚动 Release 时
  手动触发并勾 `release`。
- 不包含 `svtav1`、`subrandr`；AV1 解码由 dav1d 负责。
- 只改 `README.md`、`LICENSE`、`.gitattributes`、`.gitignore` 的 push 不会触发构建。

## 缓存与增量构建

- **MSYS2 侧**：`msys2/setup-msys2` 带 `update: true`，每次运行 `pacman -Syu` 到最新，
  安装列表里的工具链（clang/lld/llvm-ar/cmake/ninja/meson/ccache…）也都是最新版。
- **ccache 独立缓存**：`CCACHE_DIR` 放在仓库根目录的 `ccache/`（不在 `build/` 内，
  `build/` 被重建时不会跟着丢），上限 1G，配置了 `hash_dir = false` 和
  `CCACHE_BASEDIR`。CI 用 `clang64-ccache-*` 单独恢复/保存，按源码+配置指纹保存新快照，
  未变化的不会重复上传。
- **git 源码**：每次运行都会并行对 `src_packages` 下所有 git 仓库做
  `git fetch --depth 1` 并 reset 到远端（分支跟随分支名，tag 克隆跟随同名 tag）。
  源码缓存按源码指纹保存快照（源码没变时不重复上传）。
- **按包配置指纹**：
  - 全局指纹（`scripts/config-fingerprint.sh` 的 `global` 行）覆盖顶层
    `CMakeLists.txt`、`packages/CMakeLists.txt`、`toolchain.cmake.in`、
    `meson_native.ini.in`、`exec.in`、`ccache_conf.in`；这些变化才会丢弃整个
    `build/` 重来。
  - 每个 `packages/<name>.cmake` 有独立指纹（`libunibreak` 额外包含
    `scripts/gen-libunibreak-pc.sh`）。只改某个包的配置时，保留 `build/` 和已安装前缀，
    只清掉该包及其下游依赖的 stamp 重编。
  - `scripts/prepare-build.sh` 恢复缓存后校验 `.config-global`、`.source-rev` 和
    `prefix/lib/pkgconfig`，不符合时丢弃 `build/` 完整重建；若只是单包指纹变化，则只把
    对应包记入本轮定向重建集合。
- **定向重建**：`scripts/update-sources.sh` 把「源码变化的包 + 配置变化的包 + 所有下游
  （一直推到 mpv）」合并成闭包，`scripts/clean-package-stamps.sh` 只清这些包的
  configure/build/install/copy-binary stamp；其余包的构建结果原样复用。
- **缓存 key**：build 缓存 key = `clang64-build-v2-<工具链指纹>-<源码指纹>-<完整配置指纹>`；
  `restore-keys` 故意不绑定配置指纹，配置变化时仍先恢复旧 `build/` 再由
  `prepare-build.sh` 做精确清理。源码缓存和 build 缓存、ccache 都只在
  Build + Smoke test + 静态链接检查全部通过后才保存，失败不会污染缓存。
- **手动 fullclean**：触发 `workflow_dispatch` 并勾 `fullclean`，会运行
  `ninja -C build package-fullclean`（`scripts/package-fullclean.sh` 清掉所有 stamp、
  构建目录并 clean/reset 就地构建的 git 源码），从头完整编译。

## 构建

本地（MSYS2 CLANG64 shell，CMake >= 4.0）：

```bash
cmake -G Ninja -B build -S . \
  -DSINGLE_SOURCE_LOCATION="$(cygpath -m "$PWD/src_packages")" \
  -DGCC_ARCH=x86-64-v3
ninja -C build download
ninja -C build mpv
```

产物在 `build/mpv/mpv.exe`（同目录有 `lua51.dll`），所有自编依赖安装到 `build/prefix`。`-DGCC_ARCH=znver3` 可以按固定 CPU 优化（参考仓库默认 znver3，这里默认 `x86-64-v3` 以保证在别的机器上也能跑）。

CI：`.github/workflows/build.yml`，push 到 `clang64` 或手动触发（workflow_dispatch）才会构建；
手动触发可勾 `release` 发布滚动 release，勾 `fullclean` 全量重编。

## 目录

```
CMakeLists.txt             顶层：目标三元组、统一编译/链接参数、安装前缀、ccache、生成 toolchain/meson native 文件
toolchain.cmake.in         原生 clang64 工具链（clang/clang++、llvm-windres、-O3 -march、-static）
meson_native.ini.in        meson 原生文件（static、prefer_static、ccache、c_args/c_link_args）
exec.in                    每个包的执行包装：PATH、PKG_CONFIG_LIBDIR、AR/NM/RANLIB/STRIP、CC/CXX、ccache 环境
scripts/source-rev.sh      统一的源码指纹计算脚本（工作流与缓存 key 共用同一算法）
scripts/config-fingerprint.sh  全局 + 每包配置指纹
scripts/prepare-build.sh   校验恢复的 build 状态、计算配置变化包并执行 CMake configure
scripts/update-sources.sh  并行更新源码、合并配置变化包并计算下游闭包
scripts/clean-package-stamps.sh  清理指定包的 stamp
scripts/package-fullclean.sh     全量清理 stamp、构建目录和就地 git 源码
scripts/gen-libunibreak-pc.sh    从上游 configure.ac 读取版本号生成 libunibreak.pc
packages/CMakeLists.txt    包清单、download/fullclean 聚合目标，导出 package-deps.txt / package-layout.txt
packages/*.cmake           每个包一个定义（git 源、configure、build、install；公共 cmake 参数用 ${EP_CMAKE_ARGS}）
```

Meson 包统一使用 `meson setup --reconfigure`，不再需要单独的清理 `meson-*` 的 ExternalProject step。

## 依赖与取舍

包集合与参考仓库基本一致，只保留当前链路实际启用的 26 个包：
`xz uchardet zlib zstd lcms2 libiconv nvcodec-headers luajit fribidi freetype2 harfbuzz
libunibreak libass xxhash dav1d libarchive spirv-headers spirv-tools spirv-cross glslang
vulkan-header shaderc fast_float libplacebo ffmpeg mpv`。
未启用的 curl/openssl 相关包定义已删除（需要时从 Git 历史恢复）。

- LuaJIT 按官方 `src/Makefile` 的 Windows 说明使用 `BUILDMODE=dynamic`（生成 `lua51.dll`；
  静态模式在 Windows 下无法加载运行期 C 模块），安装导入库供 mpv 链接，并把 `lua51.dll`
  随 `mpv.exe` 一起复制/打包；其余库仍全部静态链接。
- FFmpeg 沿用参考仓库的极简配置：只留原生解码器、`d3d11va`+`nvdec` 硬解、`libdav1d`，
  关掉 doc/programs/大部分编码器。mkv/mp4 由 mpv 自己的 demuxer 处理，不依赖 FFmpeg 的 matroska demuxer。
- mpv 侧 `-Dgl=disabled -Ddirect3d=disabled`，libplacebo 侧 `-Dopengl=disabled -Dvulkan=disabled`：
  视频输出走 D3D11（`--vo=gpu`/`gpu-next`），与参考仓库一致；想要 Vulkan/OpenGL 后端需要同时改这两处。
- 例外：`libiconv` 用固定 `URL_HASH` 的发行包，不跟上游走（源码包本来就没有「新版本」概念）。