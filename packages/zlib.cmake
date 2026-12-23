ExternalProject_Add(zlib
    GIT_REPOSITORY https://github.com/zlib-ng/zlib-ng.git
    SOURCE_DIR ${SOURCE_LOCATION}
    GIT_SHALLOW TRUE
    UPDATE_COMMAND ""
    GIT_TAG develop
    CONFIGURE_COMMAND ${EXEC} cmake -B <BINARY_DIR> -S <SOURCE_DIR>
        ${EP_CMAKE_ARGS}
        # zlib-ng 在 WITH_NATIVE_INSTRUCTIONS=OFF 时会强制关闭 IPO/LTO，
        # 这里不传 EP_CMAKE_LTO_ARGS，避免无意义的配置。
        -DINSTALL_PKGCONFIG_DIR=${MINGW_INSTALL_PREFIX}/lib/pkgconfig
        -DBUILD_SHARED_LIBS=OFF
        -DBUILD_TESTING=OFF
        -DSKIP_INSTALL_LIBRARIES=OFF
        -DZLIB_COMPAT=ON
    BUILD_COMMAND ${EXEC} ninja
    INSTALL_COMMAND ${EXEC} ninja install
    ${EP_LOG_ARGS}
)
