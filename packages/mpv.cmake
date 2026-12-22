ExternalProject_Add(mpv
    DEPENDS
        ffmpeg
        lcms2
        libarchive
        libass
        libiconv
        luajit
        uchardet
        shaderc
        libplacebo
        spirv-cross
        zlib
    GIT_SHALLOW TRUE
    GIT_REPOSITORY https://github.com/mpv-player/mpv.git
    SOURCE_DIR ${SOURCE_LOCATION}
    UPDATE_COMMAND ""
    CONFIGURE_COMMAND ${EXEC} meson setup --reconfigure <BINARY_DIR> <SOURCE_DIR>
        --native-file=${MESON_NATIVE}
        -Db_ndebug=true
        -Db_lto=true
        -Db_lto_mode=thin
        -Dlibmpv=false
        -Dpdf-build=disabled
        -Dmanpage-build=disabled
        -Dlua=luajit
        -Dlcms2=enabled
        -Diconv=enabled
        -Dzlib=enabled
        -Dshaderc=enabled
        -Dspirv-cross=enabled
        -Dgl=disabled
        -Ddirect3d=disabled
        -Dcplugins=disabled
        -Dd3d9-hwaccel=disabled
        -Dwin32-subsystem=console
        -Dwin32-threads=enabled
    # 先删掉旧的 mpv.exe，确保包增量重建时 Ninja 一定会重新链接（外部静态库
    # 的 mtime 变化不一定被 Meson 的 link 规则追踪）。
    BUILD_COMMAND ${CMAKE_COMMAND} -E rm -f <BINARY_DIR>/mpv.exe
            COMMAND ${EXEC} ninja
    INSTALL_COMMAND ""
    ${EP_LOG_ARGS}
)

ExternalProject_Add_Step(mpv copy-binary
    DEPENDEES build
    COMMAND ${CMAKE_COMMAND} -E copy <BINARY_DIR>/mpv.exe ${CMAKE_BINARY_DIR}/mpv/mpv.exe
    COMMAND ${CMAKE_COMMAND} -E copy_if_different ${MINGW_INSTALL_PREFIX}/bin/lua51.dll ${CMAKE_BINARY_DIR}/mpv/lua51.dll
    COMMENT "Copying mpv binaries"
)
