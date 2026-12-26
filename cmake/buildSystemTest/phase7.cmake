# ==============================================================================
# phase7.cmake – Build System Test for Test Pipeline
# ==============================================================================
#
# Test:         Phase 7
# Version:      1.1.0
# Date:         2026-12-26
# Part of:      CMake Architecture
#
# Description:
#   Tests the Test Pipeline including:
#   - tests array parsing
#   - Test target creation
#   - Framework integration (doctest, googletest, catch2)
#   - CTest registration
#   - Labels and timeout
#   - source_from functionality
#   - Error codes E301-E305, E308 (v0.17.0): one cause per code, the same code
#     for tests[] and app tests
#
# Note:
#   Tests 4, 5 and 7 need BUILD_TESTS=ON; test 8 configures its own small
#   consumer below <build>/phase7/ and always runs.
#
# ==============================================================================

include_guard(GLOBAL)

dbg_init(ID PHASE7_TEST LEVEL ${DBG_SHOW_ALL} SWITCH ON TAG "Phase7")
dbg(${DBG_OFTEN} "=== Phase 7 Test Start ===" ID PHASE7_TEST)

# ==============================================================================
# Test 1: BUILD_TESTS Option
# ==============================================================================

dbg(${DBG_COMMON} "Testing BUILD_TESTS option..." ID PHASE7_TEST)

if(BUILD_TESTS)
    dbg(${DBG_COMMON} "  BUILD_TESTS is ON" ID PHASE7_TEST)
else()
    dbg(${DBG_COMMON} "  BUILD_TESTS is OFF - Test pipeline skipped" ID PHASE7_TEST)
    dbg(${DBG_COMMON} "  (This is expected if tests are not enabled)" ID PHASE7_TEST)
endif()

# ==============================================================================
# Test 2: Tests Array in Solution.json
# ==============================================================================

dbg(${DBG_COMMON} "Testing tests array parsing..." ID PHASE7_TEST)

get_property(_solution_json GLOBAL PROPERTY SOLUTION_JSON)

if(_solution_json)
    string(JSON _tests_json ERROR_VARIABLE _err GET "${_solution_json}" "tests")
    if(NOT _err)
        string(JSON _tests_count LENGTH "${_tests_json}")
        dbg(${DBG_COMMON} "  Found ${_tests_count} test(s) in Solution.json" ID PHASE7_TEST)
        
        # Parse first test
        if(_tests_count GREATER 0)
            string(JSON _first_test GET "${_tests_json}" 0)
            string(JSON _test_name GET "${_first_test}" "name")
            dbg(${DBG_COMMON} "  First test: ${_test_name}" ID PHASE7_TEST)
            
            # Check optional fields
            string(JSON _test_type ERROR_VARIABLE _e1 GET "${_first_test}" "type")
            string(JSON _test_framework ERROR_VARIABLE _e2 GET "${_first_test}" "framework")
            
            if(NOT _e1)
                dbg(${DBG_RARE} "    type: ${_test_type}" ID PHASE7_TEST)
            endif()
            if(NOT _e2)
                dbg(${DBG_RARE} "    framework: ${_test_framework}" ID PHASE7_TEST)
            endif()
        endif()
    else()
        dbg(${DBG_COMMON} "  No 'tests' array in Solution.json (optional)" ID PHASE7_TEST)
    endif()
else()
    cmake_warn("W701" "SOLUTION_JSON not available")
endif()

# ==============================================================================
# Test 3: Test Framework Externals
# ==============================================================================

dbg(${DBG_COMMON} "Testing Framework Externals..." ID PHASE7_TEST)

# doctest (local)
get_property(_externals_json GLOBAL PROPERTY SOLUTION_EXTERNALS_JSON)
if(_externals_json)
    string(JSON _doctest_json ERROR_VARIABLE _err GET "${_externals_json}" "doctest")
    if(NOT _err)
        dbg(${DBG_COMMON} "  doctest: defined (local)" ID PHASE7_TEST)
    endif()
    
    string(JSON _gtest_json ERROR_VARIABLE _err GET "${_externals_json}" "googletest")
    if(NOT _err)
        dbg(${DBG_COMMON} "  googletest: defined (fetched)" ID PHASE7_TEST)
    endif()
    
    string(JSON _catch2_json ERROR_VARIABLE _err GET "${_externals_json}" "catch2")
    if(NOT _err)
        dbg(${DBG_COMMON} "  catch2: defined (fetched)" ID PHASE7_TEST)
    endif()
