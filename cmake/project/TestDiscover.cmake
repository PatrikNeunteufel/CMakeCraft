# cmake/project/TestDiscover.cmake
# =================================
# Registers every test case of a test executable as its own CTest test
# ("discover": true on a test entry)
#
# Version: 1.1.1
# Date:    2026-12-26
# Status:  Release
# Author:  CMake Architecture Team
#
# Dependencies:
#   - cmake/core/Errors.cmake
#   - cmake/core/Debug.cmake
#   - cmake/project/TestDiscoverList.cmake (catch2, doctest; read by ctest)
#   - GoogleTest (CMake module, for googletest)
#
# Provides:
#   - _craft_discover_tests(TARGET FRAMEWORK TIMEOUT LABELS PARALLEL)
#
# Used by:
#   - TestCreate.cmake (tests[])
#   - AppCreate.cmake (apps[].tests.targets[])
#
# How it works:
#   The cases are listed when ctest runs (PRE_TEST), once per configuration
#   and again only when the executable is newer than the list. POST_BUILD is
#   not used: under multi-config generators it writes one list for all
#   configurations, holding the path of the executable built last.
#
#   catch2 and doctest: CMakeCraft lists the cases itself
#   (TestDiscoverList.cmake) and writes name and properties of each case
#   together - timeout, labels, RUN_SERIAL and (catch2) SKIP_RETURN_CODE 4.
#   googletest: gtest_discover_tests of CMake's GoogleTest module with
#   PROPERTIES; it keeps several labels when they are separated by "\;"
#   (measured 2026-12-16), and googletest names cannot contain ";".
#
#   Executable not built -> placeholder <Target>_NOT_BUILT, which fails.
#   Executable lists no case -> placeholder <Target>_NO_TESTS, which fails.
#   Both carry the labels of the entry, so "ctest -L <label>" reports them.
#
# Changes v1.1.1 (CMakeCraft v0.17.0):
#   - Unknown framework is E302 (was E301), as in TestCreate and AppCreate
#
# Changes v1.1.0 (CMakeCraft v0.16.1):
#   - Properties per case written with the case (catch2, doctest) or through
#     the module's PROPERTIES (googletest). v1.0.0 set them over the TEST_LIST
#     variable, which splits names at ";": such cases lost labels and timeout
#     (finding of Novaseed). Directory labels are no way out: ctest gives them
#     only to tests whose working directory is that directory.
#   - catch2 and doctest listed by CMakeCraft instead of catch_discover_tests
#     (keeps only the first of several labels) and doctest's
#     doctestAddTests.cmake (splits names at ";" into tests that select no
#     case and pass). Catch.cmake and doctestAddTests.cmake are not needed any
#     more; E307 is no longer raised.

include_guard(GLOBAL)

# ==============================================================================
# _craft_ctest_include - Include file for ctest, one per configuration
# ==============================================================================
#[[
    _craft_ctest_include(BASE CONTENT)

    Writes CONTENT (may hold generator expressions such as $<TARGET_FILE:..>)
    to <BASE>_include-<config>.cmake for every configuration, plus <BASE>.cmake
    that ctest reads (TEST_INCLUDE_FILES of this directory) and that includes
    the file of the configuration ctest runs. Single-config generators get one
    file. Multi-config without -C: nothing is included.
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
            "else()\n"
            "  message(\"No configuration for testing specified, use '-C <cfg>'.\")\n"
            "endif()\n")
    else()
        file(GENERATE OUTPUT "${BASE}_include-single.cmake" CONTENT "${CONTENT}")
        file(WRITE "${BASE}.cmake" "include(\"${BASE}_include-single.cmake\")\n")
    endif()
    set_property(DIRECTORY APPEND PROPERTY TEST_INCLUDE_FILES "${BASE}.cmake")
endfunction()

