include(Linking)
include(Prebuilt)

include_guard()

add_library( ll::apr INTERFACE IMPORTED )

if (NOT (${LINUX_DISTRO} MATCHES freedesktop))
  if (WINDOWS)
    target_include_directories(ll::apr SYSTEM INTERFACE ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/include)
    target_link_directories(ll::apr INTERFACE ${VCPKG_INSTALLED_DIR}/${VCPKG_TARGET_TRIPLET}/lib)
    target_link_libraries(ll::apr INTERFACE libapr-1 libaprutil-1)
  else ()
    include(FindPkgConfig)
    pkg_check_modules(Apr REQUIRED apr-1 apr-util-1)
    target_include_directories(ll::apr SYSTEM INTERFACE ${Apr_INCLUDE_DIRS})
    target_link_directories(ll::apr INTERFACE ${Apr_LIBRARY_DIRS})
    target_link_libraries(ll::apr INTERFACE ${Apr_LIBRARIES})
  endif ()
  return ()
endif ()

#use_system_binary( apr apr-util )
use_prebuilt_binary(apr_suite)

if (WINDOWS)
  target_compile_definitions(ll::apr INTERFACE APR_DECLARE_STATIC=1 APU_DECLARE_STATIC=1 API_DECLARE_STATIC=1)
endif ()

find_library(APR_LIBRARY
    NAMES
    apr-1.lib
    libapr-1.a
    PATHS "${ARCH_PREBUILT_DIRS_RELEASE}" REQUIRED NO_DEFAULT_PATH)

find_library(APRUTIL_LIBRARY
    NAMES
    aprutil-1.lib
    libaprutil-1.a
    PATHS "${ARCH_PREBUILT_DIRS_RELEASE}" REQUIRED NO_DEFAULT_PATH)

target_link_libraries(ll::apr INTERFACE ${APR_LIBRARY} ${APRUTIL_LIBRARY})

if(DARWIN)
  target_link_libraries(ll::apr INTERFACE iconv)
endif()

target_include_directories(ll::apr SYSTEM INTERFACE ${LIBS_PREBUILT_DIR}/include/apr-1)