endif()

# ==============================================================================
# Test 4: Test Targets Created
# ==============================================================================

if(BUILD_TESTS)
    dbg(${DBG_COMMON} "Testing Test Target Creation..." ID PHASE7_TEST)
    
    # Check for test targets (naming convention: *_Tests, *_UnitTests, etc.)
    set(_test_targets_found 0)
    
    # doctest tests
    if(TARGET BasicLogger_UnitTests)
        math(EXPR _test_targets_found "${_test_targets_found} + 1")
        dbg(${DBG_COMMON} "  Target: BasicLogger_UnitTests (doctest)" ID PHASE7_TEST)
    endif()
    
    # googletest tests
    if(TARGET AudioEngine_UnitTests)
        math(EXPR _test_targets_found "${_test_targets_found} + 1")
        dbg(${DBG_COMMON} "  Target: AudioEngine_UnitTests (googletest)" ID PHASE7_TEST)
    endif()
    
    # catch2 tests
    if(TARGET Integration_Tests)
        math(EXPR _test_targets_found "${_test_targets_found} + 1")
        dbg(${DBG_COMMON} "  Target: Integration_Tests (catch2)" ID PHASE7_TEST)
    endif()
    
    if(_test_targets_found EQUAL 0)
        dbg(${DBG_COMMON} "  No test targets found (check tests array)" ID PHASE7_TEST)
    else()
        dbg(${DBG_COMMON} "  Found ${_test_targets_found} test target(s)" ID PHASE7_TEST)
    endif()
endif()

# ==============================================================================
# Test 5: CTest Integration
# ==============================================================================

if(BUILD_TESTS)
    dbg(${DBG_COMMON} "Testing CTest Integration..." ID PHASE7_TEST)
    
    # Check if CTest is enabled
    if(CMAKE_TESTING_ENABLED)
        dbg(${DBG_COMMON} "  CTest is enabled" ID PHASE7_TEST)
    else()
        dbg(${DBG_COMMON} "  CTest not enabled (enable_testing() not called)" ID PHASE7_TEST)
    endif()
    
    # Check test properties if target exists
    if(TARGET BasicLogger_UnitTests)
        get_test_property(BasicLogger_UnitTests TIMEOUT _timeout)
        get_test_property(BasicLogger_UnitTests LABELS _labels)
        
        if(_timeout)
            dbg(${DBG_RARE} "    BasicLogger_UnitTests timeout: ${_timeout}s" ID PHASE7_TEST)
        endif()
        if(_labels)
            dbg(${DBG_RARE} "    BasicLogger_UnitTests labels: ${_labels}" ID PHASE7_TEST)
        endif()
    endif()
endif()

# ==============================================================================
# Test 6: Test Types
# ==============================================================================

dbg(${DBG_COMMON} "Testing Test Types..." ID PHASE7_TEST)

set(_supported_types "unit;integration;system;performance;smoke")
dbg(${DBG_COMMON} "  Supported types: ${_supported_types}" ID PHASE7_TEST)

# ==============================================================================
# Test 7: Framework Targets (if used)
# ==============================================================================

if(BUILD_TESTS)
    dbg(${DBG_COMMON} "Testing Framework Targets..." ID PHASE7_TEST)
    
    # doctest
    if(TARGET doctest)
        dbg(${DBG_COMMON} "  doctest target available" ID PHASE7_TEST)
    endif()
    
    # GoogleTest
    if(TARGET gtest_main)
        dbg(${DBG_COMMON} "  gtest_main target available" ID PHASE7_TEST)
    endif()
    if(TARGET gmock_main)
        dbg(${DBG_COMMON} "  gmock_main target available" ID PHASE7_TEST)
    endif()
    
    # Catch2
    if(TARGET Catch2WithMain)
        dbg(${DBG_COMMON} "  Catch2WithMain target available" ID PHASE7_TEST)
    endif()
