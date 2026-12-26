# cmake/project/LibraryCreate.cmake
# ==================================
# Creates library targets from prepared Context
#
# Version: 1.2.0
# Date:    2026-12-26
# Status:  Release
# Author:  CMake Architecture Team
#
# Dependencies:
#   - cmake/core/Context.cmake
#   - cmake/core/Errors.cmake
#   - cmake/core/Debug.cmake
#   - cmake/core/OutputDirs.cmake
#   - cmake/core/Warnings.cmake
#   - cmake/core/CompilerOptions.cmake
#
# Provides:
#   - _create_library_target(CTX)
#   - _craft_target_snapshot(TARGET PREFIX)
#   - _craft_record_external_effect(TARGET EXT PREFIX)
#
# Target properties set for source packages (STATIC/SHARED):
#   - CRAFT_LIB_SOURCE_DIR, CRAFT_LIB_FILES, CRAFT_LIB_MODULES,
#     CRAFT_LIB_PRIVATE_INCLUDES, CRAFT_LIB_DEFINES, CRAFT_LIB_COMPILE_OPTIONS,
#     CRAFT_LIB_PCH, CRAFT_LIB_DEPENDENCIES, CRAFT_LIB_EXTERNALS,
#     CRAFT_LIB_VERSION, CRAFT_LIB_OUTPUT_NAME
#   - CRAFT_EXT_<external>_LINKS / _PUBLIC / _OTHER (what an external added)
#
# Used by:
#   - Libraries.cmake
#
# Changes v1.2.0 (CMakeCraft v0.21.0):
#   - Translations of the target (<Target>_TRANSLATIONS, Translations.cmake)
#
# Changes v1.1.2 (CMakeCraft v0.19.0):
#   - Source path does not exist is E108 (was E001)
#
# Changes v1.1.1 (CMakeCraft v0.18.0):
#   - No source files is W113, PCH header not found is W114 (both were W101)

include_guard(GLOBAL)

include("${CMAKECRAFT_DIR}/project/Translations.cmake")

