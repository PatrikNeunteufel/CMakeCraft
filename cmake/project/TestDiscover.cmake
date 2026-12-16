# cmake/project/TestDiscover.cmake
# =================================
# Registers every test case of a test executable as its own CTest test
# ("discover": true on a test entry)
#
# Version: 1.0.0
# Date:    2026-12-16
# Status:  Release
# Author:  CMake Architecture Team
#
# Dependencies:
#   - cmake/core/Errors.cmake
#   - cmake/core/Debug.cmake
#   - GoogleTest (CMake module, for googletest)
#   - Catch.cmake from the catch2 external (for catch2)
#   - doctestAddTests.cmake from the doctest external (for doctest)
#
# Provides:
#   - _craft_discover_tests(TARGET FRAMEWORK TIMEOUT LABELS PARALLEL)
#
# Used by:
#   - TestCreate.cmake (tests[])
#   - AppCreate.cmake (apps[].tests.targets[])
#
# How it works:
#   The cases are listed when ctest runs (DISCOVERY_MODE PRE_TEST), once per
#   configuration and again only when the executable is newer than the list.
#   POST_BUILD is not used: under multi-config generators it writes one list
#   for all configurations, holding the path of the executable built last.
#
#   Timeout, labels, serial execution and (catch2) SKIP_RETURN_CODE 4 are not
#   handed to the frameworks' PROPERTIES option: their scripts split list
#   values, so LABELS "unit;fast" would arrive as "LABELS unit fast". A second
#   include file, read by ctest after the list, sets them on the variable
#   TEST_LIST names.
#
#   Executable not built -> placeholder <Target>_NOT_BUILT, which fails.
#   Executable lists no case -> placeholder <Target>_NO_TESTS, which fails.
#   Both carry the labels of the entry, so "ctest -L <label>" reports them.

include_guard(GLOBAL)

# ==============================================================================
# _craft_external_root - Root directory of a fetched or local external
# ==============================================================================
#[[
    _craft_external_root(EXT_NAME OUT_VAR)

    Sets OUT_VAR to the source directory of a fetched external or the root of
    a local one; empty if the external is neither (system external, unknown).
]]
function(_craft_external_root EXT_NAME OUT_VAR)
    get_property(_root GLOBAL PROPERTY EXTERNAL_${EXT_NAME}_SOURCE_DIR)
    if("${_root}" STREQUAL "")
        get_property(_root GLOBAL PROPERTY EXTERNAL_${EXT_NAME}_PATH)
    endif()
    set(${OUT_VAR} "${_root}" PARENT_SCOPE)
endfunction()

# ==============================================================================
# _craft_find_discover_script - First existing file of a list of candidates
# ==============================================================================
#[[
    _craft_find_discover_script(TARGET FRAMEWORK FILE_NAME OUT_VAR DIR...)

    Looks for FILE_NAME in the given directories (in order) and sets OUT_VAR to
    the first hit. None found -> E307 with every directory searched.
]]
function(_craft_find_discover_script TARGET FRAMEWORK FILE_NAME OUT_VAR)
    set(_searched "")
    foreach(_dir IN LISTS ARGN)
        if("${_dir}" STREQUAL "")
            continue()
        endif()
        if(EXISTS "${_dir}/${FILE_NAME}")
            set(${OUT_VAR} "${_dir}/${FILE_NAME}" PARENT_SCOPE)
            return()
        endif()
        list(APPEND _searched "${_dir}")
    endforeach()
    list(JOIN _searched "\n  " _searched_text)
    cmake_fatal("E307" "Test '${TARGET}': discover=true needs ${FILE_NAME} of the ${FRAMEWORK} external, searched:\n  ${_searched_text}")
endfunction()

