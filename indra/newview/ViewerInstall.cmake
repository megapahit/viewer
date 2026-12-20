if (DARWIN)

    install(FILES
        ${CMAKE_CURRENT_BINARY_DIR}/InfoPlist.strings
        ${CMAKE_CURRENT_SOURCE_DIR}/English.lproj/language.txt
        DESTINATION English.lproj
        )

    install(DIRECTORY
        German.lproj
        Japanese.lproj
        Korean.lproj
        app_settings
        character
        cursors_mac
        da.lproj
        es.lproj
        fonts
        fr.lproj
        uk.lproj
        hu.lproj
        it.lproj
        nl.lproj
        pl.lproj
        pt.lproj
        ru.lproj
        skins
        tr.lproj
        zh-Hans.lproj
        DESTINATION .
        )

    install(FILES
        ${CMAKE_CURRENT_BINARY_DIR}/SecondLife.nib
        ${AUTOBUILD_INSTALL_DIR}/ca-bundle.crt
        cube.dae
        featuretable_mac.txt
        DESTINATION .
        )

    if (PACKAGE)
        install(PROGRAMS ${VIEWER_APP_EXE} DESTINATION ../MacOS)
        install(
          FILES ${CMAKE_CURRENT_SOURCE_DIR}/installers/darwin/release-dmg/_VolumeIcon.icns
          DESTINATION ../../..
          RENAME .VolumeIcon.icns
        )
    endif ()

    install(FILES
        secondlife.icns
        RENAME ${VIEWER_CHANNEL}.icns
        DESTINATION .
        )

    install(FILES
        licenses-mac.txt
        RENAME licenses.txt
        DESTINATION .
        )

    install(FILES
        ${SCRIPTS_DIR}/messages/message_template.msg
        ${CMAKE_CURRENT_BINARY_DIR}/contributors.txt
        DESTINATION app_settings
        )

    install(DIRECTORY
        ${AUTOBUILD_INSTALL_DIR}/dictionaries
        DESTINATION app_settings
        )

    if (NDOF)
        install(FILES
            "${ARCH_PREBUILT_DIRS_RELEASE}/libndofdev.dylib"
            DESTINATION .
            )
    endif ()

    if (PACKAGE)
        configure_file(
            ${CMAKE_CURRENT_SOURCE_DIR}/FixPackage.cmake.in
            ${CMAKE_CURRENT_BINARY_DIR}/FixBundle.cmake
            )
        if (CMAKE_OSX_ARCHITECTURES MATCHES x86_64)
            configure_file(
                ${CMAKE_CURRENT_SOURCE_DIR}/SignPackageMmxSse2.cmake.in
                ${CMAKE_CURRENT_BINARY_DIR}/SignBundleMmxSse2.cmake
                )
        endif ()
        configure_file(
            ${CMAKE_CURRENT_SOURCE_DIR}/SignPackage.cmake.in
            ${CMAKE_CURRENT_BINARY_DIR}/SignBundle.cmake
            )
    else ()
        configure_file(
            ${CMAKE_CURRENT_SOURCE_DIR}/FixBundle.cmake.in
            ${CMAKE_CURRENT_BINARY_DIR}/FixBundle.cmake
            )
        if (CMAKE_OSX_ARCHITECTURES MATCHES x86_64)
            configure_file(
                ${CMAKE_CURRENT_SOURCE_DIR}/SignBundleMmxSse2.cmake.in
                ${CMAKE_CURRENT_BINARY_DIR}/SignBundleMmxSse2.cmake
                )
        endif ()
        configure_file(
            ${CMAKE_CURRENT_SOURCE_DIR}/SignBundle.cmake.in
            ${CMAKE_CURRENT_BINARY_DIR}/SignBundle.cmake
            )
    endif ()
    install(SCRIPT ${CMAKE_CURRENT_BINARY_DIR}/FixBundle.cmake)
    if (CMAKE_OSX_ARCHITECTURES MATCHES x86_64)
        install(SCRIPT ${CMAKE_CURRENT_BINARY_DIR}/SignBundleMmxSse2.cmake)
    endif ()
    install(SCRIPT ${CMAKE_CURRENT_BINARY_DIR}/SignBundle.cmake)