# ============================================================================
# _create_library_target - Creates CMake library from Context
# ============================================================================
#[[
    _create_library_target(CTX)
    
    Creates the CMake library target from a prepared Context.
    Handles STATIC/SHARED/INTERFACE distinction, sources, dependencies,
    externals, and applies standard modules (Warnings, CompilerOptions, OutputDirs).
    
    Parameters:
        CTX - Mandatory: Context prefix (e.g. LIB_0, LIB_1)
    
    Expected Context Keys:
        NAME, PATH, TYPE, VERSION, PUBLIC_HEADERS,
        PCH_ENABLED, PCH_HEADER, PCH_PATH,
        DEPENDENCIES, EXTERNALS, EXTERNAL_OPTIONS,
        OUTPUT_NAME, DEFINES, COMPILE_OPTIONS

    Errors:
        E105 - compile_options on an INTERFACE library

    Warnings:
        W113 - No source files
        W114 - PCH header not found

    Example:
        ctx_create(LIB_0)
        _collect_library("${_lib_json}" LIB_0)
        _create_library_target(LIB_0)
]]
function(_create_library_target CTX)
    
    # --------------------------------------------------------------------------
    # Read Context Data
    # --------------------------------------------------------------------------
    
    ctx_get(${CTX} NAME _name)
    ctx_get(${CTX} PATH _path)
    ctx_get(${CTX} TYPE _type)
    ctx_get(${CTX} VERSION _version)
    ctx_get(${CTX} PUBLIC_HEADERS _public_headers)
    ctx_get(${CTX} PCH_ENABLED _pch_enabled)
    ctx_get(${CTX} PCH_HEADER _pch_header)
    ctx_get(${CTX} PCH_PATH _pch_custom_path)
    ctx_get(${CTX} DEPENDENCIES _dependencies)
    ctx_get(${CTX} EXTERNALS _externals)
    ctx_get(${CTX} EXTERNAL_OPTIONS _external_options)
    ctx_get(${CTX} OUTPUT_NAME _output_name)
    ctx_get(${CTX} DEFINES _defines)
    ctx_get(${CTX} COMPILE_OPTIONS _compile_options)

    # {version} in defines stands for the version of this target
    string(REPLACE "{version}" "${_version}" _defines "${_defines}")

    # --------------------------------------------------------------------------
    # Handle INTERFACE Libraries (Header-Only)
    # --------------------------------------------------------------------------

    if(_type STREQUAL "INTERFACE")
        # A header-only library has no translation of its own - a switch
        # there is a configuration error, not something to drop silently
        if(_compile_options)
            cmake_fatal("E105" "Library '${_name}': 'compile_options' on an INTERFACE library (it has no translation of its own): ${_compile_options}")
        endif()

        # INTERFACE libraries have no sources
        add_library(${_name} INTERFACE)
        
        dbg(${DBG_RARE} "    add_library(${_name} INTERFACE)" ID LIBRARIES)
        
        # Set public include directories
        if(NOT "${_public_headers}" STREQUAL "")
            target_include_directories(${_name} INTERFACE
                "${CMAKE_SOURCE_DIR}/${_public_headers}"
            )
            dbg(${DBG_RARE} "    Include: ${_public_headers}" ID LIBRARIES)
            # Nach Zeile 76 in LibraryCreate.cmake:
            dbg(${DBG_RARE} "  INTERFACE include: ${CMAKE_SOURCE_DIR}/${_public_headers}" ID LIBRARIES)
            set_target_properties(${_name} PROPERTIES
                CRAFT_PUBLIC_HEADERS_DIR "${CMAKE_SOURCE_DIR}/${_public_headers}"
            )
        endif()

        if(_defines)
            target_compile_definitions(${_name} INTERFACE ${_defines})
            dbg(${DBG_RARE} "    Defines: ${_defines}" ID LIBRARIES)
        endif()

        # Link dependencies (INTERFACE only)
        foreach(_dep IN LISTS _dependencies)
            if(TARGET ${_dep})
                target_link_libraries(${_name} INTERFACE ${_dep})
                dbg(${DBG_RARE} "    Link: ${_dep} (internal)" ID LIBRARIES)
            else()
                cmake_fatal("E101" "Dependency '${_dep}' for '${_name}' does not exist")
            endif()
        endforeach()
        
        # External dependencies
        foreach(_ext IN LISTS _externals)
            get_property(_externals_json GLOBAL PROPERTY SOLUTION_EXTERNALS_JSON)
            _json_has_key("${_externals_json}" "${_ext}" _ext_defined)
            
            if(NOT _ext_defined)
                cmake_fatal("E010" "External '${_ext}' not defined in externals block")
            endif()
            
            if(TARGET ${_ext})
                target_link_libraries(${_name} INTERFACE ${_ext})
                dbg(${DBG_RARE} "    Link: ${_ext} (external)" ID LIBRARIES)
            else()
                dbg(${DBG_RARE} "    External pending: ${_ext}" ID LIBRARIES)
            endif()
        endforeach()
        
        # Version as target property
        if(NOT "${_version}" STREQUAL "")
            set_target_properties(${_name} PROPERTIES
                VERSION "${_version}"
            )
        endif()
        
        return()
    endif()
    
    # --------------------------------------------------------------------------
    # Validate Source Directory (for STATIC/SHARED)
    # --------------------------------------------------------------------------
    
    set(_src_dir "${CMAKE_SOURCE_DIR}/${_path}")
    
    if(NOT EXISTS "${_src_dir}")
        cmake_fatal("E108" "Library '${_name}': Source path does not exist: ${_path}")
    endif()
    
    # --------------------------------------------------------------------------
    # Collect Sources (via SourceCollect.cmake)
    # --------------------------------------------------------------------------
    
    # Mode is determined by SOLUTION_SOURCE_MODE (explicit/glob/auto)
    collect_sources(
        ${_name}
        "${_src_dir}"
        _sources
        _headers
        _extras
        _modules
        _includes
    )
    
    if(NOT _sources)
        cmake_warn("W113" "Library '${_name}': No source files found in ${_path}")
    endif()
    
    # --------------------------------------------------------------------------
    # Create Library Target
    # --------------------------------------------------------------------------
    
    add_library(${_name} ${_type} ${_sources} ${_headers} ${_extras} ${_modules})
    
    dbg(${DBG_RARE} "    add_library(${_name} ${_type})" ID LIBRARIES)
    dbg(${DBG_RARE} "    Sources: ${_sources}" ID LIBRARIES)
    
    # --------------------------------------------------------------------------
    # Include Directories
    # --------------------------------------------------------------------------
    
    # Private: source directory
    target_include_directories(${_name} PRIVATE "${_src_dir}")
    
    # Additional includes from Source.cmake
    foreach(_inc IN LISTS _includes)
        if(IS_ABSOLUTE "${_inc}")
            target_include_directories(${_name} PRIVATE "${_inc}")
        else()
            target_include_directories(${_name} PRIVATE "${_src_dir}/${_inc}")
        endif()
    endforeach()
    
    # Public: public_headers if defined
    if(NOT "${_public_headers}" STREQUAL "")
        target_include_directories(${_name} PUBLIC
            "${CMAKE_SOURCE_DIR}/${_public_headers}"
        )
        dbg(${DBG_RARE} "    Public Include: ${_public_headers}" ID LIBRARIES)
        # Read by Packages.cmake ("headers_of")
        set_target_properties(${_name} PROPERTIES
            CRAFT_PUBLIC_HEADERS_DIR "${CMAKE_SOURCE_DIR}/${_public_headers}"
        )
    endif()

    # Additionally: If there is a pch/ subdirectory
    if(EXISTS "${_src_dir}/pch")
        target_include_directories(${_name} PRIVATE "${_src_dir}/pch")
    endif()
    
    # --------------------------------------------------------------------------
    # Precompiled Headers
    # --------------------------------------------------------------------------
    
    set(_pch_found_path "")
    if(_pch_enabled)

        # If custom path specified, use it (relative to CMAKE_SOURCE_DIR/projects/)
        if(NOT "${_pch_custom_path}" STREQUAL "")
            set(_custom_full_path "${CMAKE_SOURCE_DIR}/projects/${_pch_custom_path}/${_pch_header}")
            if(EXISTS "${_custom_full_path}")
                set(_pch_found_path "${_custom_full_path}")
            endif()
        else()
            # Search priority: 1. pch/, 2. src/, 3. root
            if(EXISTS "${_src_dir}/pch/${_pch_header}")
                set(_pch_found_path "${_src_dir}/pch/${_pch_header}")
            elseif(EXISTS "${_src_dir}/${_pch_header}")
                set(_pch_found_path "${_src_dir}/${_pch_header}")
            elseif(EXISTS "${CMAKE_SOURCE_DIR}/${_path}/${_pch_header}")
                set(_pch_found_path "${CMAKE_SOURCE_DIR}/${_path}/${_pch_header}")
            endif()
        endif()
        
        if(_pch_found_path)
            target_precompile_headers(${_name} PRIVATE "${_pch_found_path}")
            dbg(${DBG_RARE} "    PCH: ${_pch_found_path}" ID LIBRARIES)
        else()
            cmake_warn("W114" "Library '${_name}': PCH enabled but '${_pch_header}' not found in pch/, src/, or root")
        endif()
    endif()
    
    # --------------------------------------------------------------------------
    # Internal Dependencies (other Libraries)
    # --------------------------------------------------------------------------
    
    foreach(_dep IN LISTS _dependencies)
        if(TARGET ${_dep})
            target_link_libraries(${_name} PUBLIC ${_dep})
            dbg(${DBG_RARE} "    Link: ${_dep} (internal)" ID LIBRARIES)
        else()
            cmake_fatal("E101" "Dependency '${_dep}' for '${_name}' does not exist")
        endif()
    endforeach()
    
    # --------------------------------------------------------------------------
    # External Dependencies (via Orchestrator)
    # --------------------------------------------------------------------------
    
    foreach(_ext IN LISTS _externals)
        # Check if external is defined in central block
        get_property(_externals_json GLOBAL PROPERTY SOLUTION_EXTERNALS_JSON)
        _json_has_key("${_externals_json}" "${_ext}" _ext_defined)
        
        if(NOT _ext_defined)
            cmake_fatal("E010" "External '${_ext}' not defined in externals block")
        endif()
        
        # Get options for this external from the target's external_options
        set(_ext_opts "{}")
        if(NOT "${_external_options}" STREQUAL "")
            _json_has_key("${_external_options}" "${_ext}" _has_ext_opts)
            if(_has_ext_opts)
                _json_get_object("${_external_options}" "${_ext}" _ext_opts)
            endif()
        endif()
        
        # Apply external via Orchestrator; what it adds to the target is
        # recorded for source packages (SourcePackage.cmake)
        _craft_target_snapshot(${_name} _before)
        apply_external_to_target("${_name}" "${_ext}" "${_ext_opts}")
        _craft_record_external_effect(${_name} "${_ext}" _before)

        dbg(${DBG_RARE} "    External: ${_ext} applied" ID LIBRARIES)
    endforeach()

    # --------------------------------------------------------------------------
    # Translations (<Target>_TRANSLATIONS in Source.cmake)
    # --------------------------------------------------------------------------

    _craft_apply_translations(${_name})

    # --------------------------------------------------------------------------
    # Preprocessor Definitions
    # --------------------------------------------------------------------------

    if(_defines)
        target_compile_definitions(${_name} PRIVATE ${_defines})
        dbg(${DBG_RARE} "    Defines: ${_defines}" ID LIBRARIES)
    endif()

    # --------------------------------------------------------------------------
    # Output Name (file name differs from the target name)
    # --------------------------------------------------------------------------

    if(NOT "${_output_name}" STREQUAL "")
        set_target_properties(${_name} PROPERTIES
            OUTPUT_NAME "${_output_name}"
        )
        dbg(${DBG_RARE} "    Output Name: ${_output_name}" ID LIBRARIES)
    endif()

    # --------------------------------------------------------------------------
    # Apply Standard Modules
    # --------------------------------------------------------------------------

    # Warnings (from Warnings.cmake)
    apply_warnings(${_name})
    
    # Compiler options (from CompilerOptions.cmake)
    apply_compiler_options(${_name})

    # Compile options of this library - after the defaults above, so a switch
    # of the library overrides a CMakeCraft default (MSVC: the later /fp: wins)
    if(_compile_options)
        target_compile_options(${_name} PRIVATE ${_compile_options})
        dbg(${DBG_RARE} "    Compile Options: ${_compile_options}" ID LIBRARIES)
    endif()

    # Output directories (from OutputDirs.cmake)
    setup_output_dirs(${_name})
    
    # --------------------------------------------------------------------------
    # Version as Target Property
    # --------------------------------------------------------------------------
    
    if(NOT "${_version}" STREQUAL "")
        set_target_properties(${_name} PROPERTIES
            VERSION "${_version}"
        )
    endif()
    
    # --------------------------------------------------------------------------
    # SHARED Library: Set SOVERSION
    # --------------------------------------------------------------------------
    
    if(_type STREQUAL "SHARED" AND NOT "${_version}" STREQUAL "")
        # Extract major version for SOVERSION
        string(REGEX MATCH "^([0-9]+)" _major_version "${_version}")
        if(_major_version)
            set_target_properties(${_name} PROPERTIES
                SOVERSION "${_major_version}"
            )
        endif()
    endif()

    # --------------------------------------------------------------------------
    # Description for a source package (read by SourcePackage.cmake)
    # --------------------------------------------------------------------------

    set(_private_includes "${_src_dir}")
    foreach(_inc IN LISTS _includes)
        if(IS_ABSOLUTE "${_inc}")
            list(APPEND _private_includes "${_inc}")
        else()
            list(APPEND _private_includes "${_src_dir}/${_inc}")
        endif()
    endforeach()
    if(EXISTS "${_src_dir}/pch")
        list(APPEND _private_includes "${_src_dir}/pch")
    endif()

    set_target_properties(${_name} PROPERTIES
        CRAFT_LIB_SOURCE_DIR       "${_src_dir}"
        CRAFT_LIB_FILES            "${_sources};${_headers};${_extras}"
        CRAFT_LIB_MODULES          "${_modules}"
        CRAFT_LIB_PRIVATE_INCLUDES "${_private_includes}"
        CRAFT_LIB_DEFINES          "${_defines}"
        CRAFT_LIB_COMPILE_OPTIONS  "${_compile_options}"
        CRAFT_LIB_PCH              "${_pch_found_path}"
        CRAFT_LIB_DEPENDENCIES     "${_dependencies}"
        CRAFT_LIB_EXTERNALS        "${_externals}"
        CRAFT_LIB_VERSION          "${_version}"
        CRAFT_LIB_OUTPUT_NAME      "${_output_name}"
    )

