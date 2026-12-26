# cmake/externals/system/packages/Qt6.cmake
# ==========================================
# Qt6-specific configuration for system externals
#
# Version: 1.2.0
# Date:    2026-12-26
# Status:  Release
# Author:  CMake Architecture Team
#
# This hook is automatically loaded by system/Handler.cmake when
# processing a system external with package="Qt6".
#
# Provides:
#   - _get_Qt6_standard_paths(OUT_VAR) - Platform-specific Qt installation paths
#   - _Qt6_post_find()                 - Called after find_package(Qt6)
#   - _Qt6_configure_target(TARGET)    - Configure target (AUTOMOC etc.)
#   - _Qt6_configure_entry_point(TARGET) - Explicit /ENTRY for Windows GUI (MSVC ABI)
#   - _Qt6_configure_deployment(TARGET) - Setup deployment (windeployqt etc.)
#   - _Qt6_configure_translations(TARGET FILES...) - *.ts as resource :/i18n
#
# Used by:
#   - system/Handler.cmake
#   - project/Translations.cmake (_Qt6_configure_translations)
#
# Changelog:
#   v1.2.0 (2026-12-26): Translations: lrelease, resource :/i18n together with
#                        qtbase_<language>.qm (E506 if Qt lacks a part)
#   v1.1.0 (2026-11-09): Explicit entry point /ENTRY:WinMainCRTStartup for
#                        Windows GUI executables (MSVC and clang, MSVC ABI);
#                        removes lld-link "found both wWinMain and WinMain"
#   v1.0.0 (2025-12-26): Release version
#   v0.6.1 (2025-12-21): Fix: Skip windeployqt for STATIC_LIBRARY targets
#   v0.6.0 (2025-12-18): Initial version

include_guard(GLOBAL)

# ==============================================================================
# _get_Qt6_standard_paths - Platform-specific Qt installation paths
# ==============================================================================
#[[
    _get_Qt6_standard_paths(OUT_VAR)
    
    Returns a list of common Qt6 installation paths for the current platform.
    These are checked after environment variables and hints.
    
    Parameters:
        OUT_VAR - Output variable for path list
]]
function(_get_Qt6_standard_paths OUT_VAR)
    set(_paths "")
    
    if(WIN32)
        # Qt Online Installer default locations (newest first)
        list(APPEND _paths
            "C:/Qt/6.10.1/msvc2022_64"
            "C:/Qt/6.10.0/msvc2022_64"
            "C:/Qt/6.9.0/msvc2022_64"
            "C:/Qt/6.8.1/msvc2022_64"
            "C:/Qt/6.8.0/msvc2022_64"
            "C:/Qt/6.7.3/msvc2022_64"
            "C:/Qt/6.7.2/msvc2022_64"
            "C:/Qt/6.7.0/msvc2022_64"
            "C:/Qt/6.6.0/msvc2022_64"
            "C:/Qt/6.5.3/msvc2022_64"
            "C:/Qt/6.5.0/msvc2022_64"
            # Alternative drives
            "D:/Qt/6.10.1/msvc2022_64"
            "D:/Qt/6.10.0/msvc2022_64"
            "D:/Qt/6.8.0/msvc2022_64"
            "D:/Qt/6.7.0/msvc2022_64"
            "E:/Qt/6.10.1/msvc2022_64"
            "E:/Qt/6.8.0/msvc2022_64"
            "I:/Qt/6.10.1/msvc2022_64"
            "I:/Qt/6.8.0/msvc2022_64"
        )
    elseif(APPLE)
        # macOS: Qt Online Installer and Homebrew
        list(APPEND _paths
            "$ENV{HOME}/Qt/6.8.0/macos"
            "$ENV{HOME}/Qt/6.7.0/macos"
            "$ENV{HOME}/Qt/6.6.0/macos"
            "/opt/homebrew/opt/qt@6"
            "/usr/local/opt/qt@6"
        )
    else()
        # Linux: Qt Online Installer and system packages
        list(APPEND _paths
            "$ENV{HOME}/Qt/6.8.0/gcc_64"
            "$ENV{HOME}/Qt/6.7.0/gcc_64"
            "$ENV{HOME}/Qt/6.6.0/gcc_64"
            "/opt/Qt/6.8.0/gcc_64"
            "/opt/Qt/6.7.0/gcc_64"
            "/usr/lib/qt6"
            "/usr/lib/x86_64-linux-gnu/qt6"
        )
    endif()
    
    set(${OUT_VAR} "${_paths}" PARENT_SCOPE)