elseif (WINDOWS)

    install(DIRECTORY
        app_settings
        character
        fonts
        skins
        DESTINATION .
        )

    install(FILES
        ${AUTOBUILD_INSTALL_DIR}/ca-bundle.crt
        cube.dae
        featuretable.txt
        DESTINATION .
        )

    install(FILES
        licenses-win32.txt
        RENAME licenses.txt
        DESTINATION .
        )

    install(FILES
        ${SCRIPTS_DIR}/messages/message_template.msg
        ${CMAKE_CURRENT_BINARY_DIR}/contributors.txt
        DESTINATION app_settings
        )

    install(DIRECTORY
        ${AUTOBUILD_INSTALL_DIR}/dictionaries
        DESTINATION app_settings
        )

    if ($ENV{MSYSTEM_CARCH} MATCHES aarch64)
        install(
            PROGRAMS
                ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/libcrypto-3-arm64.dll
                ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/libssl-3-arm64.dll
                ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/libcurl.dll
            DESTINATION .
            )
        set(BOOST_PLATFORM a${ADDRESS_SIZE})
    else ()
        set(BOOST_PLATFORM x${ADDRESS_SIZE})
    endif ()

    # Detect the actual Boost DLL suffix from vcpkg-installed binaries.
    file(GLOB _boost_context_dlls "${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/boost_context-*.dll")
    if (_boost_context_dlls)
        list(GET _boost_context_dlls 0 _boost_context_dll)
        get_filename_component(_boost_context_dll_name "${_boost_context_dll}" NAME_WE)
        string(REPLACE "boost_context" "" BOOST_DLL_SFX "${_boost_context_dll_name}")
    else ()
        set(BOOST_DLL_SFX -vc145-mt-${BOOST_PLATFORM}-1_92)
        message(WARNING "Could not detect Boost DLL suffix via glob; using fallback '${BOOST_DLL_SFX}'.")
    endif ()

    install(
        PROGRAMS
            ${CMAKE_CURRENT_BINARY_DIR}/${CMAKE_BUILD_TYPE}/${VIEWER_BINARY_NAME}.exe
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/OpenAL32.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/alut.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/boost_context${BOOST_DLL_SFX}.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/boost_fiber${BOOST_DLL_SFX}.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/boost_filesystem${BOOST_DLL_SFX}.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/boost_json${BOOST_DLL_SFX}.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/boost_process${BOOST_DLL_SFX}.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/boost_program_options${BOOST_DLL_SFX}.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/boost_thread${BOOST_DLL_SFX}.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/boost_url${BOOST_DLL_SFX}.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/brotlicommon.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/brotlidec.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/bz2.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/fmt.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/freetype.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/hunspell-1.7-0.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/iconv-2.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/jpeg62.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/libapr-1.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/libaprutil-1.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/libexpat.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/libpng16.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/libxml2.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/meshoptimizer.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/libminizip.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/nghttp2.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/ogg.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/openjp2.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/SDL3.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/vorbis.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/vorbisenc.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/vorbisfile.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/libz.dll
        DESTINATION .
        )

    if (USE_DISCORD)
        install(
            PROGRAMS ${LIBS_PREBUILT_DIR}/bin/release/discord_partner_sdk.dll
            DESTINATION .
            )
    endif ()

    install(
        PROGRAMS
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/boost_context${BOOST_DLL_SFX}.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/boost_fiber${BOOST_DLL_SFX}.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/libapr-1.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/libaprutil-1.dll
            ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/bin/libexpat.dll
        DESTINATION llplugin
        )

else (DARWIN)

install(PROGRAMS ${CMAKE_CURRENT_BINARY_DIR}/${VIEWER_BINARY_NAME}
        DESTINATION bin
        )

