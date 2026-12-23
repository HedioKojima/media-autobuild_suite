ExternalProject_Add(zstd
    GIT_REPOSITORY https://github.com/facebook/zstd.git
    SOURCE_DIR ${SOURCE_LOCATION}
    GIT_SHALLOW TRUE
    UPDATE_COMMAND ""
    GIT_TAG dev
    CONFIGURE_COMMAND ${EXEC} meson setup --reconfigure <BINARY_DIR> <SOURCE_DIR>/build/meson
        --native-file=${MESON_NATIVE}
        -Db_lto=true
        -Db_lto_mode=thin
        -Dbin_contrib=false
        -Dbin_programs=false
        -Dbin_tests=false
        -Ddebug_level=0
        -Dlegacy_level=0
        -Dlz4=disabled
        -Dlzma=disabled
        -Dzlib=disabled
        -Dmulti_thread=disabled
    BUILD_COMMAND ${EXEC} ninja
    INSTALL_COMMAND ${EXEC} ninja install
    ${EP_LOG_ARGS}
)