# ==============================================================================
# _craft_discover_listed - PRE_TEST discovery for catch2 and doctest
# ==============================================================================
#[[
    _craft_discover_listed(TARGET FRAMEWORK PREFIX WORKING_DIR LIST_VAR PROPERTIES LABELS)

    Writes the PRE_TEST include file: when ctest starts it runs
    TestDiscoverList.cmake (again only when the executable is newer than the
    list) and reads the tests it wrote. Placeholders as described above.
]]
function(_craft_discover_listed TARGET FRAMEWORK PREFIX WORKING_DIR LIST_VAR PROPERTIES LABELS)
    set(_base "${CMAKE_CURRENT_BINARY_DIR}/${TARGET}_discover")
    set(_tests_file "${_base}_tests.cmake")

    get_property(_multi_config GLOBAL PROPERTY GENERATOR_IS_MULTI_CONFIG)
    if(_multi_config)
        set(_tests_file "${_base}_tests-$<CONFIG>.cmake")
    endif()

    string(CONCAT _content
        "# Written by CMakeCraft (TestDiscover.cmake)\n"
        "if(EXISTS \"$<TARGET_FILE:${TARGET}>\")\n"
        "  if(NOT EXISTS \"${_tests_file}\" OR\n"
        "     NOT \"${_tests_file}\" IS_NEWER_THAN \"$<TARGET_FILE:${TARGET}>\" OR\n"
        "     NOT \"${_tests_file}\" IS_NEWER_THAN \"\${CMAKE_CURRENT_LIST_FILE}\")\n"
        "    set(TEST_FRAMEWORK [==[${FRAMEWORK}]==])\n"
        "    set(TEST_EXECUTABLE [==[$<TARGET_FILE:${TARGET}>]==])\n"
        "    set(TEST_WORKING_DIR [==[${WORKING_DIR}]==])\n"
        "    set(TEST_PROPERTIES [==[${PROPERTIES}]==])\n"
        "    set(TEST_LABELS [==[${LABELS}]==])\n"
        "    set(TEST_PREFIX [==[${PREFIX}]==])\n"
        "    set(TEST_LIST [==[${LIST_VAR}]==])\n"
        "    set(CTEST_FILE [==[${_tests_file}]==])\n"
        "    include([==[${CMAKECRAFT_DIR}/project/TestDiscoverList.cmake]==])\n"
        "  endif()\n"
        "  include(\"${_tests_file}\")\n"
        "  if(NOT ${LIST_VAR})\n"
        "    add_test(${TARGET}_NO_TESTS ${TARGET}_NO_TESTS)\n"
        "    set_tests_properties(${TARGET}_NO_TESTS PROPERTIES LABELS [==[${LABELS}]==])\n"
        "  endif()\n"
        "else()\n"
        "  add_test(${TARGET}_NOT_BUILT ${TARGET}_NOT_BUILT)\n"
        "  set_tests_properties(${TARGET}_NOT_BUILT PROPERTIES LABELS [==[${LABELS}]==])\n"
        "endif()\n")

    _craft_ctest_include("${_base}" "${_content}")
endfunction()

# ==============================================================================
# _craft_discover_gtest - PRE_TEST discovery for googletest
# ==============================================================================
#[[
    _craft_discover_gtest(TARGET PREFIX WORKING_DIR LIST_VAR PROPERTIES LABELS)

    gtest_discover_tests with all properties in PROPERTIES; labels separated
    by "\;" so the module keeps them as one list. A second include file gives
    the placeholders their labels: the module adds <Target>_NOT_BUILT without
    labels, and writes "set(<list>)" without a value when no case is listed.
]]
function(_craft_discover_gtest TARGET PREFIX WORKING_DIR LIST_VAR PROPERTIES LABELS)
    string(REPLACE ";" "\\;" _escaped_labels "${LABELS}")
    include(GoogleTest)
    gtest_discover_tests(${TARGET}
        TEST_PREFIX "${PREFIX}"
        WORKING_DIRECTORY "${WORKING_DIR}"
        TEST_LIST ${LIST_VAR}
        DISCOVERY_MODE PRE_TEST
        PROPERTIES ${PROPERTIES} LABELS "${_escaped_labels}")

    string(CONCAT _content
        "# Written by CMakeCraft (TestDiscover.cmake)\n"
        "if(NOT ${LIST_VAR})\n"
        "  if(EXISTS \"$<TARGET_FILE:${TARGET}>\")\n"
        "    add_test(${TARGET}_NO_TESTS ${TARGET}_NO_TESTS)\n"
        "    set_tests_properties(${TARGET}_NO_TESTS PROPERTIES LABELS [==[${LABELS}]==])\n"
        "  else()\n"
        "    set_tests_properties(${TARGET}_NOT_BUILT PROPERTIES LABELS [==[${LABELS}]==])\n"
        "  endif()\n"
        "endif()\n")
    _craft_ctest_include("${CMAKE_CURRENT_BINARY_DIR}/${TARGET}_discover_placeholders" "${_content}")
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

    # Single-value properties of every case
    set(_props TIMEOUT ${TIMEOUT})
    if(NOT PARALLEL)
        list(APPEND _props RUN_SERIAL TRUE)
    endif()
    if("${FRAMEWORK}" STREQUAL "catch2")
        # Catch2 v3 exits with 4 when every selected case was skipped (SKIP)
        list(APPEND _props SKIP_RETURN_CODE 4)
    endif()

    if("${FRAMEWORK}" STREQUAL "catch2" OR "${FRAMEWORK}" STREQUAL "doctest")
        _craft_discover_listed("${TARGET}" "${FRAMEWORK}" "${_prefix}" "${_working_dir}"
            "${_list_var}" "${_props}" "${LABELS}")
    elseif("${FRAMEWORK}" STREQUAL "googletest")
        _craft_discover_gtest("${TARGET}" "${_prefix}" "${_working_dir}"
            "${_list_var}" "${_props}" "${LABELS}")
    else()
        cmake_fatal("E302" "Test '${TARGET}': discover=true with unknown framework '${FRAMEWORK}'")
    endif()

    dbg(${DBG_RARE} "    CTest: cases of ${TARGET} discovered at test time (${FRAMEWORK})" ID TESTS)
endfunction()