endfunction()

# ==============================================================================
# _Qt6_post_find - Called after find_package(Qt6) succeeds
# ==============================================================================
#[[
    _Qt6_post_find()
    
    Performs Qt6-specific setup after find_package() succeeds.
    Currently stores Qt prefix for deployment tools.
]]
function(_Qt6_post_find)
    # Store Qt prefix for deployment
    get_target_property(_qt_location Qt6::Core LOCATION)
    if(_qt_location)
        get_filename_component(_qt_bin_dir "${_qt_location}" DIRECTORY)
        get_filename_component(_qt_prefix "${_qt_bin_dir}" DIRECTORY)
        set_property(GLOBAL PROPERTY QT6_PREFIX "${_qt_prefix}")
        dbg(${DBG_RARE} "  [Qt6] Prefix stored: ${_qt_prefix}" ID EXTERNALS)
    endif()
endfunction()

# ==============================================================================
# _Qt6_configure_target - Configure a target for Qt6
# ==============================================================================
#[[
    _Qt6_configure_target(TARGET_NAME)
    
    Configures a CMake target for Qt6 usage.
    Enables AUTOMOC, AUTOUIC, AUTORCC.
    
    Parameters:
        TARGET_NAME - CMake target to configure
]]
function(_Qt6_configure_target TARGET_NAME)
    if(NOT TARGET ${TARGET_NAME})
        return()
    endif()
    
    # Enable Qt's automatic MOC/UIC/RCC
    set_target_properties(${TARGET_NAME} PROPERTIES
        AUTOMOC ON
        AUTOUIC ON
        AUTORCC ON
    )
    
    dbg(${DBG_RARE} "  [Qt6] AUTOMOC/AUTOUIC/AUTORCC enabled for ${TARGET_NAME}" ID EXTERNALS)

    # Explicit entry point for Windows GUI executables
    _Qt6_configure_entry_point(${TARGET_NAME})

    # Configure deployment
    _Qt6_configure_deployment(${TARGET_NAME})
endfunction()

# ==============================================================================
# _Qt6_configure_entry_point - Explicit entry point for Windows GUI executables
# ==============================================================================
#[[
    _Qt6_configure_entry_point(TARGET_NAME)

    Qt6::EntryPoint (Qt6EntryPoint.lib) defines BOTH WinMain and wWinMain;
    both forward to the same helper that calls main(). Without an explicit
    entry point, lld-link (clang) warns "found both wWinMain and WinMain;
    using latter" on every link; link.exe (MSVC) silently picks
    WinMainCRTStartup -> WinMain.

    This function makes that choice explicit for both MSVC-ABI linkers:
    /ENTRY:WinMainCRTStartup. The condition mirrors the one under which Qt
    links Qt6::EntryPoint (WIN32_EXECUTABLE, no QT_NO_ENTRYPOINT). It is a
    generator expression because executables get WIN32_EXECUTABLE only after
    their externals are applied (ExecutableCreate.cmake). Never set this
    globally: CMake's compiler check links a console program without WinMain.

    MinGW is untouched (different entry point handling).

    Parameters:
        TARGET_NAME - CMake target (only executables are affected)
]]
function(_Qt6_configure_entry_point TARGET_NAME)
    if(NOT WIN32)
        return()
    endif()
    if(NOT (MSVC OR CMAKE_CXX_SIMULATE_ID STREQUAL "MSVC"))
        return()
    endif()

    get_target_property(_target_type ${TARGET_NAME} TYPE)
    if(NOT _target_type STREQUAL "EXECUTABLE")
        return()
    endif()

    set(_gui "$<BOOL:$<TARGET_PROPERTY:${TARGET_NAME},WIN32_EXECUTABLE>>")
    set(_qt_entry "$<NOT:$<BOOL:$<TARGET_PROPERTY:${TARGET_NAME},QT_NO_ENTRYPOINT>>>")
    target_link_options(${TARGET_NAME} PRIVATE
        "$<$<AND:${_gui},${_qt_entry}>:LINKER:/ENTRY:WinMainCRTStartup>"
    )

    dbg(${DBG_RARE} "  [Qt6] Entry point WinMainCRTStartup for GUI target ${TARGET_NAME}" ID EXTERNALS)