endif()

# ==============================================================================
# Test 8: One error code per cause, tests[] and app tests alike (v0.17.0)
# ==============================================================================
# Nested configures of a small consumer, all in one build folder (compilers are
# detected once). "ok" must succeed, so that every other case fails for its own
# reason only:
#   E301 - no framework            (app)
#   E302 - unknown framework       (tests[] and app)
#   E303 - app test without name
#   E304 - app test without type
#   E305 - source path missing     (tests[] and app)
#   E308 - source_from executable missing (tests[])

dbg(${DBG_COMMON} "Test 8: Error codes of tests[] and app tests..." ID PHASE7_TEST)

set(_p7_dir "${CMAKE_BINARY_DIR}/phase7")
file(REMOVE_RECURSE "${_p7_dir}")
file(WRITE "${_p7_dir}/CMakeLists.txt"
    "cmake_minimum_required(VERSION 3.26)\n"
    "project(Phase7Nested LANGUAGES NONE)\n"
    "include(\"${CMAKECRAFT_ROOT}/CMakeCraft.cmake\")\n")
file(WRITE "${_p7_dir}/externals/doctest/doctest.h" "#pragma once\n")
file(WRITE "${_p7_dir}/tests/T/t.cpp" "int main() { return 0; }\n")
file(WRITE "${_p7_dir}/app/include/P7App/Answer.hpp" "#pragma once\nint p7_answer();\n")
file(WRITE "${_p7_dir}/app/src/Answer.cpp" "int p7_answer() { return 42; }\n")
file(WRITE "${_p7_dir}/app/main/main.cpp" "int main() { return 0; }\n")
file(WRITE "${_p7_dir}/app/tests/unit/U/u.cpp" "int main() { return 0; }\n")

set(_p7_gen_args -G "${CMAKE_GENERATOR}")
if(CMAKE_GENERATOR_PLATFORM)
    list(APPEND _p7_gen_args -A "${CMAKE_GENERATOR_PLATFORM}")
endif()
if(CMAKE_GENERATOR_TOOLSET)
    list(APPEND _p7_gen_args -T "${CMAKE_GENERATOR_TOOLSET}")
endif()
if(CMAKE_MAKE_PROGRAM)
    list(APPEND _p7_gen_args "-DCMAKE_MAKE_PROGRAM=${CMAKE_MAKE_PROGRAM}")
endif()
list(APPEND _p7_gen_args
    "-DCMAKE_CXX_COMPILER=${CMAKE_CXX_COMPILER}"
    "-DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}"
    "-DBUILD_TESTS=ON")

