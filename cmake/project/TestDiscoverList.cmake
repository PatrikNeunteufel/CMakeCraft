# cmake/project/TestDiscoverList.cmake
# =====================================
# Lists the test cases of a Catch2 or doctest executable and writes one CTest
# test per case, with all its properties. Runs when ctest starts (included
# from the PRE_TEST include file that TestDiscover.cmake writes), not at
# configure time.
#
# Version: 1.0.0
# Date:    2026-12-16
# Status:  Release
# Author:  CMake Architecture Team
#
# Expected Variables (set by the include file):
#   - TEST_FRAMEWORK   - catch2 or doctest
#   - TEST_EXECUTABLE  - Path of the test executable
#   - TEST_WORKING_DIR - Working directory of every case
#   - TEST_PREFIX      - Name prefix ("<Target>: ")
#   - TEST_PROPERTIES  - Single-value test properties (NAME;VALUE;...)
#   - TEST_LABELS      - Labels of every case (list)
#   - TEST_LIST        - Variable that receives the number of cases
#   - CTEST_FILE       - File to write the tests to
#
# Used by:
#   - TestDiscover.cmake (_craft_discover_listed)
#
# Why CMakeCraft lists the cases itself (v0.16.1):
#   Name and properties of a case are written together, as bracket arguments,
#   so no list ever carries a case name. The frameworks' own scripts do not
#   allow that: Catch2's catch_discover_tests keeps only the first of several
#   labels, doctest's doctestAddTests.cmake splits names at ";" into tests that
#   select no case and pass (doctest exits with 0 when nothing is selected),
#   and a TEST_LIST variable splits names at ";" (v0.16.0, finding of
#   Novaseed). The listing format is the one those scripts read: one name per
#   line (Catch2: --list-tests --verbosity quiet; doctest: --list-test-cases,
#   framed by "====" lines and "[doctest] " lines).

if(NOT EXISTS "${TEST_EXECUTABLE}")
    message(FATAL_ERROR "Test executable '${TEST_EXECUTABLE}' does not exist")
endif()

if("${TEST_FRAMEWORK}" STREQUAL "catch2")
    set(_craft_list_args --list-tests --verbosity quiet)
elseif("${TEST_FRAMEWORK}" STREQUAL "doctest")
    set(_craft_list_args --list-test-cases)
else()
    message(FATAL_ERROR "TestDiscoverList.cmake: unknown framework '${TEST_FRAMEWORK}'")
endif()

execute_process(
    COMMAND "${TEST_EXECUTABLE}" ${_craft_list_args}
    OUTPUT_VARIABLE _craft_output
    RESULT_VARIABLE _craft_result
    WORKING_DIRECTORY "${TEST_WORKING_DIR}")
if(NOT _craft_result EQUAL 0)
    message(FATAL_ERROR
        "Error running test executable '${TEST_EXECUTABLE}' ${_craft_list_args}:\n"
        "  Result: ${_craft_result}\n"
        "  Output: ${_craft_output}\n")
endif()

# Mask what a CMake list would interpret, then split into lines
string(REPLACE ";" "@CRAFT_SEMICOLON@" _craft_output "${_craft_output}")
string(REPLACE "[" "@CRAFT_LBRACKET@" _craft_output "${_craft_output}")
string(REPLACE "]" "@CRAFT_RBRACKET@" _craft_output "${_craft_output}")
string(REPLACE "\r" "" _craft_output "${_craft_output}")
string(REPLACE "\n" ";" _craft_lines "${_craft_output}")

string(JOIN " " _craft_props ${TEST_PROPERTIES})
if(TEST_LABELS)
    string(APPEND _craft_props " LABELS [====[${TEST_LABELS}]====]")
endif()

set(_craft_script "")
set(_craft_count 0)
foreach(_craft_line IN LISTS _craft_lines)
    string(REPLACE "@CRAFT_SEMICOLON@" ";" _craft_name "${_craft_line}")
    string(REPLACE "@CRAFT_LBRACKET@" "[" _craft_name "${_craft_name}")
    string(REPLACE "@CRAFT_RBRACKET@" "]" _craft_name "${_craft_name}")

    if("${_craft_name}" STREQUAL "")
        continue()
    endif()

    if("${TEST_FRAMEWORK}" STREQUAL "catch2")
        # Catch2 test spec: "\", ",", "[" and "]" escaped with a backslash
        # (as CatchAddTests.cmake does; the backslash first)
        set(_craft_filter "${_craft_name}")
        foreach(_craft_char "\\" "," "[" "]")
            string(REPLACE "${_craft_char}" "\\${_craft_char}" _craft_filter "${_craft_filter}")
        endforeach()
    else()
        # doctest: skip the frame and summary lines of the listing
        if("${_craft_name}" MATCHES "^=+$" OR "${_craft_name}" MATCHES "^\\[doctest\\] ")
            continue()
        endif()
        # "," separates filters in --test-case; doctest takes "\," as a comma
        string(REPLACE "," "\\," _craft_filter "${_craft_name}")
        set(_craft_filter "--test-case=${_craft_filter}")
    endif()

    string(APPEND _craft_script
        "add_test([====[${TEST_PREFIX}${_craft_name}]====] [====[${TEST_EXECUTABLE}]====] [====[${_craft_filter}]====])\n"
        "set_tests_properties([====[${TEST_PREFIX}${_craft_name}]====] PROPERTIES WORKING_DIRECTORY [====[${TEST_WORKING_DIR}]====] ${_craft_props})\n")
    math(EXPR _craft_count "${_craft_count} + 1")
endforeach()

# The number of cases, so the include file can tell "no case" (0)
string(APPEND _craft_script "set(${TEST_LIST} ${_craft_count})\n")

file(WRITE "${CTEST_FILE}" "${_craft_script}")
