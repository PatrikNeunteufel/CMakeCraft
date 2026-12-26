# cmake/core/Validation.cmake
# ============================
# JSON schema validation for Solution.json and Externals
#
# Version: 1.1.0
# Date:    2026-12-26
# Status:  Release
# Author:  CMake Architecture Team
#
# Dependencies:
#   - Errors.cmake (cmake_fatal, cmake_warn)
#   - Json.cmake (_json_* functions)
#
# Provides:
#   - validate_external_source()        - Exactly one source field (incl. system)
#   - validate_required_fields()        - Check required fields
#   - validate_fetched_external()       - Check tag/branch/commit
#   - validate_local_external()         - Include.cmake exists
#   - validate_solution_schema()        - Check schema version
#   - validate_solution_types()         - Types of arrays, objects and paths
#   - _json_get_path_or_default()       - Read an optional path field
#   - validate_local_external_include() - Best practice checks
#
# Phase 9 Changes:
#   - Added 'system' to source fields in validate_external_source()
#   - Added E502 validation: system: true requires 'package' field
#
# Used by:
#   - Solution.cmake
#   - Orchestrator.cmake
#   - system/Handler.cmake
#   - LibraryCollect.cmake, ExecutableCollect.cmake, TestCollect.cmake,
#     AppCollect.cmake
#
# Changes v1.1.0 (CMakeCraft v0.20.0):
#   - validate_solution_types(): every array, object and path field of
#     Solution.json must have its type (E004). Before, a wrong type read as
#     "not there": "dependencies": "CoreLib" dropped the dependency
#   - _json_get_path_or_default(): a path given but empty is E001

include_guard(GLOBAL)

# ============================================================================
# validate_external_source - Check for exactly one source field
# ============================================================================
#[[
    validate_external_source(EXT_NAME EXT_JSON)
    
    Validates that an external has exactly one source field.
    
    Parameters:
        EXT_NAME - Mandatory: Name of the external
        EXT_JSON - Mandatory: JSON string of the external object
    
    Allowed source fields:
        system, path, git, archive, vcpkg, conan, find_package
    
    Errors:
        E012 - no source field present
        E012 - multiple source fields present
        E502 - system: true but 'package' field missing
    
    Example:
        validate_external_source("bass" "${_ext_json}")
        validate_external_source("qt6" "{\"system\":true,\"package\":\"Qt6\"}")
]]
function(validate_external_source EXT_NAME EXT_JSON)
    # Source fields - system added for Phase 9
    set(_source_fields "system;path;git;archive;vcpkg;conan;find_package")
    set(_found_count 0)
    set(_found_fields "")
    
    foreach(_field IN LISTS _source_fields)
        _json_has_key("${EXT_JSON}" "${_field}" _has)
        if(_has)
            math(EXPR _found_count "${_found_count} + 1")
            list(APPEND _found_fields "${_field}")
        endif()
    endforeach()
    
    if(_found_count EQUAL 0)
        cmake_fatal("E012" 
            "External '${EXT_NAME}': No source field specified.\n"
            "  Required: one of 'system', 'git', 'path', or 'archive'\n"
            "  Examples:\n"
            "    Local:   { \"path\": \"externals/${EXT_NAME}\" }\n"
            "    Fetched: { \"git\": \"https://...\", \"tag\": \"v1.0\" }\n"
            "    System:  { \"system\": true, \"package\": \"PackageName\" }\n"
            "    Archive: { \"archive\": true, \"pin\": \"${EXT_NAME}.pin\" }"
        )
    elseif(_found_count GREATER 1)
        cmake_fatal("E012" 
            "External '${EXT_NAME}': Multiple source fields specified: ${_found_fields}\n"
            "  Only one source field is allowed."
        )
    endif()
    
    # Additional validation for system externals
    if("system" IN_LIST _found_fields)
        _json_get_bool_or_default("${EXT_JSON}" "system" FALSE _is_system)
        if(_is_system)
            _json_has_key("${EXT_JSON}" "package" _has_package)
            if(NOT _has_package)
                cmake_fatal("E502" 
                    "System external '${EXT_NAME}': 'package' field is required.\n"
                    "  Example: { \"system\": true, \"package\": \"Qt6\" }"
                )
            endif()
        endif()
    endif()
endfunction()

