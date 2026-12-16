# ==============================================================================
# Phase13.cmake – Build System Test for Test Cases Registered One by One
# ==============================================================================
#
# Test:         Phase 13
# Version:      1.1.0
# Date:         2026-12-16
# Part of:      CMake Architecture
#
# Description:
#   Tests (CMakeCraft v0.16.0, v0.16.1), "discover": true on a test entry:
#   - Before the build every discover target shows a placeholder
#     <Target>_NOT_BUILT carrying the labels of the entry
#   - catch2, googletest and doctest (tests[]) and an app test
#     (apps[].tests.targets[]) register each case as "<Target>: <case>";
#     hidden Catch2 cases ([.]) are not registered
#   - Every case carries TIMEOUT and all LABELS of its entry, RUN_SERIAL for
#     parallel=false, SKIP_RETURN_CODE 4 for catch2; a target without the
#     field stays one test, as before
#   - ctest -L / -R select the cases; a Catch2 case ending in SKIP counts as
#     skipped, not as failed
#   - An executable that lists no case shows <Target>_NO_TESTS, which fails
#   - A case with ";" in its name keeps its name, labels and timeout
#     (v0.16.1; v0.16.0 lost them, finding of Novaseed); doctest also with
#     "," and "[" in the name
#   - catch2 external without extras/Catch.cmake configures without error
#     (no framework script needed since v0.16.1; v0.16.0 raised E307)
#
#   Test names are compared with ";" as <SEMI> and "[" as <LB>: a CMake
#   list would split them.
#
#   Everything is written below <build>/phase13/. The nested project uses the
#   generator and compilers of this build and the fetch cache of this build
#   (EXTERNALS_FETCH_ROOT, offline), so catch2 and googletest are not cloned
#   again. It builds Catch2 and GoogleTest: this phase takes a few minutes.
#
# ==============================================================================

include_guard(GLOBAL)

dbg_init(ID PHASE13_TEST LEVEL ${DBG_SHOW_ALL} SWITCH ON TAG "Phase13")
dbg(${DBG_OFTEN} "=== Phase 13 Test Start ===" ID PHASE13_TEST)

set(_p13_dir "${CMAKE_BINARY_DIR}/phase13")
file(REMOVE_RECURSE "${_p13_dir}")
file(MAKE_DIRECTORY "${_p13_dir}")

# Generator, platform and compilers of this build for the nested project
set(_p13_gen_args -G "${CMAKE_GENERATOR}")
if(CMAKE_GENERATOR_PLATFORM)
    list(APPEND _p13_gen_args -A "${CMAKE_GENERATOR_PLATFORM}")
endif()
if(CMAKE_GENERATOR_TOOLSET)
    list(APPEND _p13_gen_args -T "${CMAKE_GENERATOR_TOOLSET}")
endif()
if(CMAKE_MAKE_PROGRAM)
    list(APPEND _p13_gen_args "-DCMAKE_MAKE_PROGRAM=${CMAKE_MAKE_PROGRAM}")
endif()
list(APPEND _p13_gen_args
    "-DCMAKE_CXX_COMPILER=${CMAKE_CXX_COMPILER}"
    "-DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}"
    "-DEXTERNALS_FETCH_ROOT=${EXTERNALS_FETCH_ROOT}"
    "-DEXTERNALS_OFFLINE=ON"
    "-DBUILD_TESTS=ON")
get_property(_p13_multi_config GLOBAL PROPERTY GENERATOR_IS_MULTI_CONFIG)
if(NOT _p13_multi_config)
    list(APPEND _p13_gen_args "-DCMAKE_BUILD_TYPE=Debug")
endif()

# The demo solution's doctest external carries doctest.h (doctest needs no
# scripts; the nested project gets a copy of both
set(_p13_doctest_src "${CMAKE_SOURCE_DIR}/externals/doctest")

