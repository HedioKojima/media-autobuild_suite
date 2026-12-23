ExternalProject_Add(freetype2
    GIT_SHALLOW TRUE
    GIT_REPOSITORY https://github.com/freetype/freetype.git
    SOURCE_DIR ${SOURCE_LOCATION}
    GIT_SUBMODULES ""
    UPDATE_COMMAND ""
    CONFIGURE_COMMAND ${EXEC} meson setup --reconfigure <BINARY_DIR> <SOURCE_DIR>
        --native-file=${MESON_NATIVE}
        -Db_lto=true
        -Db_lto_mode=thin
        -Dharfbuzz=disabled
        -Dtests=disabled
        -Dpng=disabled
        -Dbrotli=disabled
        -Dbzip2=disabled
        -Dzlib=disabled
    BUILD_COMMAND ${EXEC} ninja
    INSTALL_COMMAND ${EXEC} ninja install
    ${EP_LOG_ARGS}
)