endfunction()

# ==============================================================================
# _Qt6_configure_translations - Build *.ts files into a target
# ==============================================================================
#[[
    _Qt6_configure_translations(TARGET_NAME FILES...)

    <name>_<language>.ts --lrelease--> <name>_<language>.qm --rcc--> resource
    of the target:

        :/i18n/<name>_<language>.qm
        :/i18n/qtbase_<language>.qm    (texts of Qt itself, once per language)

    lrelease runs when a .ts file has changed. Unfinished texts are left out
    (-nounfinished): the program shows the source text there.

    The resource is named <Target>_i18n (characters other than letters, digits
    and _ become _). In a STATIC library the linker drops it unless the program
    calls Q_INIT_RESOURCE(<Target>_i18n).

    Parameters:
        TARGET_NAME - CMake target that links Qt6
        FILES       - Absolute paths, checked by _craft_apply_translations()

    Errors:
        E506 - Qt has no lrelease or no qtbase_<language>.qm. Without them the
               program would silently stay in the language of the source.
]]
function(_Qt6_configure_translations TARGET_NAME)
    # Tools of the Qt that find_package(Qt6) found (Qt6_DIR is cached)
    find_package(Qt6 QUIET COMPONENTS LinguistTools)
    if(NOT TARGET Qt6::lrelease)
        cmake_fatal("E506" "Target '${TARGET_NAME}' has translations, but this Qt has no lrelease "
            "(package Qt6LinguistTools): ${Qt6_DIR}\n"
            "Install the Qt Linguist tools of this Qt (Linux: e.g. qt6-tools-dev, qt6-l10n-tools).")
    endif()

    # Folder of Qt's own catalogs; Linux packages keep it below share/qt6
    get_property(_prefix GLOBAL PROPERTY QT6_PREFIX)
    set(_catalog_dirs "")
    if(QT6_INSTALL_PREFIX AND QT6_INSTALL_TRANSLATIONS)
        list(APPEND _catalog_dirs "${QT6_INSTALL_PREFIX}/${QT6_INSTALL_TRANSLATIONS}")
    endif()
    list(APPEND _catalog_dirs "${_prefix}/translations")
    list(REMOVE_DUPLICATES _catalog_dirs)

    set(_dir "${CMAKE_BINARY_DIR}/i18n/${TARGET_NAME}")
    file(MAKE_DIRECTORY "${_dir}")

    set(_languages "")
    set(_parts "")
    set(_entries "")
    foreach(_ts IN LISTS ARGN)
        get_filename_component(_name "${_ts}" NAME_WLE)
        string(REGEX MATCH "_([a-z][a-z][a-z]?(_[A-Z][A-Za-z]+)?)$" _match "${_name}")
        set(_language "${CMAKE_MATCH_1}")

        add_custom_command(
            OUTPUT "${_dir}/${_name}.qm"
            COMMAND Qt6::lrelease -silent -nounfinished "${_ts}" -qm "${_dir}/${_name}.qm"
            DEPENDS "${_ts}"
            COMMENT "[Qt6] ${_name}.ts -> ${_name}.qm"
            VERBATIM
        )
        list(APPEND _parts "${_dir}/${_name}.qm")
        string(APPEND _entries "    <file>${_name}.qm</file>\n")

        if("${_language}" IN_LIST _languages)
            continue()
        endif()
        list(APPEND _languages "${_language}")

        # pt_BR: qtbase_pt_BR.qm, else qtbase_pt.qm (Qt searches the same way)
        string(REGEX REPLACE "_.*$" "" _base_language "${_language}")
        set(_catalog "")
        foreach(_candidate IN ITEMS "${_language}" "${_base_language}")
            foreach(_catalog_dir IN LISTS _catalog_dirs)
                if(NOT _catalog AND EXISTS "${_catalog_dir}/qtbase_${_candidate}.qm")
                    set(_catalog "${_catalog_dir}/qtbase_${_candidate}.qm")
                endif()
            endforeach()
        endforeach()
        if(NOT _catalog)
            list(JOIN _catalog_dirs ", " _catalog_text)
            cmake_fatal("E506" "Target '${TARGET_NAME}' has translations for '${_language}', but this Qt has no "
                "qtbase_${_language}.qm (texts of Qt itself, e.g. of buttons). Searched in: ${_catalog_text}\n"
                "Install the translations of this Qt (Linux: e.g. qt6-translations-l10n), or correct the "
                "language in the file name: ${_ts}")
        endif()
        list(APPEND _parts "${_catalog}")
        string(REPLACE "&" "&amp;" _catalog_xml "${_catalog}")
        string(APPEND _entries "    <file alias=\"qtbase_${_language}.qm\">${_catalog_xml}</file>\n")
    endforeach()

    # Written only when the content changes, so rcc does not run each time
    string(CONFIGURE "<RCC>\n  <qresource prefix=\"/i18n\">\n@_entries@  </qresource>\n</RCC>\n" _qrc @ONLY)
    file(CONFIGURE OUTPUT "${_dir}/i18n.qrc" CONTENT "@_qrc@" @ONLY)

    string(MAKE_C_IDENTIFIER "${TARGET_NAME}_i18n" _resource)
    add_custom_command(
        OUTPUT "${_dir}/qrc_i18n.cpp"
        COMMAND Qt6::rcc --name "${_resource}" -o "${_dir}/qrc_i18n.cpp" "${_dir}/i18n.qrc"
        DEPENDS ${_parts} "${_dir}/i18n.qrc"
        COMMENT "[Qt6] Translations of ${TARGET_NAME}"
        VERBATIM
    )
    set_source_files_properties("${_dir}/qrc_i18n.cpp" PROPERTIES
        SKIP_AUTOGEN ON
        SKIP_PRECOMPILE_HEADERS ON
        SKIP_LINTING ON
    )
    # The .ts files themselves only appear in the IDE
    target_sources(${TARGET_NAME} PRIVATE "${_dir}/qrc_i18n.cpp" ${ARGN})

    list(JOIN _languages ", " _language_text)
    dbg(${DBG_COMMON} "  [Qt6] Translations of ${TARGET_NAME}: ${_language_text} (resource ${_resource})" ID EXTERNALS)