endfunction()

# ============================================================================
# _craft_target_snapshot - Records the properties an external may change
# ============================================================================
#[[
    _craft_target_snapshot(TARGET_NAME PREFIX)

    Stores the current value of every property listed in
    _CRAFT_EXTERNAL_EFFECT_PROPERTIES as <PREFIX>_<PROPERTY> in the caller's
    scope (empty if unset). Paired with _craft_record_external_effect.
]]
set(_CRAFT_EXTERNAL_EFFECT_PROPERTIES
    LINK_LIBRARIES INTERFACE_LINK_LIBRARIES
    INCLUDE_DIRECTORIES INTERFACE_INCLUDE_DIRECTORIES
    INTERFACE_SYSTEM_INCLUDE_DIRECTORIES
    COMPILE_DEFINITIONS INTERFACE_COMPILE_DEFINITIONS
    COMPILE_OPTIONS INTERFACE_COMPILE_OPTIONS
    COMPILE_FEATURES INTERFACE_COMPILE_FEATURES
    LINK_OPTIONS INTERFACE_LINK_OPTIONS
    SOURCES INTERFACE_SOURCES
    PRECOMPILE_HEADERS
)

function(_craft_target_snapshot TARGET_NAME PREFIX)
    foreach(_prop IN LISTS _CRAFT_EXTERNAL_EFFECT_PROPERTIES)
        get_target_property(_value ${TARGET_NAME} ${_prop})
        if(NOT _value)
            set(_value "")
        endif()
        set(${PREFIX}_${_prop} "${_value}" PARENT_SCOPE)
    endforeach()