# Configures the consumer with one entry in tests[] (TEST_JSON) and the tests
# object of the app (APP_TESTS_JSON). CODE is the only E3xx code the output may
# hold; empty: configure must succeed. ARGN: texts the output must contain
# (compared with whitespace collapsed, CMake wraps long messages).
function(_p7_expect NAME CODE TEST_JSON APP_TESTS_JSON)
    file(WRITE "${_p7_dir}/Solution.json" "{
    \"schemaVersion\": \"1.0\",
    \"solution\": { \"name\": \"Phase7Nested\", \"version\": \"0.1.0\" },
    \"settings\": { \"standards\": { \"cxx_standard\": 20 }, \"sources\": { \"mode\": \"glob\" } },
    \"externals\": { \"doctest\": { \"path\": \"externals/doctest\" } },
    \"apps\": [ { \"name\": \"P7App\", \"path\": \"app\",
        \"core\": { \"dependencies\": [], \"externals\": [] },
        \"runner\": { \"type\": \"CONSOLE\", \"externals\": [] },
        \"tests\": ${APP_TESTS_JSON} } ],
    \"tests\": [ ${TEST_JSON} ]
}
")
    execute_process(
        COMMAND "${CMAKE_COMMAND}" -S "${_p7_dir}" -B "${_p7_dir}/build" ${_p7_gen_args}
        RESULT_VARIABLE _r OUTPUT_VARIABLE _o ERROR_VARIABLE _o)
    string(REGEX MATCHALL "E3[0-9][0-9]" _codes "${_o}")
    list(REMOVE_DUPLICATES _codes)
    if("${CODE}" STREQUAL "" AND NOT _r EQUAL 0)
        cmake_fatal("ASSERT" "Test 8 ${NAME}: configure must succeed:\n${_o}")
    elseif(NOT "${CODE}" STREQUAL "" AND _r EQUAL 0)
        cmake_fatal("ASSERT" "Test 8 ${NAME}: configure must fail with ${CODE}:\n${_o}")
    endif()
    if(NOT "${_codes}" STREQUAL "${CODE}")
        cmake_fatal("ASSERT" "Test 8 ${NAME}: expected code '${CODE}', got '${_codes}':\n${_o}")
    endif()
    string(REGEX REPLACE "[ \r\n]+" " " _flat "${_o}")
    foreach(_needle IN LISTS ARGN)
        string(FIND "${_flat}" "${_needle}" _pos)
        if(_pos EQUAL -1)
            cmake_fatal("ASSERT" "Test 8 ${NAME}: output lacks '${_needle}':\n${_o}")
        endif()
    endforeach()
    dbg(${DBG_RARE} "  ${NAME}: ${CODE}" ID PHASE7_TEST)
endfunction()

set(_p7_test_ok [=[{ "name": "T", "path": "tests/T" }]=])
set(_p7_app_ok [=[{ "framework": "doctest", "targets": [ { "name": "U", "type": "unit" } ] }]=])

_p7_expect("ok" "" "${_p7_test_ok}" "${_p7_app_ok}")

# tests[]
_p7_expect("tests[] unknown framework" "E302"
    [=[{ "name": "T", "path": "tests/T", "framework": "gtest" }]=] "${_p7_app_ok}"
    "Test 'T': Unknown framework 'gtest'")
_p7_expect("tests[] path missing" "E305"
    [=[{ "name": "T", "path": "tests/Missing" }]=] "${_p7_app_ok}"
    "Test 'T': Source path does not exist: tests/Missing")
_p7_expect("tests[] source_from missing" "E308"
    [=[{ "name": "T", "path": "tests/T", "source_from": "NoExe" }]=] "${_p7_app_ok}"
    "source_from: Executable 'NoExe' not found")

# apps[].tests.targets[]
_p7_expect("app without framework" "E301" "${_p7_test_ok}"
    [=[{ "targets": [ { "name": "U", "type": "unit" } ] }]=]
    "No framework specified for test 'U'")
_p7_expect("app unknown framework" "E302" "${_p7_test_ok}"
    [=[{ "framework": "gtest", "targets": [ { "name": "U", "type": "unit" } ] }]=]
    "Unknown framework 'gtest' for test 'U'")
_p7_expect("app test without name" "E303" "${_p7_test_ok}"
    [=[{ "framework": "doctest", "targets": [ { "type": "unit" } ] }]=]
    "missing required 'name' field")
_p7_expect("app test without type" "E304" "${_p7_test_ok}"
    [=[{ "framework": "doctest", "targets": [ { "name": "U" } ] }]=]
    "missing required 'type' field")
_p7_expect("app path missing" "E305" "${_p7_test_ok}"
    [=[{ "framework": "doctest", "targets": [ { "name": "Missing", "type": "unit" } ] }]=]
    "Test 'Missing' path does not exist")

dbg(${DBG_COMMON} "  E301-E305 and E308: one cause each, same code for tests[] and apps" ID PHASE7_TEST)

# ==============================================================================
# Summary
# ==============================================================================

dbgspace(ID PHASE7_TEST)
dbg(${DBG_OFTEN} "=== Phase 7 Test PASSED ===" ID PHASE7_TEST)
enddbgblock(ID PHASE7_TEST)

set(PHASE7_TEST_PASSED TRUE CACHE BOOL "Phase 7 Test passed" FORCE)
