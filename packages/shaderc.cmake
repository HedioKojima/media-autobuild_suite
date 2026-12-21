get_property(src_glslang TARGET glslang PROPERTY _EP_SOURCE_DIR)
get_property(src_spirv-headers TARGET spirv-headers PROPERTY _EP_SOURCE_DIR)
get_property(src_spirv-tools TARGET spirv-tools PROPERTY _EP_SOURCE_DIR)
ExternalProject_Add(shaderc
    DEPENDS
        glslang
        spirv-headers
        spirv-tools
    GIT_SHALLOW TRUE
    GIT_REPOSITORY https://github.com/google/shaderc.git
    SOURCE_DIR ${SOURCE_LOCATION}
    GIT_TAG main
    UPDATE_COMMAND ""
    CONFIGURE_COMMAND ""
              COMMAND ${CMAKE_COMMAND} -E rm -rf <SOURCE_DIR>/third_party/glslang
              COMMAND ${CMAKE_COMMAND} -E rm -rf <SOURCE_DIR>/third_party/spirv-headers
              COMMAND ${CMAKE_COMMAND} -E rm -rf <SOURCE_DIR>/third_party/spirv-tools
              COMMAND ${CMAKE_COMMAND} -E copy_directory ${src_glslang} <SOURCE_DIR>/third_party/glslang
              COMMAND ${CMAKE_COMMAND} -E copy_directory ${src_spirv-headers} <SOURCE_DIR>/third_party/spirv-headers
              COMMAND ${CMAKE_COMMAND} -E copy_directory ${src_spirv-tools} <SOURCE_DIR>/third_party/spirv-tools
              COMMAND ${CMAKE_COMMAND} -E rm -rf <SOURCE_DIR>/third_party/glslang/.git
              COMMAND ${CMAKE_COMMAND} -E rm -rf <SOURCE_DIR>/third_party/spirv-headers/.git
              COMMAND ${CMAKE_COMMAND} -E rm -rf <SOURCE_DIR>/third_party/spirv-tools/.git
              COMMAND ${EXEC} cmake -B <BINARY_DIR> -S <SOURCE_DIR>
                  ${EP_CMAKE_ARGS}
                  -DBUILD_SHARED_LIBS=OFF
                  -DSHADERC_SKIP_TESTS=ON
                  -DSHADERC_SKIP_INSTALL=ON
                  -DSHADERC_SKIP_EXAMPLES=ON
                  -DSHADERC_SKIP_EXECUTABLES=ON
                  -DSHADERC_SKIP_COPYRIGHT_CHECK=ON
                  -DSPIRV_SKIP_EXECUTABLES=ON
                  -DSPIRV_SKIP_TESTS=ON
                  -DENABLE_SPIRV_TOOLS_INSTALL=ON
                  -DENABLE_GLSLANG_BINARIES=OFF
                  -DSPIRV_TOOLS_BUILD_STATIC=ON
                  -DDISABLE_RTTI=ON
                  -DDISABLE_EXCEPTIONS=ON
                  -DENABLE_HLSL=OFF
                  -DSHADERC_ENABLE_HLSL=OFF
                  -DSHADERC_ENABLE_WERROR_COMPILE=OFF
                  -DSPIRV_TOOLS_LIBRARY_TYPE=STATIC
                  -DSPIRV_WERROR=OFF
    BUILD_COMMAND ${EXEC} ninja shaderc_combined shaderc_combined-pkg-config
    INSTALL_COMMAND ${CMAKE_COMMAND} -E make_directory
              ${MINGW_INSTALL_PREFIX}/include
              ${MINGW_INSTALL_PREFIX}/lib
              ${MINGW_INSTALL_PREFIX}/lib/pkgconfig
          COMMAND ${CMAKE_COMMAND} -E copy_directory <SOURCE_DIR>/libshaderc/include/shaderc ${MINGW_INSTALL_PREFIX}/include/shaderc
          COMMAND ${CMAKE_COMMAND} -E copy <BINARY_DIR>/libshaderc/libshaderc_combined.a ${MINGW_INSTALL_PREFIX}/lib/libshaderc_combined.a
          COMMAND ${CMAKE_COMMAND} -E copy <BINARY_DIR>/shaderc_combined.pc ${MINGW_INSTALL_PREFIX}/lib/pkgconfig/shaderc.pc
    ${EP_LOG_ARGS}
)

cleanup(shaderc)