# ==============================================================================
# _craft_ctest_include - Include file for ctest, one per configuration
# ==============================================================================
#[[
    _craft_ctest_include(BASE CONTENT)

    Writes CONTENT (may hold generator expressions such as $<TARGET_FILE:..>)
    to <BASE>_include-<config>.cmake for every configuration, plus <BASE>.cmake
    that ctest reads (TEST_INCLUDE_FILES of this directory) and that includes
    the file of the configuration ctest runs. Single-config generators get one
    file. Multi-config without -C: nothing is included (Catch2 and GoogleTest
    already print a hint).
]]
function(_craft_ctest_include BASE CONTENT)
    get_property(_multi_config GLOBAL PROPERTY GENERATOR_IS_MULTI_CONFIG)
    if(_multi_config)
        foreach(_config IN LISTS CMAKE_CONFIGURATION_TYPES)
            file(GENERATE OUTPUT "${BASE}_include-${_config}.cmake"
                CONTENT "${CONTENT}" CONDITION $<CONFIG:${_config}>)
        endforeach()
        file(WRITE "${BASE}.cmake"
            "if(CTEST_CONFIGURATION_TYPE)\n"
            "  include(\"${BASE}_include-\${CTEST_CONFIGURATION_TYPE}.cmake\")\n"
            "endif()\n")
    else()
        file(GENERATE OUTPUT "${BASE}_include-single.cmake" CONTENT "${CONTENT}")
        file(WRITE "${BASE}.cmake" "include(\"${BASE}_include-single.cmake\")\n")
    endif()
    set_property(DIRECTORY APPEND PROPERTY TEST_INCLUDE_FILES "${BASE}.cmake")
endfunction()

# ==============================================================================
# _craft_discover_doctest - PRE_TEST discovery for doctest
# ==============================================================================
#[[
    _craft_discover_doctest(TARGET PREFIX WORKING_DIR LIST_VAR SCRIPT)

    doctest's own doctest_discover_tests() only knows POST_BUILD. This writes
    the PRE_TEST include file the way Catch.cmake and GoogleTest.cmake do and
    runs doctest's doctestAddTests.cmake from it when ctest starts.
]]
function(_craft_discover_doctest TARGET PREFIX WORKING_DIR LIST_VAR SCRIPT)
    set(_base "${CMAKE_CURRENT_BINARY_DIR}/${TARGET}_doctest")
    set(_tests_file "${_base}_tests.cmake")

    get_property(_multi_config GLOBAL PROPERTY GENERATOR_IS_MULTI_CONFIG)
    if(_multi_config)
        set(_tests_file "${_base}_tests-$<CONFIG>.cmake")
    endif()

    string(CONCAT _content
        "if(EXISTS \"$<TARGET_FILE:${TARGET}>\")\n"
        "  if(NOT EXISTS \"${_tests_file}\" OR\n"
        "     NOT \"${_tests_file}\" IS_NEWER_THAN \"$<TARGET_FILE:${TARGET}>\" OR\n"
        "     NOT \"${_tests_file}\" IS_NEWER_THAN \"\${CMAKE_CURRENT_LIST_FILE}\")\n"
        "    set(TEST_TARGET [==[${TARGET}]==])\n"
        "    set(TEST_EXECUTABLE [==[$<TARGET_FILE:${TARGET}>]==])\n"
        "    set(TEST_EXECUTOR \"\")\n"
        "    set(TEST_WORKING_DIR [==[${WORKING_DIR}]==])\n"
        "    set(TEST_SPEC \"\")\n"
        "    set(TEST_EXTRA_ARGS \"\")\n"
        "    set(TEST_PROPERTIES \"\")\n"
        "    set(TEST_ADD_LABELS 0)\n"
        "    set(TEST_PREFIX [==[${PREFIX}]==])\n"
        "    set(TEST_SUFFIX \"\")\n"
        "    set(TEST_LIST [==[${LIST_VAR}]==])\n"
        "    set(TEST_JUNIT_OUTPUT_DIR \"\")\n"
        "    set(CTEST_FILE [==[${_tests_file}]==])\n"
        "    include([==[${SCRIPT}]==])\n"
        "  endif()\n"
        "  include(\"${_tests_file}\")\n"
        "else()\n"
        "  add_test(${TARGET}_NOT_BUILT ${TARGET}_NOT_BUILT)\n"
        "endif()\n")

    _craft_ctest_include("${_base}" "${_content}")
endfunction()