# ============================================================================
# validate_required_fields - Check required fields of an entity
# ============================================================================
#[[
    validate_required_fields(JSON_STRING ENTITY_TYPE ENTITY_NAME FIELDS field1 [field2...])
    
    Validates that all specified required fields exist.
    
    Parameters:
        JSON_STRING - Mandatory: JSON object as string
        ENTITY_TYPE - Mandatory: Type for error message (e.g. "Executable")
        ENTITY_NAME - Mandatory: Name for error message
        FIELDS      - Mandatory: List of required fields
    
    Errors:
        E001 - if a required field is missing
    
    Example:
        validate_required_fields("${_json}" "Executable" "MyApp" FIELDS name path)
]]
function(validate_required_fields JSON_STRING ENTITY_TYPE ENTITY_NAME)
    cmake_parse_arguments(ARG "" "" "FIELDS" ${ARGN})
    
    foreach(_field IN LISTS ARG_FIELDS)
        _json_has_key("${JSON_STRING}" "${_field}" _has)
        if(NOT _has)
            cmake_fatal("E001" "${ENTITY_TYPE} '${ENTITY_NAME}': Required field '${_field}' missing")
        endif()
    endforeach()
endfunction()

# ============================================================================
# validate_fetched_external - Fetched external needs version
# ============================================================================
#[[
    validate_fetched_external(EXT_NAME EXT_JSON)
    
    Validates that a fetched external has a version specifier.
    
    Parameters:
        EXT_NAME - Mandatory: Name of the external
        EXT_JSON - Mandatory: JSON string of the external object
    
    Checks for at least one of:
        tag, branch, commit
    
    Errors:
        E215 - if none present
    
    Example:
        validate_fetched_external("glfw" "${_ext_json}")
]]
function(validate_fetched_external EXT_NAME EXT_JSON)
    _json_has_key("${EXT_JSON}" "tag" _has_tag)
    _json_has_key("${EXT_JSON}" "branch" _has_branch)
    _json_has_key("${EXT_JSON}" "commit" _has_commit)
    
    if(NOT _has_tag AND NOT _has_branch AND NOT _has_commit)
        cmake_fatal("E215" "Fetched external '${EXT_NAME}': No tag/branch/commit specified")
    endif()
endfunction()

# ============================================================================
# validate_local_external - Include.cmake must exist
# ============================================================================
#[[
    validate_local_external(EXT_NAME EXT_JSON)
    
    Validates that the Include.cmake for a local external exists.
    
    Parameters:
        EXT_NAME - Mandatory: Name of the external
        EXT_JSON - Mandatory: JSON string of the external object
    
    Checks:
        - Custom "include" field or
        - Convention: ${path}/Include.cmake
    
    Errors:
        E213 - if Include.cmake not found
    
    Example:
        validate_local_external("bass" "${_ext_json}")
]]
function(validate_local_external EXT_NAME EXT_JSON)
    _json_get_string("${EXT_JSON}" "path" _ext_path)
    _json_get_string_or_default("${EXT_JSON}" "include" "${_ext_path}/Include.cmake" _include)
    
    set(_full_path "${CMAKE_SOURCE_DIR}/${_include}")
    
    if(NOT EXISTS "${_full_path}")
        cmake_fatal("E213" "Local external '${EXT_NAME}': Include.cmake not found at ${_full_path}")
    endif()
endfunction()

# ============================================================================
# validate_solution_types - Types of arrays, objects and paths
# ============================================================================
# One table per kind of object, "<key>:<type>[:<table of the content>]".
#   ARRAY, OBJECT, STRING - JSON type; OBJECT may name a table
#   LIST                  - array of objects, each checked against the table
#   MAP                   - object with free keys, every value is an object
# Alternatives are separated by "|". Add every new array, object or path field
# here; selftest phase 7 compares the tables with what the modules read.

set(_SOLUTION_TYPES_root
    "solution:OBJECT:solution" "settings:OBJECT:settings"
    "documentation:OBJECT:documentation" "externalsPolicy:OBJECT"
    "externals:MAP:external" "libraries:LIST:library"
    "executables:LIST:executable" "tests:LIST:test" "apps:LIST:app"
    "packages:LIST:package")
set(_SOLUTION_TYPES_solution "version:STRING|OBJECT" "authors:ARRAY")
set(_SOLUTION_TYPES_settings
    "standards:OBJECT" "defaults:OBJECT" "sources:OBJECT" "msvc:OBJECT")
set(_SOLUTION_TYPES_documentation "doxygen:OBJECT:doxygen")
set(_SOLUTION_TYPES_doxygen "doxyfile:STRING")
set(_SOLUTION_TYPES_external
    "path:STRING" "include:STRING" "hooks:OBJECT" "platforms:ARRAY"
    "components:ARRAY" "hints:ARRAY" "include_dirs:ARRAY"
    "runtime:OBJECT:runtime")
set(_SOLUTION_TYPES_runtime "files:ARRAY" "dirs:ARRAY")
set(_SOLUTION_TYPES_library
    "path:STRING" "public_headers:STRING" "dependencies:ARRAY"
    "externals:ARRAY" "external_options:MAP" "defines:ARRAY"
    "compile_options:ARRAY" "pch:OBJECT:pch")
