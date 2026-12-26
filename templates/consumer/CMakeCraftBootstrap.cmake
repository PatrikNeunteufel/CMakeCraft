# ==============================================================================
# CMakeCraftBootstrap.cmake — fetches the build system in the pinned version
# ==============================================================================
#
# This file belongs in the root of your project, next to cmakecraft.pin and
# CMakeLists.txt. Take it over unchanged — the only file to adapt is
# cmakecraft.pin.
#
# Obtains CMakeCraft as stated in cmakecraft.pin and loads its entry point.
# This file is small and stable on purpose — it is the only build system code
# committed in the project. Changes to the build system are made in the
# CMakeCraft repo (SSOT); here only the version changes (cmakecraft.pin).
#
# Order of sources:
#   1. -DCMAKECRAFT_LOCAL_DIR=<path>  — developer override: uses a CMakeCraft
#      checkout DIRECTLY (working copy, no clone). For developing the build
#      system against a project.
#   2. Cache: .externals/cmakecraft/<version>/ (already fetched -> works offline)
#   3. git clone --branch <version> from CMAKECRAFT_GIT_URL
#   4. git clone from CMAKECRAFT_FALLBACK_PATHS (local repos, e.g. ../CMakeCraft)
#
# ==============================================================================

include("${CMAKE_CURRENT_LIST_DIR}/cmakecraft.pin")

set(_craft_project_root "${CMAKE_CURRENT_LIST_DIR}")

# ------------------------------------------------------------------------------
# 1) Developer override
# ------------------------------------------------------------------------------
set(CMAKECRAFT_LOCAL_DIR "" CACHE PATH
    "Direct CMakeCraft checkout (override for build system development; empty = use the pin)")

if(CMAKECRAFT_LOCAL_DIR)
    if(NOT IS_ABSOLUTE "${CMAKECRAFT_LOCAL_DIR}")
        get_filename_component(CMAKECRAFT_LOCAL_DIR
            "${_craft_project_root}/${CMAKECRAFT_LOCAL_DIR}" ABSOLUTE)
    endif()
    if(NOT EXISTS "${CMAKECRAFT_LOCAL_DIR}/CMakeCraft.cmake")
        message(FATAL_ERROR
            "[Bootstrap] CMAKECRAFT_LOCAL_DIR is set, but there is no CMakeCraft.cmake in: ${CMAKECRAFT_LOCAL_DIR}")
    endif()
    message(STATUS "[Bootstrap] CMakeCraft (LOCAL OVERRIDE): ${CMAKECRAFT_LOCAL_DIR}")
    include("${CMAKECRAFT_LOCAL_DIR}/CMakeCraft.cmake")
    return()
endif()

# ------------------------------------------------------------------------------
# 2) Cache in .externals/
# ------------------------------------------------------------------------------
set(_craft_dir "${_craft_project_root}/.externals/cmakecraft/${CMAKECRAFT_VERSION}")

if(NOT EXISTS "${_craft_dir}/CMakeCraft.cmake")

    find_package(Git QUIET)
    if(NOT GIT_EXECUTABLE)
        message(FATAL_ERROR "[Bootstrap] git not found — it is needed to fetch CMakeCraft.")
    endif()

    # 3) Primary source, then 4) fallbacks
    set(_craft_sources "${CMAKECRAFT_GIT_URL}")
    foreach(_p IN LISTS CMAKECRAFT_FALLBACK_PATHS)
        if(NOT IS_ABSOLUTE "${_p}")
            get_filename_component(_p "${_craft_project_root}/${_p}" ABSOLUTE)
        endif()
        list(APPEND _craft_sources "${_p}")
    endforeach()

    set(_craft_ok FALSE)
    foreach(_src IN LISTS _craft_sources)
        message(STATUS "[Bootstrap] Fetching CMakeCraft ${CMAKECRAFT_VERSION} from: ${_src}")

        # Remains of an aborted clone must go - otherwise git clone refuses with
        # "destination path already exists". If deleting fails, stop here: the
        # message of git does not name the cause.
        file(REMOVE_RECURSE "${_craft_dir}")
        if(EXISTS "${_craft_dir}")
            message(FATAL_ERROR
                "[Bootstrap] The cache directory could not be removed:\n"
                "    ${_craft_dir}\n"
                "  It is left over from an aborted clone and must go before fetching again.\n"
                "  Usual causes: a program keeps a file in it open (editor, Explorer, a terminal\n"
                "  in that directory, virus scanner), or the path is too long.\n"
                "  Remedy: close the program, delete the directory by hand, configure again.")
        endif()

        execute_process(
            COMMAND "${GIT_EXECUTABLE}" clone --depth 1 --branch "${CMAKECRAFT_VERSION}"
                    --config advice.detachedHead=false "${_src}" "${_craft_dir}"
            RESULT_VARIABLE _craft_rc
            ERROR_VARIABLE _craft_err)
        if(_craft_rc EQUAL 0 AND EXISTS "${_craft_dir}/CMakeCraft.cmake")
            set(_craft_ok TRUE)
            break()
        endif()
        # Print the message of git too: without it, a failure that a fallback
        # then covers up can no longer be explained.
        string(STRIP "${_craft_err}" _craft_err_text)
        message(STATUS "[Bootstrap]   ... failed (${_craft_rc}): ${_craft_err_text}")
    endforeach()

    if(NOT _craft_ok)
        file(REMOVE_RECURSE "${_craft_dir}")
        message(FATAL_ERROR
            "[Bootstrap] CMakeCraft ${CMAKECRAFT_VERSION} could not be fetched from any source.\n"
            "  Sources: ${_craft_sources}\n"
            "  Remedy:\n"
            "   - restore the network connection (GitHub), or\n"
            "   - provide a local CMakeCraft checkout (cmakecraft.pin: CMAKECRAFT_FALLBACK_PATHS), or\n"
            "   - set -DCMAKECRAFT_LOCAL_DIR=<path-to-checkout>.\n"
            "  Last error:\n${_craft_err}")
    endif()

    message(STATUS "[Bootstrap] CMakeCraft ${CMAKECRAFT_VERSION} ready: ${_craft_dir}")
else()
    message(STATUS "[Bootstrap] CMakeCraft ${CMAKECRAFT_VERSION} from cache: ${_craft_dir}")
endif()

include("${_craft_dir}/CMakeCraft.cmake")