# Writes CMakeLists.txt and Solution.json of a nested CMakeCraft consumer and
# configures it
function(_p13_configure DIR SOLUTION_JSON OUT_RESULT OUT_OUTPUT)
    file(WRITE "${DIR}/CMakeLists.txt"
        "cmake_minimum_required(VERSION 3.26)\n"
        "project(Phase13Nested LANGUAGES NONE)\n"
        "include(\"${CMAKECRAFT_ROOT}/CMakeCraft.cmake\")\n")
    file(WRITE "${DIR}/Solution.json" "${SOLUTION_JSON}")
    execute_process(
        COMMAND "${CMAKE_COMMAND}" -S "${DIR}" -B "${DIR}/build" ${_p13_gen_args}
        RESULT_VARIABLE _result
        OUTPUT_VARIABLE _output
        ERROR_VARIABLE _output)
    set(${OUT_RESULT} "${_result}" PARENT_SCOPE)
    set(${OUT_OUTPUT} "${_output}" PARENT_SCOPE)
endfunction()

# Runs ctest in the nested build (configuration Debug); ARGN = ctest arguments
function(_p13_ctest DIR OUT_RESULT OUT_OUTPUT)
    execute_process(
        COMMAND "${CMAKE_CTEST_COMMAND}" --test-dir "${DIR}/build" -C Debug ${ARGN}
        RESULT_VARIABLE _result
        OUTPUT_VARIABLE _output
        ERROR_VARIABLE _output)
    set(${OUT_RESULT} "${_result}" PARENT_SCOPE)
    set(${OUT_OUTPUT} "${_output}" PARENT_SCOPE)
endfunction()

# Sets OUT_VAR to the names of all tests ctest lists for the given arguments
function(_p13_test_names DIR OUT_VAR)
    _p13_ctest("${DIR}" _result _json --show-only=json-v1 ${ARGN})
    if(NOT _result EQUAL 0)
        cmake_fatal("ASSERT" "ctest --show-only=json-v1 ${ARGN} failed (exit ${_result}):\n${_json}")
    endif()
    set(_names "")
    string(JSON _count LENGTH "${_json}" tests)
    if(_count GREATER 0)
        math(EXPR _last "${_count} - 1")
        foreach(_i RANGE 0 ${_last})
            string(JSON _name GET "${_json}" tests ${_i} name)
            string(REPLACE ";" "<SEMI>" _name "${_name}")
            string(REPLACE "[" "<LB>" _name "${_name}")
            list(APPEND _names "${_name}")
        endforeach()
    endif()
    set(${OUT_VAR} "${_names}" PARENT_SCOPE)
endfunction()

# Sets OUT_VAR to the value of PROPERTY of test TEST (JSON text for lists,
# empty if the property is not set)
function(_p13_test_property JSON TEST PROPERTY OUT_VAR)
    set(_value "")
    string(JSON _count LENGTH "${JSON}" tests)
    math(EXPR _last "${_count} - 1")
    foreach(_i RANGE 0 ${_last})
        string(JSON _name GET "${JSON}" tests ${_i} name)
        string(REPLACE ";" "<SEMI>" _name "${_name}")
        string(REPLACE "[" "<LB>" _name "${_name}")
        if(NOT "${_name}" STREQUAL "${TEST}")
            continue()
        endif()
        string(JSON _pcount ERROR_VARIABLE _err LENGTH "${JSON}" tests ${_i} properties)
        if(_err)
            break()
        endif()
        math(EXPR _plast "${_pcount} - 1")
        foreach(_j RANGE 0 ${_plast})
            string(JSON _pname GET "${JSON}" tests ${_i} properties ${_j} name)
            if("${_pname}" STREQUAL "${PROPERTY}")
                string(JSON _value GET "${JSON}" tests ${_i} properties ${_j} value)
            endif()
        endforeach()
        break()
    endforeach()
    set(${OUT_VAR} "${_value}" PARENT_SCOPE)
endfunction()

# Fails unless every name in EXPECTED is in ACTUAL and nothing else is
function(_p13_expect_names WHAT ACTUAL EXPECTED)
    set(_missing "")
    foreach(_n IN LISTS EXPECTED)
        if(NOT "${_n}" IN_LIST ACTUAL)
            list(APPEND _missing "${_n}")
        endif()
    endforeach()
    set(_extra "")
    foreach(_n IN LISTS ACTUAL)
        if(NOT "${_n}" IN_LIST EXPECTED)
            list(APPEND _extra "${_n}")
        endif()
    endforeach()
    if(_missing OR _extra)
        list(JOIN ACTUAL "\n  " _actual_text)
        cmake_fatal("ASSERT" "${WHAT}: missing [${_missing}], unexpected [${_extra}]; listed:\n  ${_actual_text}")
    endif()
