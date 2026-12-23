ExternalProject_Add(lcms2
    GIT_SHALLOW TRUE
    GIT_REPOSITORY https://github.com/mm2/Little-CMS.git
    SOURCE_DIR ${SOURCE_LOCATION}
    UPDATE_COMMAND ""
    CONFIGURE_COMMAND ${EXEC} meson setup --reconfigure <BINARY_DIR> <SOURCE_DIR>
        --native-file=${MESON_NATIVE}
        -Db_lto=true
        -Db_lto_mode=thin
        -Dtests=disabled
        -Djpeg=disabled
        -Dtiff=disabled
    BUILD_COMMAND ${EXEC} ninja
    INSTALL_COMMAND ${EXEC} ninja install
    ${EP_LOG_ARGS}
)