set(_SOLUTION_TYPES_executable
    "path:STRING" "dependencies:ARRAY" "externals:ARRAY"
    "external_options:MAP" "platforms:ARRAY" "defines:ARRAY"
    "compile_options:ARRAY" "link_options:ARRAY" "pch:OBJECT:pch")
set(_SOLUTION_TYPES_test
    "path:STRING" "dependencies:ARRAY" "externals:ARRAY"
    "external_options:MAP" "labels:ARRAY" "platforms:ARRAY" "defines:ARRAY"
    "compile_options:ARRAY" "exclude_sources:ARRAY")
set(_SOLUTION_TYPES_app
    "path:STRING" "platforms:ARRAY" "core:OBJECT:app_part"
    "runner:OBJECT:app_part" "pch:OBJECT:pch" "tests:OBJECT:app_tests")
set(_SOLUTION_TYPES_app_part
    "dependencies:ARRAY" "externals:ARRAY" "external_options:MAP")
set(_SOLUTION_TYPES_app_tests "targets:LIST:app_test")
set(_SOLUTION_TYPES_app_test
    "path:STRING" "labels:ARRAY" "dependencies:ARRAY" "externals:ARRAY"
    "external_options:MAP" "compile_options:ARRAY")
set(_SOLUTION_TYPES_pch "path:STRING")
set(_SOLUTION_TYPES_package "contents:LIST:content" "version_file:STRING")
set(_SOLUTION_TYPES_content
    "from:STRING" "headers_of:STRING" "binary_of:STRING"
    "output_dir_of:STRING" "files:ARRAY" "exclude:ARRAY")

#[[
    validate_solution_types(SOLUTION_JSON)

    Checks the type of every array, object and path field. The helpers of
    Json.cmake return "nothing there" for a wrong type, so without this check
    the field would be dropped without a message.

    Parameters:
        SOLUTION_JSON - Mandatory: JSON string of the whole Solution.json

    Errors:
        E004 - wrong type, null included; names the place in the file:
               libraries[1].dependencies must be an array, got string

    Example:
        validate_solution_types("${_solution_json_raw}")
]]
function(validate_solution_types SOLUTION_JSON)
    _validate_object_types("${SOLUTION_JSON}" "" root)
endfunction()

# WHERE: place of the object in the file with a trailing ".", or empty
function(_validate_object_types JSON_STRING WHERE TABLE)
    foreach(_spec IN LISTS _SOLUTION_TYPES_${TABLE})
        string(REPLACE ":" ";" _spec "${_spec}")
        list(GET _spec 0 _key)
        list(GET _spec 1 _kind)
        set(_child "")
        list(LENGTH _spec _spec_length)
        if(_spec_length GREATER 2)
            list(GET _spec 2 _child)
        endif()

        _json_get_type("${JSON_STRING}" "${_key}" _type)
        if("${_type}" STREQUAL "")
            continue()
        endif()

        string(REPLACE "LIST" "ARRAY" _allowed "${_kind}")
        string(REPLACE "MAP" "OBJECT" _allowed "${_allowed}")
        _require_type("${WHERE}${_key}" "${_type}" "${_allowed}")

        if("${_kind}" MATCHES "^(LIST|MAP)$")
            _validate_entry_types("${JSON_STRING}" "${_key}" "${WHERE}${_key}" ${_kind} "${_child}")
        elseif(NOT "${_child}" STREQUAL "")
            _json_get_object("${JSON_STRING}" "${_key}" _object)
            _validate_object_types("${_object}" "${WHERE}${_key}." ${_child})
        endif()
    endforeach()
endfunction()

# Entries of a LIST or MAP; TABLE may be empty
function(_validate_entry_types JSON_STRING KEY WHERE KIND TABLE)
    string(JSON _count LENGTH "${JSON_STRING}" "${KEY}")
    if(_count EQUAL 0)
        return()
    endif()
    math(EXPR _last "${_count} - 1")
    foreach(_index RANGE 0 ${_last})
        if("${KIND}" STREQUAL "MAP")
            string(JSON _entry MEMBER "${JSON_STRING}" "${KEY}" ${_index})
            set(_place "${WHERE}.${_entry}")
        else()
            set(_entry ${_index})
            set(_place "${WHERE}[${_index}]")
        endif()
        string(JSON _type TYPE "${JSON_STRING}" "${KEY}" "${_entry}")
        _require_type("${_place}" "${_type}" "OBJECT")
        if(NOT "${TABLE}" STREQUAL "")
            string(JSON _object GET "${JSON_STRING}" "${KEY}" "${_entry}")
            _validate_object_types("${_object}" "${_place}." ${TABLE})
        endif()
    endforeach()
