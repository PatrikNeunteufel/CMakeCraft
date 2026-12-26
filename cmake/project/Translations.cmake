# cmake/project/Translations.cmake
# =================================
# Translations (*.ts) of a target: list <Target>_TRANSLATIONS in Source.cmake
#
# Version: 1.0.0
# Date:    2026-12-26
# Status:  Release
# Author:  CMake Architecture Team
#
# Dependencies:
#   - cmake/core/Errors.cmake
#   - cmake/core/Debug.cmake
#   - cmake/core/SourceCollect.cmake (reads the list, global property
#     CRAFT_TRANSLATIONS_<Target>)
#   - cmake/externals/system/packages/Qt6.cmake (build step)
#
# Provides:
#   - _craft_apply_translations(TARGET [SOURCE_FROM])
#
# Used by:
#   - LibraryCreate.cmake, ExecutableCreate.cmake, AppCreate.cmake,
#     TestCreate.cmake (after the externals of the target)
#
# This module checks the list; the build step itself belongs to Qt and lies
# in Qt6.cmake (_Qt6_configure_translations).

include_guard(GLOBAL)

# ==============================================================================
# _craft_apply_translations - Check the translations of a target, build them in
# ==============================================================================
#[[
    _craft_apply_translations(TARGET_NAME [SOURCE_FROM])

    Does nothing if Source.cmake of the target sets no <Target>_TRANSLATIONS.

    Parameters:
        TARGET_NAME - Mandatory: CMake target, its externals already applied
        SOURCE_FROM - Optional: executable whose sources the target compiles
                      too (tests[].source_from). Its translations come along
                      if the target links Qt6; without Qt6 they are left out,
                      because the test then compiles no code that loads them.

    Errors:
        E108 - File does not exist
        E110 - Target has translations but does not link Qt6
        E111 - File is no .ts, its name does not end in a language, or two
               files have the same name
        E506 - Qt lacks lrelease or qtbase_<language>.qm (Qt6.cmake)

    Example (Source.cmake):
        set(MyApp_TRANSLATIONS "${CMAKE_CURRENT_LIST_DIR}/../i18n/myapp_de.ts")
        # in the program: :/i18n/myapp_de.qm and :/i18n/qtbase_de.qm
]]
function(_craft_apply_translations TARGET_NAME)
    get_property(_files GLOBAL PROPERTY CRAFT_TRANSLATIONS_${TARGET_NAME})

    set(_uses_qt FALSE)
    get_target_property(_libs ${TARGET_NAME} LINK_LIBRARIES)
    if(_libs MATCHES "(^|;)Qt6::")
        set(_uses_qt TRUE)
    endif()

    if(_uses_qt AND ARGC GREATER 1 AND NOT "${ARGV1}" STREQUAL "")
        get_property(_from_files GLOBAL PROPERTY CRAFT_TRANSLATIONS_${ARGV1})
        list(APPEND _files ${_from_files})
    endif()

    if(NOT _files)
        return()
    endif()
    list(REMOVE_DUPLICATES _files)

    # The language is the end of the name: _de, _pt_BR, _zh_Hant. It names the
    # resource the program loads, so it is not read from the file.
    set(_names "")
    foreach(_file IN LISTS _files)
        if(NOT EXISTS "${_file}")
            cmake_fatal("E108" "Target '${TARGET_NAME}': translation file does not exist: ${_file}")
        endif()
        get_filename_component(_name "${_file}" NAME)
        if(NOT _name MATCHES "_[a-z][a-z][a-z]?(_[A-Z][A-Za-z]+)?[.]ts$")
            cmake_fatal("E111" "Target '${TARGET_NAME}': translation file must be named "
                "<name>_<language>.ts, e.g. myapp_de.ts or myapp_pt_BR.ts: ${_file}")
        endif()
        if("${_name}" IN_LIST _names)
            cmake_fatal("E111" "Target '${TARGET_NAME}': two translation files are named ${_name} - "
                "both would become the same resource: ${_file}")
        endif()
        list(APPEND _names "${_name}")
    endforeach()

    if(NOT _uses_qt)
        cmake_fatal("E110" "Target '${TARGET_NAME}' has ${TARGET_NAME}_TRANSLATIONS but does not use Qt6. "
            "Add the Qt6 external to the 'externals' of this target.")
    endif()

    _Qt6_configure_translations(${TARGET_NAME} ${_files})
endfunction()
