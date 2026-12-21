cmake_minimum_required(VERSION 4.0)
project(mpv-win NONE)

include(ProcessorCount)
include(ExternalProject)
include(${CMAKE_CURRENT_SOURCE_DIR}/cmake/custom_steps.cmake)

if(NOT CMAKE_GENERATOR STREQUAL "Ninja")
    message(WARNING "Generator \"${CMAKE_GENERATOR}\" is unsupported!\nUse Ninja.")
endif()

# This build is a native MSYS2 clang64 build: no cross compiler, no sysroot,
# everything is installed into build/prefix and linked statically.
set(TARGET_ARCH "x86_64-w64-mingw32" CACHE STRING "Triple used for naming and configure --build/--arch.")
string(REGEX MATCH "^[^-]+" TARGET_CPU "${TARGET_ARCH}")
set(GCC_ARCH "x86-64-v3" CACHE STRING "Value for -march/-mtune (znver3 etc. for a fixed CPU)")
if(NOT GCC_ARCH MATCHES "^[A-Za-z0-9._-]+$")
    message(FATAL_ERROR "Invalid GCC_ARCH value: '${GCC_ARCH}'")
endif()

# 编译/链接参数只在这里维护一份，再注入 toolchain / meson / exec 和相关包。
set(COMMON_OPT_FLAGS -O3 -march=${GCC_ARCH} -ffunction-sections -fdata-sections)
list(JOIN COMMON_OPT_FLAGS " " COMMON_OPT_FLAGS_STR)
string(REPLACE ";" "', '" COMMON_OPT_FLAGS_MESON "${COMMON_OPT_FLAGS}")
set(COMMON_OPT_FLAGS_MESON "'${COMMON_OPT_FLAGS_MESON}'")

set(COMMON_LINK_FLAGS -static -fuse-ld=lld -Wl,--gc-sections)
list(JOIN COMMON_LINK_FLAGS " " COMMON_LINK_FLAGS_STR)
string(REPLACE ";" "', '" COMMON_LINK_FLAGS_MESON "${COMMON_LINK_FLAGS}")
set(COMMON_LINK_FLAGS_MESON "'${COMMON_LINK_FLAGS_MESON}'")

processorcount(CPU_COUNT)
if(CPU_COUNT EQUAL 0)
    set(CPU_COUNT 1)
endif()
set(MAKEJOBS ${CPU_COUNT})

if(CMAKE_INSTALL_PREFIX_INITIALIZED_TO_DEFAULT)
    set(CMAKE_INSTALL_PREFIX "${CMAKE_CURRENT_BINARY_DIR}/install" CACHE PATH "Default install path" FORCE)
endif()

# 所有自编库都装进 build/prefix，而不是 MSYS2 的 clang64 根目录：
# CI 的 runner 每次都是全新的，系统前缀不会跟着构建缓存走，装在那里等于每次都丢，
# 缓存回来的 build 树会因为找不到 .pc / 头文件而 configure 失败。
set(MINGW_INSTALL_PREFIX "${CMAKE_CURRENT_BINARY_DIR}/prefix" CACHE STRING "Install prefix for all built libraries")
set(SINGLE_SOURCE_LOCATION "" CACHE STRING "Repository or tarball stored path")

option(ENABLE_CCACHE "Enable ccache" ON)
set(CCACHE_DIR "${CMAKE_CURRENT_BINARY_DIR}/ccache" CACHE STRING "Directory to keep ccached data")
if(ENABLE_CCACHE)
    find_program(CCACHE_EXECUTABLE ccache NO_CACHE)
    if(NOT CCACHE_EXECUTABLE)
        message(STATUS "ccache not found; building without ccache")
        set(ENABLE_CCACHE OFF)
    endif()
endif()

if(ENABLE_CCACHE)
    configure_file(${CMAKE_CURRENT_SOURCE_DIR}/ccache_conf.in ${CCACHE_DIR}/ccache.conf @ONLY)
    set(CC_CMD "ccache clang")
    set(CXX_CMD "ccache clang++")
    set(MESON_CC "'ccache', 'clang'")
    set(MESON_CXX "'ccache', 'clang++'")
else()
    set(CC_CMD "clang")
    set(CXX_CMD "clang++")
    set(MESON_CC "'clang'")
    set(MESON_CXX "'clang++'")
endif()

configure_file(${CMAKE_CURRENT_SOURCE_DIR}/toolchain.cmake.in ${CMAKE_CURRENT_BINARY_DIR}/toolchain.cmake @ONLY)
set(TOOLCHAIN_FILE ${CMAKE_CURRENT_BINARY_DIR}/toolchain.cmake)

configure_file(${CMAKE_CURRENT_SOURCE_DIR}/meson_native.ini.in ${CMAKE_CURRENT_BINARY_DIR}/meson_native.ini @ONLY)
set(MESON_NATIVE ${CMAKE_CURRENT_BINARY_DIR}/meson_native.ini)

configure_file(${CMAKE_CURRENT_SOURCE_DIR}/exec.in ${CMAKE_CURRENT_BINARY_DIR}/exec
               FILE_PERMISSIONS OWNER_READ OWNER_WRITE OWNER_EXECUTE GROUP_READ GROUP_EXECUTE WORLD_READ WORLD_EXECUTE @ONLY)
# On Windows a shebang script is not executable by cmd.exe ("inappropriate file
# type or format"), so every command goes through the MSYS2 bash explicitly.
find_program(BASH_EXECUTABLE bash NO_CACHE)
if(NOT BASH_EXECUTABLE)
    message(FATAL_ERROR "bash not found - run this configure step inside an MSYS2 clang64 shell")
endif()
set(EXEC ${BASH_EXECUTABLE} ${CMAKE_CURRENT_BINARY_DIR}/exec)
# 需要 shell 解释的重定向/管道/引号命令显式走 --sh，普通命令保持 argv 原样传递。
set(EXEC_SH ${EXEC} --sh)
set(MAKE ${EXEC} make -j${MAKEJOBS})

message(STATUS "MINGW_INSTALL_PREFIX dir: ${MINGW_INSTALL_PREFIX}")
message(STATUS "SINGLE_SOURCE_LOCATION dir: ${SINGLE_SOURCE_LOCATION}")
message(STATUS "Target architecture: ${TARGET_ARCH} (-march=${GCC_ARCH})")
message(STATUS "Ccache: ${ENABLE_CCACHE} (${CCACHE_DIR})")

add_subdirectory(packages)