endfunction()

# ==============================================================================
# Test 1: Module loaded, required sources present
# ==============================================================================

dbg(${DBG_COMMON} "Test 1: Function, sources..." ID PHASE13_TEST)

if(NOT COMMAND _craft_discover_tests)
    cmake_fatal("ASSERT" "_craft_discover_tests() is not defined")
endif()
foreach(_p13_needed IN ITEMS
        "${EXTERNALS_FETCH_ROOT}/catch2/extras/Catch.cmake"
        "${EXTERNALS_FETCH_ROOT}/googletest/CMakeLists.txt"
        "${_p13_doctest_src}/doctest.h")
    if(NOT EXISTS "${_p13_needed}")
        cmake_fatal("ASSERT" "Phase 13 needs ${_p13_needed} (configure the demo solution once with network access)")
    endif()
endforeach()

dbg(${DBG_COMMON} "  Function defined, catch2/googletest cached, doctest.h present" ID PHASE13_TEST)

# ==============================================================================
# Nested project: three frameworks with discover, one without, one app test
# ==============================================================================

set(_p13_proj "${_p13_dir}/discover")

file(COPY "${_p13_doctest_src}/doctest.h" DESTINATION "${_p13_proj}/externals/doctest")

file(WRITE "${_p13_proj}/tests/Cat_Tests/cat.cpp" [==[
#include <catch2/catch_test_macros.hpp>

TEST_CASE("alpha passes", "[fast]") { REQUIRE(1 + 1 == 2); }
TEST_CASE("beta, with comma", "[fast]") { REQUIRE(true); }
TEST_CASE("skipped case", "[fast]") { SKIP("input file not set"); }
TEST_CASE("gamma; with semicolon", "[fast]") { REQUIRE(true); }
TEST_CASE("hidden case", "[.]") { REQUIRE(false); }
]==])
file(WRITE "${_p13_proj}/tests/Empty_Tests/empty.cpp" [==[
#include <catch2/catch_test_macros.hpp>
]==])
file(WRITE "${_p13_proj}/tests/Plain_Tests/plain.cpp" [==[
#include <catch2/catch_test_macros.hpp>

TEST_CASE("plain one") { REQUIRE(true); }
TEST_CASE("plain two") { REQUIRE(true); }
]==])
file(WRITE "${_p13_proj}/tests/G_Tests/g.cpp" [==[
#include <gtest/gtest.h>

TEST(Suite, One) { EXPECT_EQ(2, 1 + 1); }
TEST(Suite, Two) { EXPECT_TRUE(true); }
]==])
file(WRITE "${_p13_proj}/tests/D_Tests/d.cpp" [==[
#define DOCTEST_CONFIG_IMPLEMENT_WITH_MAIN
#include <doctest.h>

TEST_CASE("first") { CHECK(1 + 1 == 2); }
TEST_CASE("second") { CHECK(true); }
TEST_CASE("third; with semicolon") { CHECK(true); }
TEST_CASE("fourth, with comma") { CHECK(true); }
TEST_CASE("fifth [bracket") { CHECK(true); }
]==])
file(WRITE "${_p13_proj}/app/include/P13App/Answer.hpp" "#pragma once\nint p13_answer();\n")
file(WRITE "${_p13_proj}/app/src/Answer.cpp"
    "#include \"P13App/Answer.hpp\"\nint p13_answer() { return 42; }\n")
file(WRITE "${_p13_proj}/app/main/main.cpp"
    "#include \"P13App/Answer.hpp\"\nint main() { return p13_answer() == 42 ? 0 : 1; }\n")
file(WRITE "${_p13_proj}/app/tests/unit/AppTests/app_test.cpp" [==[
#define DOCTEST_CONFIG_IMPLEMENT_WITH_MAIN
#include <doctest.h>
#include "P13App/Answer.hpp"

TEST_CASE("answer is 42") { CHECK(p13_answer() == 42); }
]==])

