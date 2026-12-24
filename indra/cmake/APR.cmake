include(Linking)
include(Prebuilt)

include_guard()

add_library( ll::apr INTERFACE IMPORTED )

if (${LINUX_DISTRO} MATCHES freedesktop AND NOT (CMAKE_SYSTEM_PROCESSOR MATCHES x86_64) AND (${PREBUILD_TRACKING_DIR}/sentinel_installed IS_NEWER_THAN ${PREBUILD_TRACKING_DIR}/apr_suite_installed OR NOT ${apr_suite_installed} EQUAL 0))
  set(ENV{CFLAGS} "$ENV{CFLAGS} -fPIC")
  if (NOT EXISTS ${CMAKE_BINARY_DIR}/apr-1.7.6.tar.bz2)
    file(DOWNLOAD
      https://dlcdn.apache.org/apr/apr-1.7.6.tar.bz2
      ${CMAKE_BINARY_DIR}/apr-1.7.6.tar.bz2
      )
  endif ()
  file(ARCHIVE_EXTRACT
    INPUT ${CMAKE_BINARY_DIR}/apr-1.7.6.tar.bz2
    DESTINATION ${CMAKE_BINARY_DIR}
    )
  execute_process(
    COMMAND ./configure --host=${TARGET_HOST} --prefix=${LIBS_PREBUILT_DIR} --libdir=${ARCH_PREBUILT_DIRS_RELEASE} --disable-shared
    WORKING_DIRECTORY ${CMAKE_BINARY_DIR}/apr-1.7.6
    )
  execute_process(
    COMMAND make -j${MAKE_JOBS}
    WORKING_DIRECTORY ${CMAKE_BINARY_DIR}/apr-1.7.6
    )
  execute_process(
    COMMAND make install
    WORKING_DIRECTORY ${CMAKE_BINARY_DIR}/apr-1.7.6
    )
  if (NOT EXISTS ${CMAKE_BINARY_DIR}/apr-util-1.6.6.tar.bz2)
    file(DOWNLOAD
      https://dlcdn.apache.org/apr/apr-util-1.6.6.tar.bz2
      ${CMAKE_BINARY_DIR}/apr-util-1.6.6.tar.bz2
      )
  endif ()
  file(ARCHIVE_EXTRACT
    INPUT ${CMAKE_BINARY_DIR}/apr-util-1.6.6.tar.bz2
    DESTINATION ${CMAKE_BINARY_DIR}
    )
  execute_process(
    COMMAND ./configure --host=${TARGET_HOST} --prefix=${LIBS_PREBUILT_DIR} --libdir=${ARCH_PREBUILT_DIRS_RELEASE} --with-apr=${LIBS_PREBUILT_DIR}/bin/apr-1-config
    WORKING_DIRECTORY ${CMAKE_BINARY_DIR}/apr-util-1.6.6
    )
  execute_process(
    COMMAND make -j${MAKE_JOBS}
    WORKING_DIRECTORY ${CMAKE_BINARY_DIR}/apr-util-1.6.6
    )
  execute_process(
    COMMAND make install
    WORKING_DIRECTORY ${CMAKE_BINARY_DIR}/apr-util-1.6.6
    RESULT_VARIABLE apr_suite_installed
    )
  unset(ENV{CFLAGS})
  file(WRITE ${PREBUILD_TRACKING_DIR}/apr_suite_installed "${apr_suite_installed}")
endif ()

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