if (LINUX)
        if (${LINUX_DISTRO} MATCHES freedesktop)
                set(_LIB lib)
        elseif (${LINUX_DISTRO} MATCHES debian OR (${LINUX_DISTRO} MATCHES ubuntu))
                set(_LIB lib/${ARCH}-linux-gnu/${VIEWER_BINARY_NAME})
        elseif (${LINUX_DISTRO} MATCHES fedora OR (${LINUX_DISTRO} MATCHES opensuse-tumbleweed) OR (${LINUX_DISTRO} MATCHES gentoo))
                set(_LIB lib${ADDRESS_SIZE}/${VIEWER_BINARY_NAME})
        else ()
                set(_LIB lib/${VIEWER_BINARY_NAME})
        endif ()
        if (USE_DISCORD)
            install(
                FILES ${ARCH_PREBUILT_DIRS_RELEASE}/libdiscord_partner_sdk.so
                DESTINATION ${_LIB}
                )
        endif ()
        if (USE_OPENAL AND (${LINUX_DISTRO} MATCHES freedesktop) AND CMAKE_SYSTEM_PROCESSOR MATCHES x86-64)
            install(
                FILES
                  ${ARCH_PREBUILT_DIRS_RELEASE}/libalut.so
                  ${ARCH_PREBUILT_DIRS_RELEASE}/libalut.so.0
                  ${ARCH_PREBUILT_DIRS_RELEASE}/libalut.so.0.0.0
                DESTINATION ${_LIB}
                )
        endif ()
        if (USE_FMODSTUDIO)
            install(
                FILES
                  ${ARCH_PREBUILT_DIRS_RELEASE}/libfmod.so
                  ${ARCH_PREBUILT_DIRS_RELEASE}/libfmod.so.13
                  ${ARCH_PREBUILT_DIRS_RELEASE}/libfmod.so.13.35
                DESTINATION ${_LIB}
                )
        endif ()
        if (${LINUX_DISTRO} MATCHES debian)
            install(
                FILES
                  ${ARCH_PREBUILT_DIRS_RELEASE}/libSDL3.so
                  ${ARCH_PREBUILT_DIRS_RELEASE}/libSDL3.so.0
                  ${ARCH_PREBUILT_DIRS_RELEASE}/libSDL3.so.0.2.24
                DESTINATION ${_LIB}
                )
        endif ()
endif (LINUX)

install(DIRECTORY skins app_settings fonts
        DESTINATION share/${VIEWER_BINARY_NAME}
        PATTERN ".svn" EXCLUDE
        )

if (${LINUX_DISTRO} MATCHES freedesktop)
    file(
        COPY ${CMAKE_CURRENT_SOURCE_DIR}/icons/hicolor
        DESTINATION ${CMAKE_CURRENT_BINARY_DIR}
        )
    file(RENAME
        ${CMAKE_CURRENT_BINARY_DIR}/hicolor/48x48/apps/${VIEWER_BINARY_NAME}.png
        ${CMAKE_CURRENT_BINARY_DIR}/hicolor/48x48/apps/net.${VIEWER_BINARY_NAME}.Viewer.png
        )
    file(RENAME
        ${CMAKE_CURRENT_BINARY_DIR}/hicolor/64x64/apps/${VIEWER_BINARY_NAME}.png
        ${CMAKE_CURRENT_BINARY_DIR}/hicolor/64x64/apps/net.${VIEWER_BINARY_NAME}.Viewer.png
        )
    file(RENAME
        ${CMAKE_CURRENT_BINARY_DIR}/hicolor/96x96/apps/${VIEWER_BINARY_NAME}.png
        ${CMAKE_CURRENT_BINARY_DIR}/hicolor/96x96/apps/net.${VIEWER_BINARY_NAME}.Viewer.png
        )
    file(RENAME
        ${CMAKE_CURRENT_BINARY_DIR}/hicolor/128x128/apps/${VIEWER_BINARY_NAME}.png
        ${CMAKE_CURRENT_BINARY_DIR}/hicolor/128x128/apps/net.${VIEWER_BINARY_NAME}.Viewer.png
        )
    file(RENAME
        ${CMAKE_CURRENT_BINARY_DIR}/hicolor/256x256/apps/${VIEWER_BINARY_NAME}.png
        ${CMAKE_CURRENT_BINARY_DIR}/hicolor/256x256/apps/net.${VIEWER_BINARY_NAME}.Viewer.png
        )
    file(RENAME
        ${CMAKE_CURRENT_BINARY_DIR}/hicolor/512x512/apps/${VIEWER_BINARY_NAME}.png
        ${CMAKE_CURRENT_BINARY_DIR}/hicolor/512x512/apps/net.${VIEWER_BINARY_NAME}.Viewer.png
        )
    install(DIRECTORY ${CMAKE_CURRENT_BINARY_DIR}/hicolor
            DESTINATION share/icons
            )