_p13_configure("${_p13_proj}" [==[
{
    "schemaVersion": "1.0",
    "solution": { "name": "Phase13Nested", "version": "0.1.0" },
    "settings": { "standards": { "cxx_standard": 20 }, "sources": { "mode": "glob" } },
    "externals": {
        "catch2": { "git": "https://github.com/catchorg/Catch2.git", "tag": "v3.5.2" },
        "googletest": { "git": "https://github.com/google/googletest.git", "tag": "v1.14.0" },
        "doctest": { "path": "externals/doctest" }
    },
    "apps": [
        {
            "name": "P13App",
            "path": "app",
            "core": { "dependencies": [], "externals": [] },
            "runner": { "type": "CONSOLE", "externals": [] },
            "tests": {
                "framework": "doctest",
                "targets": [
                    { "name": "AppTests", "type": "unit", "path": "tests/unit/AppTests",
                      "timeout": 11, "labels": [ "unit", "app" ], "discover": true }
                ]
            }
        }
    ],
    "tests": [
        { "name": "Cat_Tests", "type": "unit", "framework": "catch2", "path": "tests/Cat_Tests",
          "timeout": 7, "labels": [ "unit", "fast", "cat" ], "parallel": false, "discover": true },
        { "name": "G_Tests", "type": "unit", "framework": "googletest", "path": "tests/G_Tests",
          "timeout": 8, "labels": [ "unit", "gt" ], "discover": true },
        { "name": "D_Tests", "type": "unit", "framework": "doctest", "path": "tests/D_Tests",
          "timeout": 9, "labels": [ "unit", "dt" ], "discover": true },
        { "name": "Empty_Tests", "type": "unit", "framework": "catch2", "path": "tests/Empty_Tests",
          "labels": [ "empty" ], "discover": true },
        { "name": "Plain_Tests", "type": "unit", "framework": "catch2", "path": "tests/Plain_Tests",
          "timeout": 10, "labels": [ "unit", "plain" ] }
    ]
}
]==] _p13_result _p13_output)
if(NOT _p13_result EQUAL 0)
    cmake_fatal("ASSERT" "Configure of the nested discover project failed (exit ${_p13_result}):\n${_p13_output}")
endif()

# ==============================================================================
# Test 2: Before the build: placeholders <Target>_NOT_BUILT with labels
# ==============================================================================

dbg(${DBG_COMMON} "Test 2: Placeholders before the build..." ID PHASE13_TEST)

_p13_test_names("${_p13_proj}" _p13_names -L unit)
_p13_expect_names("ctest -N -L unit before the build" "${_p13_names}"
    "Cat_Tests_NOT_BUILT;G_Tests_NOT_BUILT;D_Tests_NOT_BUILT;P13App.AppTests_NOT_BUILT;Plain_Tests")

_p13_test_names("${_p13_proj}" _p13_names -L empty)
_p13_expect_names("ctest -N -L empty before the build" "${_p13_names}" "Empty_Tests_NOT_BUILT")

dbg(${DBG_COMMON} "  Placeholders found by their labels; Plain_Tests one test" ID PHASE13_TEST)

# ==============================================================================
# Test 3: After the build: one test per case, hidden case left out
# ==============================================================================

dbg(${DBG_COMMON} "Test 3: Cases after the build (builds Catch2 and GoogleTest)..." ID PHASE13_TEST)

execute_process(
    COMMAND "${CMAKE_COMMAND}" --build "${_p13_proj}/build" --config Debug
    RESULT_VARIABLE _p13_result
    OUTPUT_VARIABLE _p13_output
    ERROR_VARIABLE _p13_output)
if(NOT _p13_result EQUAL 0)
    cmake_fatal("ASSERT" "Build of the nested discover project failed (exit ${_p13_result}):\n${_p13_output}")
endif()

