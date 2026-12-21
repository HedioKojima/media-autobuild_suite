set_property(DIRECTORY PROPERTY EP_STEP_TARGETS download)

# 所有 CMake 包共用的配置参数与日志开关（在 packages/*.cmake 里直接用 ${EP_CMAKE_ARGS} /
# ${EP_LOG_ARGS} 展开，避免每个包重复五行、也避免以后改公共参数漏改某个包）
set(EP_CMAKE_ARGS
    -G Ninja
    -DCMAKE_BUILD_TYPE=Release
    -DCMAKE_TOOLCHAIN_FILE=${TOOLCHAIN_FILE}
    -DCMAKE_INSTALL_PREFIX=${MINGW_INSTALL_PREFIX}
)
if(CMAKE_VERSION VERSION_GREATER_EQUAL "4.0")
    # CMake 4 移除了对 <3.5 的兼容；给尚未更新 minimum required 的上游兜底
    list(APPEND EP_CMAKE_ARGS -DCMAKE_POLICY_VERSION_MINIMUM=3.5)
endif()
set(EP_LOG_ARGS LOG_DOWNLOAD 1 LOG_CONFIGURE 1 LOG_BUILD 1 LOG_INSTALL 1)

# curl / openssl / nghttp2 / nghttp3 / ngtcp2 / c-ares / libpsl / brotli 的包定义保留在
# packages/ 下（未启用，未在本流水线验证）：这个构建不需要 HTTP(S) 客户端，以后要用时
# 把需要的包（含 brotli）加进下面的列表并在 CI 中重新验证。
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
    endif()
    include(${CMAKE_CURRENT_SOURCE_DIR}/${package}.cmake)
    set(SOURCE_LOCATION "")
endforeach()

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
string(REPLACE ";" "\n" _deps_content "${_deps_lines}")
file(WRITE "${CMAKE_BINARY_DIR}/package-deps.txt" "${_deps_content}\n")
message(STATUS "Exported package dependencies: ${CMAKE_BINARY_DIR}/package-deps.txt")

# 只有下载/清理这类手动目标需要聚合；源码更新与"按变更包定向重建"由 CI 的
# Update sources / Build mpv 步骤完成（本地可以 git -C src_packages/<pkg> fetch --depth 1
# && git reset --hard FETCH_HEAD，再手动删掉对应 stamp）。
list(TRANSFORM ep APPEND "-download" OUTPUT_VARIABLE download)
list(TRANSFORM ep APPEND "-fullclean" OUTPUT_VARIABLE fullclean)

add_custom_target(download
    COMMAND ${CMAKE_COMMAND} --build ${CMAKE_BINARY_DIR} --target ${download}
)

add_custom_target(package-fullclean
    COMMAND ${CMAKE_COMMAND} --build ${CMAKE_BINARY_DIR} --target ${fullclean}
    COMMENT "Remove all stamp files, reset git HEAD"
)
