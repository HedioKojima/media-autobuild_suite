# LuaJIT 官方 src/Makefile 在 Windows 下明确说明：mixed 不支持，static 无法加载
# 运行期 C 模块（因为符号绑定到 lua51.dll），所以推荐 dynamic；这里按动态模式构建
# 并生成 lua51.dll + 导入库。CC/CFLAGS 会被 Makefile 内部赋值覆盖，必须走命令行；
# HOST_RM 显式设为 rm -f，避免 Windows 分支在 MSYS2 bash 下调用 del。
set(LUAJIT_MAKE_ARGS
    TARGET_SYS=Windows
    BUILDMODE=dynamic
    FILE_T=luajit.exe
    "CC=${CC_CMD}"
    "CFLAGS=-DUNICODE ${COMMON_OPT_FLAGS_STR}"
    "PREFIX=${MINGW_INSTALL_PREFIX}"
    "HOST_RM=rm -f"
)

ExternalProject_Add(luajit
    GIT_REPOSITORY https://github.com/LuaJIT/LuaJIT.git
    SOURCE_DIR ${SOURCE_LOCATION}
    GIT_TAG v2.1
    UPDATE_COMMAND ""
    CONFIGURE_COMMAND ""
    # clean 保证从 static 切到 dynamic 时不会复用缺少 LUA_BUILD_AS_DLL 的旧 .o。
    BUILD_COMMAND ${MAKE} -C <SOURCE_DIR>/src ${LUAJIT_MAKE_ARGS} clean
            COMMAND ${MAKE} -C <SOURCE_DIR>/src ${LUAJIT_MAKE_ARGS} amalg
    INSTALL_COMMAND ${MAKE} ${LUAJIT_MAKE_ARGS} install
            # 删除旧 static 构建可能留在 prefix 里的 libluajit-5.1.a，避免被 -static 误链。
            COMMAND ${CMAKE_COMMAND} -E rm -f ${MINGW_INSTALL_PREFIX}/lib/libluajit-5.1.a
            COMMAND ${CMAKE_COMMAND} -E copy_if_different <SOURCE_DIR>/src/lua51.dll ${MINGW_INSTALL_PREFIX}/bin/lua51.dll
            COMMAND ${CMAKE_COMMAND} -E copy_if_different <SOURCE_DIR>/src/libluajit-5.1.dll.a ${MINGW_INSTALL_PREFIX}/lib/libluajit-5.1.dll.a
            # MPV 链接带 -static；同时装一份 .a 名称的导入库，确保 -lluajit-5.1 能选中它。
            COMMAND ${CMAKE_COMMAND} -E copy_if_different <SOURCE_DIR>/src/libluajit-5.1.dll.a ${MINGW_INSTALL_PREFIX}/lib/libluajit-5.1.a
            COMMAND ${EXEC} sed -i "s|^Libs.private:.*|Libs.private: -lm|" ${MINGW_INSTALL_PREFIX}/lib/pkgconfig/luajit.pc
    BUILD_IN_SOURCE 1
    ${EP_LOG_ARGS}
)
