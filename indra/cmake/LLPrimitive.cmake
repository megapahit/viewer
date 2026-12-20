# -*- cmake -*-

# these should be moved to their own cmake file
include(Prebuilt)
include(Linking)
include(Boost)

include_guard()

add_library( ll::minizip-ng INTERFACE IMPORTED )
add_library( ll::libxml INTERFACE IMPORTED )
add_library( ll::colladadom INTERFACE IMPORTED )

# ND, needs fixup in collada conan pkg
if( USE_CONAN )
  target_include_directories( ll::colladadom SYSTEM INTERFACE
    "${CONAN_INCLUDE_DIRS_COLLADADOM}/collada-dom/"
    "${CONAN_INCLUDE_DIRS_COLLADADOM}/collada-dom/1.4/" )
endif()

#use_system_binary( colladadom )

#use_prebuilt_binary(colladadom)
if (${LINUX_DISTRO} MATCHES freedesktop)
    if (CMAKE_SYSTEM_PROCESSOR MATCHES x86_64)
use_prebuilt_binary(minizip-ng) # needed for colladadom
#use_prebuilt_binary(libxml2)
    elseif (${PREBUILD_TRACKING_DIR}/sentinel_installed IS_NEWER_THAN ${PREBUILD_TRACKING_DIR}/minizip-ng_installed OR NOT ${minizip-ng_installed} EQUAL 0)
      if (NOT EXISTS ${CMAKE_BINARY_DIR}/minizip-ng-4.2.2.tar.gz)
        file(DOWNLOAD
          https://github.com/zlib-ng/minizip-ng/archive/refs/tags/4.2.2.tar.gz
          ${CMAKE_BINARY_DIR}/minizip-ng-4.2.2.tar.gz
          )
      endif ()
      file(ARCHIVE_EXTRACT
        INPUT ${CMAKE_BINARY_DIR}/minizip-ng-4.2.2.tar.gz
        DESTINATION ${CMAKE_BINARY_DIR}
        )
      try_compile(MINIZIPNG_RESULT
        PROJECT minizip-ng
        SOURCE_DIR ${CMAKE_BINARY_DIR}/minizip-ng-4.2.2
        BINARY_DIR ${CMAKE_BINARY_DIR}/minizip-ng-4.2.2
        CMAKE_FLAGS
          -DCMAKE_BUILD_TYPE:STRING=${CMAKE_BUILD_TYPE}
          -DCMAKE_INSTALL_PREFIX:PATH=${LIBS_PREBUILT_DIR}
          -DCMAKE_INSTALL_LIBDIR:PATH=${ARCH_PREBUILT_DIRS_RELEASE}
          -DMZ_BZIP2:BOOL=OFF
          -DMZ_LZMA:BOOL=OFF
          -DMZ_PPMD:BOOL=OFF
          -DMZ_OPENSSL:BOOL=OFF
        OUTPUT_VARIABLE minizip-ng_installed
        )
      if (${MINIZIPNG_RESULT})
          execute_process(
            COMMAND ${CMAKE_MAKE_PROGRAM} install
            WORKING_DIRECTORY ${CMAKE_BINARY_DIR}/minizip-ng-4.2.2
            )
          file(WRITE ${PREBUILD_TRACKING_DIR}/minizip-ng_installed "${minizip-ng_installed}")
      endif ()
    endif ()

find_library(MINIZIPNG_LIBRARY
    NAMES
    minizip.lib
    libminizip.a
    PATHS "${ARCH_PREBUILT_DIRS_RELEASE}" REQUIRED NO_DEFAULT_PATH)

target_link_libraries(ll::minizip-ng INTERFACE ${MINIZIPNG_LIBRARY})
endif ()

if (FALSE)
find_library(LIBXML2_LIBRARY
    NAMES
    libxml2.lib
    libxml2.a
    PATHS "${ARCH_PREBUILT_DIRS_RELEASE}" REQUIRED NO_DEFAULT_PATH)

target_link_libraries(ll::libxml INTERFACE ${LIBXML2_LIBRARY})

