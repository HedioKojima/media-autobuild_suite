# autotools note (Windows): configure must be started as "./configure" from
# inside the source tree. With an absolute Windows path ($0 = D:/...) autoconf's
# auxiliary-file lookup breaks on the drive letter and aborts with
# "cannot find required auxiliary files: config.rpath ltmain.sh ...".
ExternalProject_Add(libiconv
    URL https://www.mirrorservice.org/sites/ftp.gnu.org/gnu/libiconv/libiconv-1.19.1.tar.gz
    URL_HASH SHA256=9a06844846d664d7122161700c10a64480d7c7bcead3091925a785b38c91edab
    DOWNLOAD_DIR ${SOURCE_LOCATION}
    # autotools 包在 exec.in 里拿到公共 CFLAGS；libiconv 单独追加 ThinLTO，
    # 并把带 LTO 的 CFLAGS/LDFLAGS 通过 configure 写进 Makefile。
    CONFIGURE_COMMAND ${EXEC} env
        "CFLAGS=${COMMON_OPT_FLAGS_STR} -flto=thin"
        "LDFLAGS=-fuse-ld=lld -flto=thin"
        ./configure
        --build=${TARGET_ARCH}
        --prefix=${MINGW_INSTALL_PREFIX}
        --disable-nls
        --disable-shared
        --enable-extra-encodings
    BUILD_COMMAND ${MAKE}
    INSTALL_COMMAND ${MAKE} install
    BUILD_IN_SOURCE 1
    ${EP_LOG_ARGS}
)
