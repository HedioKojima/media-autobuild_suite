ExternalProject_Add(mpv
    DEPENDS
        #curl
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
    CONFIGURE_COMMAND ${EXEC} meson setup <BINARY_DIR> <SOURCE_DIR>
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
    BUILD_COMMAND ${EXEC} ninja
    INSTALL_COMMAND ""
    ${EP_LOG_ARGS}
)

ExternalProject_Add_Step(mpv copy-binary
    DEPENDEES build
    COMMAND ${CMAKE_COMMAND} -E copy <BINARY_DIR>/mpv.exe ${CMAKE_BINARY_DIR}/mpv/mpv.exe
    COMMENT "Copying mpv binaries"
)

force_meson_configure(mpv)
cleanup(mpv)