if (WINDOWS)
    target_link_libraries( ll::libxml INTERFACE Bcrypt.lib)
endif()
endif (FALSE)

include(FindPkgConfig)
if (NOT (${LINUX_DISTRO} MATCHES freedesktop))
    pkg_search_module(Minizip REQUIRED minizip)
endif ()
if (${LINUX_DISTRO} MATCHES arch OR (${LINUX_DISTRO} MATCHES gentoo) OR DARWIN OR WINDOWS)
    set(Minizip_INCLUDE_DIRS ${Minizip_INCLUDE_DIRS}/minizip)
elseif (${LINUX_DISTRO} MATCHES freedesktop)
    if (CMAKE_SYSTEM_PROCESSOR MATCHES x86_64)
        set(Minizip_INCLUDE_DIRS ${LIBS_PREBUILT_DIR}/include/minizip-ng)
    else()
        set(Minizip_INCLUDE_DIRS ${LIBS_PREBUILT_DIR}/include/minizip)
    endif()
    set(Minizip_LIBRARY_DIRS ${ARCH_PREBUILT_DIRS_RELEASE})
endif ()
pkg_search_module(Libxml2 REQUIRED libxml-2.0)
if (Minizip_LIBRARY_DIRS)
  target_link_directories(ll::minizip-ng INTERFACE ${Minizip_LIBRARY_DIRS})
