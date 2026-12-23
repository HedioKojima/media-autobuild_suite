set_property(DIRECTORY PROPERTY EP_STEP_TARGETS download)

# 所有 CMake 包共用的配置参数与日志开关（在 packages/*.cmake 里直接用 ${EP_CMAKE_ARGS} /
# ${EP_LOG_ARGS} 展开，避免每个包重复五行、也避免以后改公共参数漏改某个包）
set(EP_CMAKE_ARGS
    -G Ninja
    -DCMAKE_BUILD_TYPE=Release
    -DCMAKE_TOOLCHAIN_FILE=${TOOLCHAIN_FILE}
    -DCMAKE_INSTALL_PREFIX=${MINGW_INSTALL_PREFIX}
)
# CMake 包按需追加的 ThinLTO 参数。uchardet 的 cmake_minimum_required 只有 3.5，
# 需要 DEFAULT_CMP0069=NEW 才能让 CMake 实际插入 IPO 标志；shaderc 内含
# glslang/spirv-tools 且生成合并静态库，体量大，不启用。
set(EP_CMAKE_LTO_ARGS
    -DCMAKE_INTERPROCEDURAL_OPTIMIZATION=ON
    -DCMAKE_POLICY_DEFAULT_CMP0069=NEW
)
set(EP_LOG_ARGS LOG_DOWNLOAD 1 LOG_CONFIGURE 1 LOG_BUILD 1 LOG_INSTALL 1)

# 包清单：只保留本构建实际启用的包。
list(APPEND ep
    xz
    uchardet
    zlib
    zstd
    lcms2
    libiconv
    nvcodec-headers
    luajit
    fribidi
    freetype2
    harfbuzz
    libunibreak
    libass
    xxhash
    dav1d
    libarchive
    spirv-headers
    spirv-tools
    spirv-cross
    glslang
    vulkan-header
    shaderc
    fast_float
    libplacebo
    ffmpeg
    mpv
)

foreach(package IN LISTS ep)
    if(NOT "${SINGLE_SOURCE_LOCATION}" STREQUAL "")
        set(SOURCE_LOCATION "${SINGLE_SOURCE_LOCATION}/${package}")
    else()
        set(SOURCE_LOCATION "")
    endif()
    include(${CMAKE_CURRENT_SOURCE_DIR}/${package}.cmake)
endforeach()
unset(SOURCE_LOCATION)

list(LENGTH ep ep_length)
message(STATUS "Parsing ${ep_length} packages")

# 从 CMake 目标的 _EP_DEPENDS 属性导出机器可读依赖表，CI 不再用正则解析 .cmake 文本。
set(_deps_lines "")
foreach(package IN LISTS ep)
    get_property(_deps TARGET ${package} PROPERTY _EP_DEPENDS)
    foreach(_d IN LISTS _deps)
        if(_d IN_LIST ep)
            list(APPEND _deps_lines "${package} ${_d}")
        else()
            message(FATAL_ERROR "Package ${package} depends on unknown or disabled package: ${_d}")
        endif()
    endforeach()
endforeach()
list(SORT _deps_lines)
string(JOIN "\n" _deps_content ${_deps_lines})
file(WRITE "${CMAKE_BINARY_DIR}/package-deps.txt" "${_deps_content}\n")
message(STATUS "Exported package dependencies: ${CMAKE_BINARY_DIR}/package-deps.txt")

# 每个包的源码/构建目录与构建方式，供 scripts/package-fullclean.sh 使用。
file(WRITE "${CMAKE_BINARY_DIR}/package-layout.txt" "")
foreach(package IN LISTS ep)
    get_property(_src TARGET ${package} PROPERTY _EP_SOURCE_DIR)
    get_property(_bin TARGET ${package} PROPERTY _EP_BINARY_DIR)
    get_property(_git TARGET ${package} PROPERTY _EP_GIT_REPOSITORY)
    get_property(_bis TARGET ${package} PROPERTY _EP_BUILD_IN_SOURCE)
    if(_bis)
        set(_bis_flag 1)
    else()
        set(_bis_flag 0)
    endif()
    file(APPEND "${CMAKE_BINARY_DIR}/package-layout.txt"
        "${package}|${_src}|${_bin}|${_git}|${_bis_flag}\n")
endforeach()

# 源码更新与"按变更包定向重建"由 CI 的脚本完成；这里只保留下载和全量清理聚合目标。
list(TRANSFORM ep APPEND "-download" OUTPUT_VARIABLE download)
add_custom_target(download DEPENDS ${download})

add_custom_target(package-fullclean
    COMMAND ${EXEC} bash ${PROJECT_SOURCE_DIR}/scripts/package-fullclean.sh ${CMAKE_BINARY_DIR}
    COMMENT "Remove all stamp files and build dirs, reset in-source git trees"
    VERBATIM
)
