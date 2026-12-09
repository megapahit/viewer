# Included by the configured SignBundle.cmake and SignPackage.cmake.
# Variables are expanded here rather than in the .in files, because
# configure_file would replace them there (see FixBundleRun.cmake).
#
# Expects:
#   _sign_dir    bundle Contents directory to run codesign in
#   _sign_cmd    the codesign command line, without paths
#   _sign_paths  paths relative to _sign_dir that are always signed
#
# The libraries fixup_bundle copies into Frameworks/ come from Homebrew or
# MacPorts. Their names differ between the two (MacPorts' libboost_*-mt.dylib
# against Homebrew's libboost_*.dylib) and change whenever a package is
# upgraded, so they are found here instead of being listed in the .in files.

file(GLOB _sign_dylibs LIST_DIRECTORIES false RELATIVE "${_sign_dir}"
    "${_sign_dir}/Frameworks/*.dylib")
list(SORT _sign_dylibs)

set(_sign_existing)
foreach (_sign_path IN LISTS _sign_dylibs)
    # Versioned symlinks point at a library that is signed in its own right.
    if (NOT IS_SYMLINK "${_sign_dir}/${_sign_path}")
        list(APPEND _sign_existing "${_sign_path}")
    endif ()
endforeach ()

foreach (_sign_path IN LISTS _sign_paths)
    if (EXISTS "${_sign_dir}/${_sign_path}")
        list(APPEND _sign_existing "${_sign_path}")
    else ()
        # One missing path makes codesign stop before signing the rest.
        message(WARNING "codesign: skipping ${_sign_path}, which is not in the bundle")
    endif ()
endforeach ()

execute_process(
    COMMAND ${_sign_cmd} ${_sign_existing}
    WORKING_DIRECTORY "${_sign_dir}"
    RESULT_VARIABLE _sign_result
    )
if (NOT _sign_result EQUAL 0)
    message(WARNING "codesign failed (${_sign_result}). An unsigned library makes macOS kill the viewer at launch with \"Code Signature Invalid\".")
endif ()