endif ()
target_link_libraries( ll::minizip-ng INTERFACE ${Minizip_LIBRARIES} )
target_link_libraries( ll::libxml INTERFACE ${Libxml2_LIBRARIES} )
if (${PREBUILD_TRACKING_DIR}/sentinel_installed IS_NEWER_THAN ${PREBUILD_TRACKING_DIR}/colladadom_installed OR NOT ${colladadom_installed} EQUAL 0)
    if (NOT EXISTS ${CMAKE_BINARY_DIR}/3p-colladadom-2.3-r11.tar.gz)
        file(DOWNLOAD
            https://github.com/secondlife/3p-colladadom/archive/refs/tags/v2.3-r11.tar.gz
            ${CMAKE_BINARY_DIR}/3p-colladadom-2.3-r11.tar.gz
        )
    endif ()
    file(ARCHIVE_EXTRACT
        INPUT ${CMAKE_BINARY_DIR}/3p-colladadom-2.3-r11.tar.gz
        DESTINATION ${CMAKE_BINARY_DIR}
      )
    if (WINDOWS OR CMAKE_COMMAND MATCHES /usr/bin/cmake)
        execute_process(
            COMMAND sed -i "s/include_directories/cmake_minimum_required(VERSION 3.28)\\ninclude_directories/" CMakeLists.txt
            WORKING_DIRECTORY ${CMAKE_BINARY_DIR}/3p-colladadom-2.3-r11
        )
    else ()
        execute_process(
            COMMAND sed -i "" -e "s/include_directories/cmake_minimum_required(VERSION 3.28)\\ninclude_directories/" CMakeLists.txt
            WORKING_DIRECTORY ${CMAKE_BINARY_DIR}/3p-colladadom-2.3-r11
        )
    endif ()
    if (WINDOWS)
        execute_process(
            COMMAND sed -i "s/SHARED/STATIC/" 1.4/CMakeLists.txt
            COMMAND sed -i "/#include <cstdarg>/a #define WIN32" dae/daeUtils.cpp
            COMMAND sed -i "/using namespace cdom;/a namespace boost{void boost::throw_exception(class std::exception const &){}}" dae/daeURI.cpp
            WORKING_DIRECTORY ${CMAKE_BINARY_DIR}/3p-colladadom-2.3-r11/src
        )
    elseif (CMAKE_COMMAND MATCHES /usr/bin/cmake)
        execute_process(
            COMMAND sed -i "s/SHARED/STATIC/" src/1.4/CMakeLists.txt
            WORKING_DIRECTORY ${CMAKE_BINARY_DIR}/3p-colladadom-2.3-r11
        )
    else ()
        execute_process(
            COMMAND sed -i "" -e "s/SHARED/STATIC/" src/1.4/CMakeLists.txt
            WORKING_DIRECTORY ${CMAKE_BINARY_DIR}/3p-colladadom-2.3-r11
        )
    endif ()
    if (DARWIN)
        include(DarwinPackages)
        if (DARWIN_USE_HOMEBREW)
            set(BOOST_CFLAGS -I${DARWIN_BOOST_PREFIX}/include)
            set(BOOST_LIBS -L${DARWIN_BOOST_PREFIX}/lib)
            set(BOOST_LIBRARY_SUFFIX "")
        else ()
            set(BOOST_CFLAGS -I${Libxml2_LIBRARY_DIRS}exec/boost/1.88/include)
            set(BOOST_LIBS -L${Minizip_LIBRARY_DIRS}exec/boost/1.88/lib)
            set(BOOST_LIBRARY_SUFFIX -mt)
        endif ()
    elseif (WINDOWS)
        set(BOOST_CFLAGS -I${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/include)
        set(BOOST_LIBS -L${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/lib)
      # Detect actual toolset/version suffix from vcpkg-installed libs.
      file(GLOB _boost_context_libs "${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/lib/boost_context-*.lib")
      if (_boost_context_libs)
        list(GET _boost_context_libs 0 _boost_context_lib)
        get_filename_component(_boost_context_name "${_boost_context_lib}" NAME_WE)
        string(REPLACE "boost_context" "" BOOST_LIBRARY_SUFFIX "${_boost_context_name}")
      else ()
        if ($ENV{MSYSTEM_CARCH} MATCHES aarch64)
          set(BOOST_LIBRARY_SUFFIX -vc143-mt-a64-1_91)
        else ()
          set(BOOST_LIBRARY_SUFFIX -vc143-mt-x64-1_91)
        endif ()
        message(WARNING "Could not detect Boost suffix via glob in LLPrimitive; using fallback.")
      endif ()
    elseif (CMAKE_SYSTEM_NAME MATCHES FreeBSD)
        set(BOOST_CFLAGS -I/usr/local/include)
        execute_process(
            COMMAND sed -i "" -e "s/endif 0/endif/" dae/daeUtils.cpp
            COMMAND sed -i "" -e "s/linux/FreeBSD/" dae/daeUtils.cpp
            WORKING_DIRECTORY ${CMAKE_BINARY_DIR}/3p-colladadom-2.3-r11/src
        )
    elseif (${LINUX_DISTRO} MATCHES freedesktop OR (${LINUX_DISTRO} MATCHES debian))
        # On Debian, Boost.cmake also puts Boost in the prebuilt dirs: the
        # prebuilt package on x86_64, built from source elsewhere.
        set(BOOST_CFLAGS -I${LIBS_PREBUILT_DIR}/include)
        set(BOOST_LIBS -L${ARCH_PREBUILT_DIRS_RELEASE})
    endif ()
    file(MAKE_DIRECTORY ${LIBS_PREBUILT_DIR}/include/collada/1.4)
    if (DARWIN AND DARWIN_USE_HOMEBREW)
        # Boost.System is header-only here, so colladaDOM must not link it.
        set(_collada_boost_system "")
        if (Libxml2_INCLUDE_DIRS)
            set(_collada_extra_cflags "-I${Libxml2_INCLUDE_DIRS}")
        else ()
            # A bare -I (empty Libxml2_INCLUDE_DIRS from the macOS libxml pc)
            # would consume Boost_CFLAGS as its argument.
            set(_collada_extra_cflags "")
        endif ()
    else ()
        set(_collada_boost_system "boost_system${BOOST_LIBRARY_SUFFIX}")
        set(_collada_extra_cflags "-I${Libxml2_INCLUDE_DIRS}")
    endif ()
    try_compile(COLLADADOM_RESULT
        PROJECT colladadom
        SOURCE_DIR ${CMAKE_BINARY_DIR}/3p-colladadom-2.3-r11
        BINARY_DIR ${CMAKE_BINARY_DIR}/3p-colladadom-2.3-r11
        TARGET collada14dom
        CMAKE_FLAGS
            -DCMAKE_BUILD_TYPE:STRING=${CMAKE_BUILD_TYPE}
            -DCMAKE_OSX_ARCHITECTURES:STRING=${CMAKE_OSX_ARCHITECTURES}
            -DCMAKE_OSX_DEPLOYMENT_TARGET:STRING=${CMAKE_OSX_DEPLOYMENT_TARGET}
            -DCMAKE_INSTALL_PREFIX:PATH=${LIBS_PREBUILT_DIR}
            -DCMAKE_CXX_STANDARD:STRING=17
            -DCMAKE_CXX_FLAGS:STRING=-I${Minizip_INCLUDE_DIRS}
            -DBoost_CFLAGS:STRING=${BOOST_CFLAGS}
            -DEXTRA_COMPILE_FLAGS:STRING=${_collada_extra_cflags}
            "-DCMAKE_SHARED_LINKER_FLAGS:STRING=-L${Minizip_LIBRARY_DIRS} ${BOOST_LIBS}"
            -DBoost_FILESYSTEM_LIBRARY:STRING=boost_filesystem${BOOST_LIBRARY_SUFFIX}
            -DBoost_SYSTEM_LIBRARY:STRING=${_collada_boost_system}
            -DZLIB_LIBRARIES:STRING=${Libxml2_LIBRARIES}
            -DOPT_COLLADA14:BOOL=ON
            -DCOLLADA_DOM_INCLUDE_INSTALL_DIR:PATH=${LIBS_PREBUILT_DIR}/include/collada
      )
    if (WINDOWS)
        execute_process(
            COMMAND MSBuild.exe ${CMAKE_BINARY_DIR}/3p-colladadom-2.3-r11/Project.slnx -p:Configuration=${CMAKE_BUILD_TYPE}
            WORKING_DIRECTORY ${CMAKE_BINARY_DIR}/3p-colladadom-2.3-r11
            OUTPUT_VARIABLE colladadom_installed
        )
        file(REMOVE_RECURSE ${LIBS_PREBUILT_DIR}/include/collada)
        file(
            COPY ${CMAKE_BINARY_DIR}/3p-colladadom-2.3-r11/include
            DESTINATION ${LIBS_PREBUILT_DIR}/include
        )
        file(RENAME
            ${LIBS_PREBUILT_DIR}/include/include
            ${LIBS_PREBUILT_DIR}/include/collada
        )
        file(MAKE_DIRECTORY ${ARCH_PREBUILT_DIRS_RELEASE})
        file(RENAME
            ${CMAKE_BINARY_DIR}/3p-colladadom-2.3-r11/src/1.4/${CMAKE_BUILD_TYPE}/collada14dom.lib
            ${ARCH_PREBUILT_DIRS_RELEASE}/libcollada14dom23-s.lib
        )
    elseif (${COLLADADOM_RESULT})
        execute_process(
            COMMAND ${CMAKE_MAKE_PROGRAM} install
            WORKING_DIRECTORY ${CMAKE_BINARY_DIR}/3p-colladadom-2.3-r11
            OUTPUT_VARIABLE colladadom_installed
        )
        file(RENAME
            ${ARCH_PREBUILT_DIRS}/libcollada14dom.a
            ${ARCH_PREBUILT_DIRS_RELEASE}/libcollada14dom.a
        )
    endif ()
    file(WRITE ${PREBUILD_TRACKING_DIR}/colladadom_installed "${colladadom_installed}")
endif ()

target_include_directories( ll::colladadom SYSTEM INTERFACE
        ${LIBS_PREBUILT_DIR}/include/collada
        ${LIBS_PREBUILT_DIR}/include/collada/1.4
        )

find_library(COLLADADOM_LIBRARY
    NAMES
    libcollada14dom23-s.lib
    collada14dom
    PATHS "${ARCH_PREBUILT_DIRS_RELEASE}" REQUIRED NO_DEFAULT_PATH)

target_link_libraries(ll::colladadom INTERFACE ${COLLADADOM_LIBRARY} ll::boost ll::libxml ll::minizip-ng)