# ==============================================================================
# _craft_discover_tests - Main Function
# ==============================================================================
#[[
    _craft_discover_tests(TARGET FRAMEWORK TIMEOUT LABELS PARALLEL)

    Registers each test case of TARGET as CTest test "<TARGET>: <case>".

    Parameters:
        TARGET    - Test executable target
        FRAMEWORK - catch2, googletest or doctest
        TIMEOUT   - Timeout per case in seconds
        LABELS    - CTest labels for every case (semicolon-separated)
        PARALLEL  - FALSE -> RUN_SERIAL on every case
]]
function(_craft_discover_tests TARGET FRAMEWORK TIMEOUT LABELS PARALLEL)
    set(_prefix "${TARGET}: ")
    set(_working_dir "${CMAKE_BINARY_DIR}")
    string(MAKE_C_IDENTIFIER "CRAFT_DISCOVERED_${TARGET}" _list_var)

    if("${FRAMEWORK}" STREQUAL "catch2")
        _craft_external_root(catch2 _root)
        set(_dirs "")
        if(NOT "${_root}" STREQUAL "")
            list(APPEND _dirs "${_root}/extras")
        endif()
        if(Catch2_DIR)
            list(APPEND _dirs "${Catch2_DIR}")
        endif()
        _craft_find_discover_script("${TARGET}" catch2 "Catch.cmake" _script ${_dirs})
        include("${_script}")
        catch_discover_tests(${TARGET}
            TEST_PREFIX "${_prefix}"
            WORKING_DIRECTORY "${_working_dir}"
            TEST_LIST ${_list_var}
            DISCOVERY_MODE PRE_TEST)

    elseif("${FRAMEWORK}" STREQUAL "googletest")
        include(GoogleTest)
        gtest_discover_tests(${TARGET}
            TEST_PREFIX "${_prefix}"
            WORKING_DIRECTORY "${_working_dir}"
            TEST_LIST ${_list_var}
            DISCOVERY_MODE PRE_TEST)

    elseif("${FRAMEWORK}" STREQUAL "doctest")
        _craft_external_root(doctest _root)
        set(_dirs "")
        if(NOT "${_root}" STREQUAL "")
            list(APPEND _dirs "${_root}/scripts/cmake" "${_root}/cmake" "${_root}")
        endif()
        _craft_find_discover_script("${TARGET}" doctest "doctestAddTests.cmake" _script ${_dirs})
        _craft_discover_doctest("${TARGET}" "${_prefix}" "${_working_dir}" "${_list_var}" "${_script}")

    else()
        cmake_fatal("E301" "Test '${TARGET}': discover=true with unknown framework '${FRAMEWORK}'")
    endif()

    # --------------------------------------------------------------------------
    # Properties per case, read by ctest after the list of cases
    # --------------------------------------------------------------------------

    set(_props "TIMEOUT ${TIMEOUT}")
    string(APPEND _props " LABELS [==[${LABELS}]==]")
    if(NOT PARALLEL)
        string(APPEND _props " RUN_SERIAL TRUE")
    endif()
    if("${FRAMEWORK}" STREQUAL "catch2")
        # Catch2 v3 exits with 4 when every selected case was skipped (SKIP)
        string(APPEND _props " SKIP_RETURN_CODE 4")
    endif()

    # The frameworks write "set(<list>)" without a value when the executable
    # lists no case, which unsets the variable: whether the executable exists
    # tells "no case" from "not built"
    string(CONCAT _content
        "# Written by CMakeCraft (TestDiscover.cmake) - properties per test case\n"
        "if(${_list_var})\n"
        "  set_tests_properties(\${${_list_var}} PROPERTIES ${_props})\n"
        "elseif(EXISTS \"$<TARGET_FILE:${TARGET}>\")\n"
        "  add_test(${TARGET}_NO_TESTS ${TARGET}_NO_TESTS)\n"
        "  set_tests_properties(${TARGET}_NO_TESTS PROPERTIES LABELS [==[${LABELS}]==])\n"
        "else()\n"
        "  set_tests_properties(${TARGET}_NOT_BUILT PROPERTIES LABELS [==[${LABELS}]==])\n"
        "endif()\n")
    _craft_ctest_include("${CMAKE_CURRENT_BINARY_DIR}/${TARGET}_craft_properties" "${_content}")

    dbg(${DBG_RARE} "    CTest: cases of ${TARGET} discovered at test time (${FRAMEWORK})" ID TESTS)
endfunction()