else ()
install(DIRECTORY icons/hicolor
        DESTINATION share/icons
        )
endif ()

find_file(IS_ARTWORK_PRESENT NAMES have_artwork_bundle.marker
          PATHS ${VIEWER_DIR}/newview/res)

if (IS_ARTWORK_PRESENT)
  install(DIRECTORY res res-sdl character
          DESTINATION share/${VIEWER_BINARY_NAME}
          PATTERN ".svn" EXCLUDE
          )
else (IS_ARTWORK_PRESENT)
  message(STATUS "WARNING: Artwork is not present, and will not be installed")
endif (IS_ARTWORK_PRESENT)

    install(FILES
        ${AUTOBUILD_INSTALL_DIR}/ca-bundle.crt
        featuretable_linux.txt
        #featuretable_solaris.txt
        DESTINATION share/${VIEWER_BINARY_NAME}
        )

    install(FILES
        licenses-linux.txt
        RENAME licenses.txt
        DESTINATION share/${VIEWER_BINARY_NAME}
        )

install(FILES ${SCRIPTS_DIR}/messages/message_template.msg
        ${CMAKE_CURRENT_BINARY_DIR}/contributors.txt
        DESTINATION share/${VIEWER_BINARY_NAME}/app_settings
        )

    install(DIRECTORY
        ${AUTOBUILD_INSTALL_DIR}/dictionaries
        DESTINATION share/${VIEWER_BINARY_NAME}/app_settings
        )

if (${LINUX_DISTRO} MATCHES freedesktop)
    file(COPY_FILE
        ${CMAKE_CURRENT_SOURCE_DIR}/linux_tools/${VIEWER_BINARY_NAME}.desktop
        ${CMAKE_CURRENT_BINARY_DIR}/net.${VIEWER_BINARY_NAME}.Viewer.desktop
        )
    execute_process(
        COMMAND sed -i "s/Icon=megapahit/Icon=net.megapahit.Viewer/" net.${VIEWER_BINARY_NAME}.Viewer.desktop
        WORKING_DIRECTORY ${CMAKE_CURRENT_BINARY_DIR}
    )
    install(FILES ${CMAKE_CURRENT_BINARY_DIR}/net.${VIEWER_BINARY_NAME}.Viewer.desktop
        DESTINATION share/applications
        )
    string(TIMESTAMP TODAY_DATE "%Y-%m-%d" UTC)
    configure_file(
        ${CMAKE_CURRENT_SOURCE_DIR}/net.megapahit.Viewer.metainfo.xml.in
        ${CMAKE_CURRENT_BINARY_DIR}/net.megapahit.Viewer.metainfo.xml
        )
    install(
        FILES ${CMAKE_CURRENT_BINARY_DIR}/net.megapahit.Viewer.metainfo.xml
        DESTINATION share/metainfo
        )
else ()
    install(FILES linux_tools/${VIEWER_BINARY_NAME}.desktop
        DESTINATION share/applications
        )
endif ()

endif (DARWIN)
