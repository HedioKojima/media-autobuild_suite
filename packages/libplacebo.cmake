get_property(src_vulkan-header TARGET vulkan-header PROPERTY _EP_SOURCE_DIR)
get_property(src_fast_float TARGET fast_float PROPERTY _EP_SOURCE_DIR)
ExternalProject_Add(libplacebo
    DEPENDS
        vulkan-header
        shaderc
        spirv-cross
        lcms2
        fast_float
        xxhash
    GIT_SHALLOW TRUE
    GIT_REPOSITORY https://github.com/haasn/libplacebo.git
    SOURCE_DIR ${SOURCE_LOCATION}
    GIT_SUBMODULES ""
    UPDATE_COMMAND ""
    CONFIGURE_COMMAND ""
              COMMAND ${CMAKE_COMMAND} -E rm -rf <SOURCE_DIR>/3rdparty/Vulkan-Headers
              COMMAND ${CMAKE_COMMAND} -E rm -rf <SOURCE_DIR>/3rdparty/fast_float
              COMMAND ${CMAKE_COMMAND} -E copy_directory ${src_vulkan-header} <SOURCE_DIR>/3rdparty/Vulkan-Headers
              COMMAND ${CMAKE_COMMAND} -E copy_directory ${src_fast_float} <SOURCE_DIR>/3rdparty/fast_float
              COMMAND ${EXEC} meson setup --reconfigure <BINARY_DIR> <SOURCE_DIR>
                  --native-file=${MESON_NATIVE}
                  -Db_lto=true
                  -Db_lto_mode=thin
                  -Ddemos=false
                  -Dopengl=disabled
                  -Dvulkan=disabled
                  -Dd3d11=enabled
                  -Dshaderc=enabled
                  -Dlcms=enabled
                  -Dxxhash=enabled
    BUILD_COMMAND ${EXEC} ninja
    INSTALL_COMMAND ${EXEC} ninja install
    ${EP_LOG_ARGS}
)
