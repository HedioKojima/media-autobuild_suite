ExternalProject_Add(fribidi
    GIT_REPOSITORY https://github.com/fribidi/fribidi.git
    SOURCE_DIR ${SOURCE_LOCATION}
    GIT_SHALLOW TRUE
    UPDATE_COMMAND ""
    CONFIGURE_COMMAND ${EXEC} meson setup --reconfigure <BINARY_DIR> <SOURCE_DIR>
        --native-file=${MESON_NATIVE}
        -Db_lto=true
        -Db_lto_mode=thin
        -Dcpp_args=-DFRIBIDI_LIB_STATIC
        -Ddocs=false
        -Dbin=false
        -Dtests=false
        -Ddeprecated=false
    BUILD_COMMAND ${EXEC} ninja
    INSTALL_COMMAND ${EXEC} ninja install
    ${EP_LOG_ARGS}
)