endfunction()

# ALLOWED: JSON types separated by "|"
function(_require_type PLACE TYPE ALLOWED)
    if("${TYPE}" MATCHES "^(${ALLOWED})$")
        return()
    endif()
    string(REPLACE "|" " or " _wanted "${ALLOWED}")
    string(REPLACE "ARRAY" "an array" _wanted "${_wanted}")
    string(REPLACE "OBJECT" "an object" _wanted "${_wanted}")
    string(REPLACE "STRING" "a string" _wanted "${_wanted}")
    string(TOLOWER "${TYPE}" _got)
    cmake_fatal("E004" "Solution.json: ${PLACE} must be ${_wanted}, got ${_got}")
endfunction()

# ============================================================================
# _json_get_path_or_default - Read an optional path field
# ============================================================================
#[[
    _json_get_path_or_default(JSON_STRING DEFAULT ENTITY OUT_VAR)

    Reads the field "path"; without the field, DEFAULT applies. A path given
    but empty is an error: it would stand for the whole project folder ("."
    says that on purpose).

    Parameters:
        JSON_STRING - Mandatory: JSON object as string
        DEFAULT     - Mandatory: path by convention
        ENTITY      - Mandatory: name for the message (e.g. "Library 'Core'")
        OUT_VAR     - Mandatory: output variable

    Errors:
        E001 - the field is there but empty

    Example:
        _json_get_path_or_default("${LIB_JSON}" "projects/libs/Core/src" "Library 'Core'" _path)
]]
function(_json_get_path_or_default JSON_STRING DEFAULT ENTITY OUT_VAR)
    _json_has_key("${JSON_STRING}" "path" _has_path)
    if(NOT _has_path)
        set(${OUT_VAR} "${DEFAULT}" PARENT_SCOPE)
        return()
    endif()
    _json_get_string("${JSON_STRING}" "path" _path)
    if("${_path}" STREQUAL "")
        cmake_fatal("E001" "${ENTITY}: 'path' field is empty")
    endif()
    set(${OUT_VAR} "${_path}" PARENT_SCOPE)
endfunction()

# ============================================================================
# validate_solution_schema - Check schema version
# ============================================================================
#[[
    validate_solution_schema(SOLUTION_JSON)
    
    Validates the schema version of Solution.json.
    
    Parameters:
        SOLUTION_JSON - Mandatory: Complete JSON string of Solution.json
    
    Warnings:
        W001 - if schemaVersion is missing
        W001 - if version < 0.1
    
    Example:
        file(READ "Solution.json" _json)
        validate_solution_schema("${_json}")
]]
function(validate_solution_schema SOLUTION_JSON)
    _json_get_string("${SOLUTION_JSON}" "schemaVersion" _schema_version)
    
    if("${_schema_version}" STREQUAL "")
        cmake_warn("W001" "Solution.json: No 'schemaVersion' field found")
        return()
    endif()
    
    # Check minimum version 0.1
    if(NOT "${_schema_version}" VERSION_GREATER_EQUAL "0.1")
        cmake_warn("W001" "Solution.json: schemaVersion < 0.1, features may be limited")
    endif()
endfunction()

# ============================================================================
# validate_local_external_include - Best practice checks for Include.cmake
# ============================================================================
#[[
    validate_local_external_include(INCLUDE_FILE EXT_NAME)
    
    Checks Include.cmake for best practices.
    
    Parameters:
        INCLUDE_FILE - Mandatory: Full path to Include.cmake
        EXT_NAME     - Mandatory: Name of the external
    
    Warnings:
        W103 - if add_executable() found (IDE clutter)
        W104 - if add_subdirectory(examples|tests|...) found
    
    Example:
        validate_local_external_include("${_include_path}" "bass")
]]
function(validate_local_external_include INCLUDE_FILE EXT_NAME)
    if(NOT EXISTS "${INCLUDE_FILE}")
        return()  # Error is thrown by validate_local_external
    endif()
    
    file(READ "${INCLUDE_FILE}" _content)
    
    # Check for add_executable (creates unnecessary IDE entries)
    string(FIND "${_content}" "add_executable" _pos)
    if(NOT _pos EQUAL -1)
        cmake_warn("W103" "Local external '${EXT_NAME}': Include.cmake creates executables (IDE clutter)")
    endif()
    
    # Check for add_subdirectory with example directories
    string(REGEX MATCH "add_subdirectory\\((examples|tests|samples|demos)" _match "${_content}")
    if(_match)
        cmake_warn("W104" "Local external '${EXT_NAME}': Include.cmake includes example directories")
    endif()
endfunction()