_p13_test_names("${_p13_proj}" _p13_names)
_p13_expect_names("ctest -N after the build" "${_p13_names}"
    "Cat_Tests: alpha passes;Cat_Tests: beta, with comma;Cat_Tests: skipped case;Cat_Tests: gamma<SEMI> with semicolon;G_Tests: Suite.One;G_Tests: Suite.Two;D_Tests: first;D_Tests: second;D_Tests: third<SEMI> with semicolon;D_Tests: fourth, with comma;D_Tests: fifth <LB>bracket;P13App.AppTests: answer is 42;Empty_Tests_NO_TESTS;Plain_Tests")

dbg(${DBG_COMMON} "  14 tests: 4 catch2, 2 googletest, 5 doctest, 1 app test, Empty_Tests_NO_TESTS, Plain_Tests" ID PHASE13_TEST)

# ==============================================================================
# Test 4: Properties per case
# ==============================================================================

dbg(${DBG_COMMON} "Test 4: TIMEOUT, LABELS, RUN_SERIAL, SKIP_RETURN_CODE..." ID PHASE13_TEST)

_p13_ctest("${_p13_proj}" _p13_result _p13_json --show-only=json-v1)

# name | TIMEOUT | LABELS (JSON) | RUN_SERIAL | SKIP_RETURN_CODE
set(_p13_expect
    "Cat_Tests: skipped case|7|[\"unit\",\"fast\",\"cat\"]|ON|4"
    "Cat_Tests: gamma<SEMI> with semicolon|7|[\"unit\",\"fast\",\"cat\"]|ON|4"
    "D_Tests: third<SEMI> with semicolon|9|[\"unit\",\"dt\"]||"
    "G_Tests: Suite.Two|8|[\"unit\",\"gt\"]||"
    "D_Tests: second|9|[\"unit\",\"dt\"]||"
    "P13App.AppTests: answer is 42|11|[\"P13App\",\"unit\",\"app\"]||"
    "Plain_Tests|10|[\"unit\",\"plain\"]||")
foreach(_p13_row IN LISTS _p13_expect)
    string(REPLACE "|" ";" _p13_fields "${_p13_row}")
    list(GET _p13_fields 0 _p13_test)
    list(GET _p13_fields 1 _p13_want_timeout)
    list(GET _p13_fields 2 _p13_want_labels)
    list(GET _p13_fields 3 _p13_want_serial)
    list(GET _p13_fields 4 _p13_want_skip)

    _p13_test_property("${_p13_json}" "${_p13_test}" TIMEOUT _p13_timeout)
    _p13_test_property("${_p13_json}" "${_p13_test}" LABELS _p13_labels)
    _p13_test_property("${_p13_json}" "${_p13_test}" RUN_SERIAL _p13_serial)
    _p13_test_property("${_p13_json}" "${_p13_test}" SKIP_RETURN_CODE _p13_skip)
    # ctest reports TIMEOUT as a number ("7.0") and LABELS sorted: compare the
    # whole seconds and the labels as sorted lists
    string(REGEX REPLACE "\\.0*$" "" _p13_timeout "${_p13_timeout}")
    string(REGEX REPLACE "[][\" \t\r\n]" "" _p13_labels "${_p13_labels}")
    string(REPLACE "," ";" _p13_labels "${_p13_labels}")
    list(SORT _p13_labels)
    string(REGEX REPLACE "[][\"]" "" _p13_want_labels "${_p13_want_labels}")
    string(REPLACE "," ";" _p13_want_labels "${_p13_want_labels}")
    list(SORT _p13_want_labels)

    if(NOT "${_p13_timeout}" STREQUAL "${_p13_want_timeout}"
            OR NOT "${_p13_labels}" STREQUAL "${_p13_want_labels}"
            OR NOT "${_p13_skip}" STREQUAL "${_p13_want_skip}")
        cmake_fatal("ASSERT" "'${_p13_test}': TIMEOUT '${_p13_timeout}' (want ${_p13_want_timeout}), LABELS ${_p13_labels} (want ${_p13_want_labels}), SKIP_RETURN_CODE '${_p13_skip}' (want '${_p13_want_skip}')")
    endif()
    if(_p13_want_serial AND NOT _p13_serial)
        cmake_fatal("ASSERT" "'${_p13_test}': RUN_SERIAL not set although parallel=false")
    endif()
    if(NOT _p13_want_serial AND _p13_serial)
        cmake_fatal("ASSERT" "'${_p13_test}': RUN_SERIAL set although the entry runs in parallel")
    endif()