endfunction()

# ==============================================================================
# _Qt6_configure_deployment - Setup Qt deployment for a target
# ==============================================================================
#[[
    _Qt6_configure_deployment(TARGET_NAME)
    
    Configures platform-specific Qt deployment (DLL copying, RPATH, etc.)
    
    NOTE: Deployment is skipped for STATIC_LIBRARY targets, as windeployqt
          and macdeployqt only work with executables and shared libraries.
    
    Parameters:
        TARGET_NAME - CMake target to configure deployment for
]]
function(_Qt6_configure_deployment TARGET_NAME)
    if(NOT TARGET ${TARGET_NAME})
        return()
    endif()
    
    # =========================================================================
    # Check target type - skip deployment for static libraries
    # =========================================================================
    get_target_property(_target_type ${TARGET_NAME} TYPE)
    if(_target_type STREQUAL "STATIC_LIBRARY")
        dbg(${DBG_RARE} "  [Qt6] Skipping deployment for static library ${TARGET_NAME}" ID EXTERNALS)
        return()
    endif()
    
    # Also skip for INTERFACE and OBJECT libraries
    if(_target_type STREQUAL "INTERFACE_LIBRARY" OR _target_type STREQUAL "OBJECT_LIBRARY")
        dbg(${DBG_RARE} "  [Qt6] Skipping deployment for ${_target_type} ${TARGET_NAME}" ID EXTERNALS)
        return()
    endif()
    
    # =========================================================================
    # Get Qt prefix
    # =========================================================================
    get_property(_qt_prefix GLOBAL PROPERTY QT6_PREFIX)
    if("${_qt_prefix}" STREQUAL "")
        # Try to get from Qt6::Core
        get_target_property(_qt_location Qt6::Core LOCATION)
        if(_qt_location)
            get_filename_component(_qt_bin_dir "${_qt_location}" DIRECTORY)
            get_filename_component(_qt_prefix "${_qt_bin_dir}" DIRECTORY)
        endif()
    endif()
    
    if(WIN32)
        # =====================================================================
        # Windows: Use windeployqt
        # =====================================================================
        
        find_program(_WINDEPLOYQT windeployqt 
            HINTS "${_qt_prefix}/bin" "${Qt6_DIR}/../../../bin"
        )
        
        if(_WINDEPLOYQT)
            add_custom_command(TARGET ${TARGET_NAME} POST_BUILD
                COMMAND "${_WINDEPLOYQT}"
                    --no-translations
                    --no-system-d3d-compiler
                    --no-opengl-sw
                    "$<TARGET_FILE:${TARGET_NAME}>"
                COMMENT "[Qt6] Running windeployqt for ${TARGET_NAME}..."
                VERBATIM
            )
            dbg(${DBG_RARE} "  [Qt6] windeployqt configured for ${TARGET_NAME}" ID EXTERNALS)
        else()
            dbg(${DBG_RARE} "  [Qt6] windeployqt not found, skipping auto-deployment" ID EXTERNALS)
        endif()
        
    elseif(APPLE)
        # =====================================================================
        # macOS: Configure RPATH and optionally macdeployqt
        # =====================================================================
        
        set_target_properties(${TARGET_NAME} PROPERTIES
            INSTALL_RPATH "@executable_path/../lib;${_qt_prefix}/lib"
            BUILD_RPATH "${_qt_prefix}/lib"
        )
        
        # macdeployqt only for bundles
        get_target_property(_is_bundle ${TARGET_NAME} MACOSX_BUNDLE)
        if(_is_bundle)
            find_program(_MACDEPLOYQT macdeployqt 
                HINTS "${_qt_prefix}/bin" "${Qt6_DIR}/../../../bin"
            )
            if(_MACDEPLOYQT)
                add_custom_command(TARGET ${TARGET_NAME} POST_BUILD
                    COMMAND "${_MACDEPLOYQT}"
                        "$<TARGET_BUNDLE_DIR:${TARGET_NAME}>"
                        -always-overwrite
                    COMMENT "[Qt6] Running macdeployqt for ${TARGET_NAME}..."
                    VERBATIM
                )
            endif()
        endif()
        
        dbg(${DBG_RARE} "  [Qt6] macOS RPATH configured for ${TARGET_NAME}" ID EXTERNALS)
        
    else()
        # =====================================================================
        # Linux: Configure RPATH
        # =====================================================================
        
        set_target_properties(${TARGET_NAME} PROPERTIES
            INSTALL_RPATH "$ORIGIN/../lib;${_qt_prefix}/lib"
            BUILD_RPATH "${_qt_prefix}/lib"
            INSTALL_RPATH_USE_LINK_PATH TRUE
        )
        
        dbg(${DBG_RARE} "  [Qt6] Linux RPATH configured for ${TARGET_NAME}" ID EXTERNALS)
    endif()
    
endfunction()