endfunction()

# ============================================================================
# _craft_record_external_effect - What applying an external added
# ============================================================================
#[[
    _craft_record_external_effect(TARGET_NAME EXT_NAME PREFIX)

    Compares the target with the snapshot <PREFIX>_* and stores on the
    target:
        CRAFT_EXT_<EXT>_LINKS  - entries added to LINK_LIBRARIES
        CRAFT_EXT_<EXT>_PUBLIC - entries added to INTERFACE_LINK_LIBRARIES
                                 without $<LINK_ONLY:...> (PUBLIC links)
        CRAFT_EXT_<EXT>_OTHER  - names of every other property that changed
                                 (the external touched the target directly)
]]
function(_craft_record_external_effect TARGET_NAME EXT_NAME PREFIX)
    set(_links "")
    set(_public "")
    set(_other "")

    foreach(_prop IN LISTS _CRAFT_EXTERNAL_EFFECT_PROPERTIES)
        get_target_property(_after ${TARGET_NAME} ${_prop})
        if(NOT _after)
            set(_after "")
        endif()
        set(_before "${${PREFIX}_${_prop}}")
        if("${_after}" STREQUAL "${_before}")
            continue()
        endif()

        set(_added "${_after}")
        if(NOT "${_before}" STREQUAL "")
            list(REMOVE_ITEM _added ${_before})
        endif()

        if(_prop STREQUAL "LINK_LIBRARIES")
            list(APPEND _links ${_added})
        elseif(_prop STREQUAL "INTERFACE_LINK_LIBRARIES")
            foreach(_entry IN LISTS _added)
                if(NOT _entry MATCHES "^\\$<LINK_ONLY:")
                    list(APPEND _public "${_entry}")
                endif()
            endforeach()
        else()
            list(APPEND _other ${_prop})
        endif()
    endforeach()

    set_target_properties(${TARGET_NAME} PROPERTIES
        CRAFT_EXT_${EXT_NAME}_LINKS  "${_links}"
        CRAFT_EXT_${EXT_NAME}_PUBLIC "${_public}"
        CRAFT_EXT_${EXT_NAME}_OTHER  "${_other}"
    )
endfunction()