endforeach()

dbg(${DBG_COMMON} "  Timeout and all labels per case, RUN_SERIAL, SKIP_RETURN_CODE 4 for catch2" ID PHASE13_TEST)

# ==============================================================================
# Test 5: Selection and run, SKIP counts as skipped
# ==============================================================================

dbg(${DBG_COMMON} "Test 5: -L, -R, run..." ID PHASE13_TEST)

_p13_test_names("${_p13_proj}" _p13_names -L fast)
_p13_expect_names("ctest -N -L fast" "${_p13_names}"
    "Cat_Tests: alpha passes;Cat_Tests: beta, with comma;Cat_Tests: skipped case;Cat_Tests: gamma<SEMI> with semicolon")
_p13_test_names("${_p13_proj}" _p13_names -R G_Tests)
_p13_expect_names("ctest -N -R G_Tests" "${_p13_names}" "G_Tests: Suite.One;G_Tests: Suite.Two")

_p13_ctest("${_p13_proj}" _p13_result _p13_output -L unit --output-on-failure)
if(NOT _p13_result EQUAL 0)
    cmake_fatal("ASSERT" "ctest -L unit failed (exit ${_p13_result}):\n${_p13_output}")
endif()
if(NOT _p13_output MATCHES "Cat_Tests: skipped case[ .]*\\*\\*\\*Skipped")
    cmake_fatal("ASSERT" "'Cat_Tests: skipped case' should be reported as skipped:\n${_p13_output}")
endif()

_p13_ctest("${_p13_proj}" _p13_result _p13_output -L empty)
if(_p13_result EQUAL 0)
    cmake_fatal("ASSERT" "ctest -L empty passed although Empty_Tests lists no case:\n${_p13_output}")
endif()

dbg(${DBG_COMMON} "  -L and -R select cases, all pass, SKIP reported as skipped, NO_TESTS fails" ID PHASE13_TEST)

# ==============================================================================
# Test 6: catch2 external without extras/Catch.cmake configures (no E307)
# ==============================================================================

dbg(${DBG_COMMON} "Test 6: catch2 without Catch.cmake..." ID PHASE13_TEST)

# A local "catch2" external that is only a folder: no extras/Catch.cmake
set(_p13_nocatch "${_p13_dir}/nocatchcmake")
file(WRITE "${_p13_nocatch}/externals/catch2/Include.cmake" "# Phase 13: catch2 without extras/\n")
file(WRITE "${_p13_nocatch}/tests/C_Tests/c.cpp" "int main() { return 0; }\n")
_p13_configure("${_p13_nocatch}" [==[
{
    "schemaVersion": "1.0",
    "solution": { "name": "Phase13NoCatchCmake", "version": "0.1.0" },
    "settings": { "standards": { "cxx_standard": 20 }, "sources": { "mode": "glob" } },
    "externals": {
        "catch2": { "path": "externals/catch2", "include": "externals/catch2/Include.cmake" }
    },
    "tests": [
        { "name": "C_Tests", "type": "unit", "framework": "catch2", "path": "tests/C_Tests",
          "discover": true }
    ]
}
]==] _p13_result _p13_output)
if(NOT _p13_result EQUAL 0 OR _p13_output MATCHES "\\[E307\\]")
    cmake_fatal("ASSERT" "catch2 external without extras/Catch.cmake should configure without E307 (exit ${_p13_result}):\n${_p13_output}")
endif()

dbg(${DBG_COMMON} "  Configures without Catch.cmake, no E307" ID PHASE13_TEST)

# ==============================================================================
# Summary
# ==============================================================================

dbg(${DBG_OFTEN} "=== Phase 13 Test PASSED ===" ID PHASE13_TEST)
enddbgblock(ID PHASE13_TEST)

set(PHASE13_TEST_PASSED TRUE CACHE BOOL "Phase 13 Test passed" FORCE)
