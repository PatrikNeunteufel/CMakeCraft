# ==============================================================================
# phase7.cmake – Build System Test for Test Pipeline
# ==============================================================================
#
# Test:         Phase 7
# Version:      1.4.0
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
#   - Error codes E003, E004, E401, W111, W113, W114, W306, W401-W404 (v0.18.0):
#     one cause per code, the same code for every kind of target
#   - Error codes E001, E002, E004, E006, E007, E012, E108, E109, E215 (v0.19.0)
#   - Field types and empty paths of Solution.json (v0.20.0); the table of types
#     covers every array and object the modules read
#
# Note:
#   Tests 4, 5 and 7 need BUILD_TESTS=ON; tests 8 to 11 configure a small
#   consumer of their own below <build>/phase7/ and always run.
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
# Test 9: One code per cause for the other codes (v0.18.0)
# ==============================================================================
# Same consumer as test 8, each case with a whole Solution.json of its own:
#   E003 - schema version           E004 - invalid value (mode, library type)
#   E401 - app without name         W111 - Source.cmake names no source files
#   W113 - target without sources   W114 - PCH header not found
#          (both: library, executable, tests[] and app alike)
#   W306 - fetched external not ready
#   W401 - no include/   W402 - parallel   W403 - no tests/   W404 - no targets

dbg(${DBG_COMMON} "Test 9: One code per cause..." ID PHASE7_TEST)

# extra.cmake: calls after the build system has run (cases W306, E401)
file(APPEND "${_p7_dir}/CMakeLists.txt" "include(\"\${CMAKE_SOURCE_DIR}/extra.cmake\")\n")
file(WRITE "${_p7_dir}/lib/lib.cpp" "int p7_lib() { return 0; }\n")
file(WRITE "${_p7_dir}/exe/main.cpp" "int main() { return 0; }\n")
file(WRITE "${_p7_dir}/empty_source/Source.cmake" "set(L_SOURCES \"\")\n")
file(MAKE_DIRECTORY "${_p7_dir}/empty" "${_p7_dir}/app/tests/unit/Empty")
file(WRITE "${_p7_dir}/app/tests/performance/P/p.cpp" "int main() { return 0; }\n")
file(WRITE "${_p7_dir}/app_plain/src/a.cpp" "int p7_a() { return 0; }\n")
file(WRITE "${_p7_dir}/app_plain/main/main.cpp" "int main() { return 0; }\n")
file(WRITE "${_p7_dir}/app_no_tests/include/a.hpp" "#pragma once\n")
file(WRITE "${_p7_dir}/app_no_tests/src/a.cpp" "int p7_a() { return 0; }\n")
file(WRITE "${_p7_dir}/app_no_tests/main/main.cpp" "int main() { return 0; }\n")

# CODES: all codes the output may hold, in order of appearance (W110, the hint
# of mode "glob", is ignored). A target without sources also fails in CMake
# itself, so the exit code is checked for E codes and the empty list only.
# ARGN: texts the output must contain (whitespace collapsed).
function(_p7_codes NAME CODES SCHEMA SETTINGS CONTENT EXTRA)
    _p7_run("${NAME}" "${CODES}" "{
    \"schemaVersion\": \"${SCHEMA}\",
    \"solution\": { \"name\": \"Phase7Nested\", \"version\": \"0.1.0\" },
    \"settings\": { \"standards\": { \"cxx_standard\": 20 }, ${SETTINGS} },
    \"externals\": { \"doctest\": { \"path\": \"externals/doctest\" } },
    ${CONTENT}
}
" "${EXTRA}" ${ARGN})
endfunction()

# The same with the whole Solution.json as text; empty: there is no such file.
function(_p7_run NAME CODES JSON EXTRA)
    file(WRITE "${_p7_dir}/extra.cmake" "${EXTRA}\n")
    file(REMOVE "${_p7_dir}/Solution.json")
    if(NOT "${JSON}" STREQUAL "")
        file(WRITE "${_p7_dir}/Solution.json" "${JSON}")
    endif()
    execute_process(
        COMMAND "${CMAKE_COMMAND}" -S "${_p7_dir}" -B "${_p7_dir}/build" ${_p7_gen_args}
        RESULT_VARIABLE _r OUTPUT_VARIABLE _o ERROR_VARIABLE _o)
    # The brackets stay out of the list: CMake does not split at ';' inside [ ]
    string(REPLACE "[" "<" _plain "${_o}")
    string(REPLACE "]" ">" _plain "${_plain}")
    string(REGEX MATCHALL "<[EW][0-9][0-9][0-9]>" _codes "${_plain}")
    string(REGEX REPLACE "[<>]" "" _codes "${_codes}")
    list(REMOVE_DUPLICATES _codes)
    list(REMOVE_ITEM _codes "W110")
    if(NOT "${_codes}" STREQUAL "${CODES}")
        cmake_fatal("ASSERT" "Codes, ${NAME}: expected codes '${CODES}', got '${_codes}':\n${_o}")
    endif()
    if("${CODES}" STREQUAL "" AND NOT _r EQUAL 0)
        cmake_fatal("ASSERT" "Codes, ${NAME}: configure must succeed:\n${_o}")
    elseif("${CODES}" MATCHES "E" AND _r EQUAL 0)
        cmake_fatal("ASSERT" "Codes, ${NAME}: configure must fail with ${CODES}:\n${_o}")
    endif()
    string(REGEX REPLACE "[ \r\n]+" " " _flat "${_o}")
    foreach(_needle IN LISTS ARGN)
        string(FIND "${_flat}" "${_needle}" _pos)
        if(_pos EQUAL -1)
            cmake_fatal("ASSERT" "Codes, ${NAME}: output lacks '${_needle}':\n${_o}")
        endif()
    endforeach()
    dbg(${DBG_RARE} "  ${NAME}: ${CODES}" ID PHASE7_TEST)
endfunction()

set(_p7_glob [=["sources": { "mode": "glob" }]=])
set(_p7_lib [=["libraries": [ { "name": "L", "path": "lib", "type": "STATIC" } ]]=])
set(_p7_app_head [=["apps": [ { "name": "P7App", "core": { "dependencies": [], "externals": [] },
        "runner": { "type": "CONSOLE", "externals": [] }]=])

_p7_codes("ok" "" "1.0" "${_p7_glob}"
    "${_p7_lib}, ${_p7_app_head}, \"path\": \"app\" } ]" "")

# E003 / E004
_p7_codes("schema version" "E003" "2.0" "${_p7_glob}" "${_p7_lib}" ""
    "schemaVersion 2.0 incompatible")
_p7_codes("sources.mode" "E004" "1.0" [=["sources": { "mode": "bogus" }]=] "${_p7_lib}" ""
    "settings.sources.mode must be one of explicit, glob, auto, got 'bogus'")
_p7_codes("library type" "E004" "1.0" "${_p7_glob}"
    [=["libraries": [ { "name": "L", "path": "lib", "type": "OBJECT" } ]]=] ""
    "Invalid library type 'OBJECT' for 'L'")
_p7_codes("default library type" "E004" "1.0"
    [=["sources": { "mode": "glob" }, "defaults": { "library_type": "OBJECT" }]=]
    [=["libraries": [ { "name": "L", "path": "lib" } ]]=] ""
    "Invalid library type 'OBJECT' for 'L'")

# E401: pipeline and collect phase
_p7_codes("app without name" "E401" "1.0" "${_p7_glob}"
    [=["apps": [ { "path": "app" } ]]=] "" "App #0 has no 'name' field")
_p7_codes("collect app without name" "E401" "1.0" "${_p7_glob}"
    "${_p7_lib}, ${_p7_app_head}, \"path\": \"app\" } ]" "_collect_app(\"{}\" P7_PROBE)"
    "App definition missing required 'name' field")

# W111 (followed by W113: nothing left to compile)
_p7_codes("empty Source.cmake" "W111;W113" "1.0" [=["sources": { "mode": "explicit" }]=]
    [=["libraries": [ { "name": "L", "path": "empty_source", "type": "STATIC" } ]]=] ""
    "Source.cmake for 'L' defines no compilable files")

# W113 / W114: the same code for every kind of target
_p7_codes("no sources" "W113" "1.0" "${_p7_glob}"
    "\"libraries\": [ { \"name\": \"L\", \"path\": \"empty\", \"type\": \"STATIC\" } ],
    \"executables\": [ { \"name\": \"X\", \"path\": \"empty\", \"type\": \"CONSOLE\" } ],
    \"tests\": [ { \"name\": \"T\", \"path\": \"empty\" } ],
    ${_p7_app_head}, \"path\": \"app\",
        \"tests\": { \"framework\": \"doctest\", \"targets\": [ { \"name\": \"Empty\", \"type\": \"unit\" } ] } } ]" ""
    "Library 'L': No source files found" "Executable 'X': No source files found"
    "Test 'T': No source files found" "Test 'P7App.Empty': No source files found")
_p7_codes("PCH header" "W114" "1.0" "${_p7_glob}"
    "\"libraries\": [ { \"name\": \"L\", \"path\": \"lib\", \"type\": \"STATIC\", \"pch\": { \"enabled\": true, \"header\": \"no.h\" } } ],
    \"executables\": [ { \"name\": \"X\", \"path\": \"exe\", \"type\": \"CONSOLE\", \"pch\": { \"enabled\": true, \"header\": \"no.h\" } } ],
    ${_p7_app_head}, \"path\": \"app\", \"pch\": { \"enabled\": true, \"header\": \"no.h\" } } ]" ""
    "Library 'L': PCH enabled but 'no.h'" "Executable 'X': PCH enabled but 'no.h'"
    "App 'P7App': PCH enabled but 'no.h'")

# W306: a fetched external that the externals pipeline has not processed
_p7_codes("external not ready" "W306" "1.0" "${_p7_glob}" "${_p7_lib}"
    "set_property(GLOBAL PROPERTY SOLUTION_EXTERNALS_JSON [==[{ \"ghost\": { \"git\": \"none\", \"tag\": \"v1\" } }]==])
apply_external_to_target(L ghost \"{}\")"
    "External 'ghost' not ready when applying to L" "External 'ghost': No target to link")

# W401-W404
_p7_codes("app without include/" "W401" "1.0" "${_p7_glob}"
    "${_p7_app_head}, \"path\": \"app_plain\" } ]" "" "No include/ directory")
_p7_codes("parallel" "W402" "1.0" "${_p7_glob}"
    "${_p7_app_head}, \"path\": \"app\", \"tests\": { \"framework\": \"doctest\",
        \"targets\": [ { \"name\": \"P\", \"type\": \"performance\", \"parallel\": true } ] } } ]" ""
    "has parallel=true")
_p7_codes("app without tests/" "W403" "1.0" "${_p7_glob}"
    "${_p7_app_head}, \"path\": \"app_no_tests\", \"tests\": { \"framework\": \"doctest\",
        \"targets\": [ { \"name\": \"U\", \"type\": \"unit\" } ] } } ]" ""
    "tests.targets configured but no tests/ directory")
_p7_codes("empty targets" "W404" "1.0" "${_p7_glob}"
    "${_p7_app_head}, \"path\": \"app\", \"tests\": { \"framework\": \"doctest\", \"targets\": [] } } ]" ""
    "tests.targets is empty")

dbg(${DBG_COMMON} "  E003, E004, E401, W111, W113, W114, W306, W401-W404: one cause each" ID PHASE7_TEST)

# ==============================================================================
# Test 10: E001, E002, E012 and E215 (v0.19.0)
# ==============================================================================
# Same consumer as test 9:
#   E001 - required field missing or empty     E002 - no Solution.json
#   E004 - invalid value (JSON, format, type)  E006 - field combination
#   E007 - CMakeCraft function called without a mandatory argument
#   E012 / E215 - not exactly one source field / version reference
#   E108 - path does not exist (library, executable, package)
#   E109 - headers_of names a library without public headers

dbg(${DBG_COMMON} "Test 10: E001, E002, E012, E215..." ID PHASE7_TEST)

# E002 / E001 / E004: Solution.json itself
_p7_run("no Solution.json" "E002" "" "" "Solution.json not found")
_p7_run("broken JSON" "E004" "{ \"schemaVersion\": \"1.0\", " "" "Solution.json is not valid JSON")
_p7_run("no schemaVersion" "E001" [=[{ "solution": { "name": "P" } }]=] ""
    "required field 'schemaVersion' missing")
foreach(_p7_schema IN ITEMS "1" "1.0.3" "1.0-beta" "abc")
    _p7_codes("schemaVersion ${_p7_schema}" "E004" "${_p7_schema}" "${_p7_glob}" "${_p7_lib}" ""
        "invalid format '${_p7_schema}' (expected: MAJOR.MINOR)")
endforeach()
_p7_run("schemaVersion as number" "" [=[{ "schemaVersion": 1.0, "solution": { "name": "P", "version": "0.1.0" } }]=] "")
_p7_run("no solution block" "E001" [=[{ "schemaVersion": "1.0" }]=] ""
    "required field 'solution' missing")

# E108: a path named in Solution.json does not exist
_p7_codes("library path" "E108" "1.0" "${_p7_glob}"
    [=["libraries": [ { "name": "L", "path": "no", "type": "STATIC" } ]]=] ""
    "Library 'L': Source path does not exist: no")
_p7_codes("executable path" "E108" "1.0" "${_p7_glob}"
    [=["executables": [ { "name": "X", "path": "no", "type": "CONSOLE" } ]]=] ""
    "Executable 'X': Source path does not exist: no")
_p7_codes("package folder" "E108" "1.0" "${_p7_glob}"
    [=["packages": [ { "name": "K", "contents": [ { "to": "x", "from": "no" } ] } ]]=] ""
    "Package 'K': folder does not exist: no")
_p7_codes("package version_file" "E108" "1.0" "${_p7_glob}"
    [=["packages": [ { "name": "K", "version_file": "no.in", "contents": [ { "to": "x", "from": "lib" } ] } ]]=] ""
    "Package 'K': version_file not found: no.in")

# E006 / E109 / E001: packages
_p7_codes("package item without source" "E006" "1.0" "${_p7_glob}"
    [=["packages": [ { "name": "K", "contents": [ { "to": "x" } ] } ]]=] ""
    "exactly one of 'headers_of', 'binary_of', 'output_dir_of', 'from' is required")
_p7_codes("package item with two sources" "E006" "1.0" "${_p7_glob}"
    [=["packages": [ { "name": "K", "contents": [ { "to": "x", "from": "lib", "binary_of": "L" } ] } ]]=] ""
    "exactly one of 'headers_of', 'binary_of', 'output_dir_of', 'from' is required")
_p7_codes("package library and contents" "E006" "1.0" "${_p7_glob}"
    "${_p7_lib}, \"packages\": [ { \"name\": \"K\", \"library\": \"L\", \"contents\": [] } ]" ""
    "field 'contents' is not allowed together with 'library'")
_p7_codes("package headers_of" "E109" "1.0" "${_p7_glob}"
    "${_p7_lib}, \"packages\": [ { \"name\": \"K\", \"contents\": [ { \"to\": \"x\", \"headers_of\": \"L\" } ] } ]" ""
    "'headers_of' names library 'L', which has no public headers")
_p7_codes("package without contents" "E001" "1.0" "${_p7_glob}"
    [=["packages": [ { "name": "K" } ]]=] "" "required field 'contents' missing or empty")

# E004: a block of the wrong type
_p7_codes("documentation as text" "E004" "1.0" "${_p7_glob}"
    [=["documentation": "x"]=] "" "documentation must be an object, got string")
_p7_codes("doxygen as text" "E004" "1.0" "${_p7_glob}"
    [=["documentation": { "doxygen": "x" }]=] "" "documentation.doxygen must be an object, got string")

# E007: call in a Source.cmake
_p7_codes("collect_files without DIRECTORY" "E007" "1.0" "${_p7_glob}" "${_p7_lib}"
    "collect_files(_f EXTENSIONS cpp)" "collect_files: DIRECTORY is mandatory")
_p7_codes("collect_files without EXTENSIONS" "E007" "1.0" "${_p7_glob}" "${_p7_lib}"
    "collect_files(_f DIRECTORY lib)" "collect_files: EXTENSIONS is mandatory")

# E012 / E215 / E001: externals. Every case stops before anything is fetched.
# CODE, text the output must contain, fields of the external
function(_p7_external NAME CODE NEEDLE FIELDS)
    _p7_run("external ${NAME}" "${CODE}" "{
    \"schemaVersion\": \"1.0\",
    \"solution\": { \"name\": \"Phase7Nested\", \"version\": \"0.1.0\" },
    \"externals\": { \"x\": { ${FIELDS} } }
}
" "" "${NEEDLE}")
endfunction()

_p7_external("without source" "E012" "No source field specified" [=["skip": false]=])
_p7_external("with two sources" "E012" "Multiple source fields specified" [=["path": "p", "git": "none"]=])
_p7_external("without reference" "E215" "No tag/branch/commit specified" [=["git": "none"]=])
_p7_external("with two references" "E215" "Multiple version refs specified"
    [=["git": "none", "tag": "a", "branch": "b"]=])
_p7_external("empty path" "E001" "Local external 'x': 'path' field is empty" [=["path": ""]=])
_p7_external("empty git" "E001" "Fetched external 'x': 'git' field is empty" [=["git": "", "tag": "a"]=])
foreach(_p7_ref IN ITEMS tag branch commit)
    _p7_external("empty ${_p7_ref}" "E001" "Fetched external 'x': '${_p7_ref}' field is empty"
        "\"git\": \"none\", \"${_p7_ref}\": \"\"")
endforeach()

dbg(${DBG_COMMON} "  E001, E002, E004, E006, E007, E012, E108, E109, E215: one cause each" ID PHASE7_TEST)

# ==============================================================================
# Test 11: Field types and empty paths (v0.20.0)
# ==============================================================================

dbg(${DBG_COMMON} "Test 11: Field types and empty paths..." ID PHASE7_TEST)

# Every array and object the modules read must be in the table of types
# (_SOLUTION_TYPES_*, core/Validation.cmake), or a wrong type there stays
# silent. <variable holding the JSON>=<table>; an unknown variable fails too.
set(_p7_tables
    "_solution_json=root" "_solution_json_raw=root" "_doc_solution_json=root"
    "_solution_obj=solution" "_settings_obj=settings" "_doc_obj=documentation"
    "EXT_JSON=external" "_runtime=runtime" "LIB_JSON=library" "EXE_JSON=executable"
    "TEST_JSON=test" "APP_JSON=app" "_core_obj=app_part" "_runner_obj=app_part"
    "_tests_obj=app_tests" "_target_json=app_test" "PKG_JSON=package" "_item=content"
    "TARGET_JSON=library")
file(GLOB_RECURSE _p7_modules "${CMAKECRAFT_DIR}/project/*.cmake" "${CMAKECRAFT_DIR}/externals/*.cmake")
set(_p7_read_count 0)
foreach(_p7_module IN LISTS _p7_modules)
    file(READ "${_p7_module}" _p7_text)
    string(REGEX MATCHALL "_json_(array_length|get_array_as_list|get_object_or_empty|get_object)\\(\"\\\${[A-Za-z_]+}\" \"[A-Za-z_]+\"" _p7_reads "${_p7_text}")
    foreach(_p7_read IN LISTS _p7_reads)
        string(REGEX REPLACE "^.*{([A-Za-z_]+)}\" \"([A-Za-z_]+)\"$" "\\1;\\2" _p7_read "${_p7_read}")
        list(GET _p7_read 0 _p7_var)
        list(GET _p7_read 1 _p7_key)
        set(_p7_table "")
        foreach(_p7_pair IN LISTS _p7_tables)
            if("${_p7_pair}" MATCHES "^${_p7_var}=(.+)$")
                set(_p7_table "${CMAKE_MATCH_1}")
            endif()
        endforeach()
        if("${_p7_table}" STREQUAL "")
            cmake_fatal("ASSERT" "Test 11: ${_p7_module} reads '${_p7_key}' from '${_p7_var}' - add the variable to _p7_tables")
        endif()
        if(NOT "${_SOLUTION_TYPES_${_p7_table}}" MATCHES "(^|;)${_p7_key}:")
            cmake_fatal("ASSERT" "Test 11: ${_p7_module} reads '${_p7_key}', which is not in _SOLUTION_TYPES_${_p7_table}")
        endif()
        math(EXPR _p7_read_count "${_p7_read_count} + 1")
    endforeach()
endforeach()
if(_p7_read_count LESS 60)
    cmake_fatal("ASSERT" "Test 11: only ${_p7_read_count} reads found, the search pattern no longer fits the modules")
endif()
dbg(${DBG_COMMON} "  ${_p7_read_count} reads of arrays and objects, all in the table" ID PHASE7_TEST)

# E004: wrong type. Text the output must contain, then CONTENT of the solution
function(_p7_type NEEDLE CONTENT)
    _p7_run("type: ${NEEDLE}" "E004" "{
    \"schemaVersion\": \"1.0\",
    \"solution\": { \"name\": \"Phase7Nested\", \"version\": \"0.1.0\" },
    ${CONTENT}
}
" "" "Solution.json: ${NEEDLE}")
endfunction()

_p7_run("solution as text" "E004" [=[{ "schemaVersion": "1.0", "solution": "x" }]=] ""
    "solution must be an object, got string")
_p7_type("settings must be an object, got string" [=["settings": "x"]=])
_p7_type("settings.sources must be an object, got string" [=["settings": { "sources": "glob" }]=])
_p7_type("externals must be an object, got array" [=["externals": [ { "path": "p" } ]]=])
_p7_type("externals.x must be an object, got string" [=["externals": { "x": "externals/x" }]=])
_p7_type("libraries must be an array, got object" [=["libraries": { "name": "L" }]=])
_p7_type("libraries must be an array, got null" [=["libraries": null]=])
_p7_type("libraries[0] must be an object, got string" [=["libraries": [ "L" ]]=])
_p7_type("libraries[1].dependencies must be an array, got string"
    [=["libraries": [ { "name": "A" }, { "name": "B", "dependencies": "A" } ]]=])
_p7_type("libraries[0].path must be a string, got null" [=["libraries": [ { "name": "L", "path": null } ]]=])
_p7_type("executables[0].external_options.x must be an object, got boolean"
    [=["executables": [ { "name": "X", "external_options": { "x": true } } ]]=])
_p7_type("tests[0].labels must be an array, got string" [=["tests": [ { "name": "T", "labels": "unit" } ]]=])
_p7_type("apps[0].core.externals must be an array, got string"
    [=["apps": [ { "name": "A", "core": { "externals": "x" } } ]]=])
_p7_type("apps[0].tests.targets[0].dependencies must be an array, got string"
    [=["apps": [ { "name": "A", "tests": { "targets": [ { "name": "U", "type": "unit", "dependencies": "L" } ] } } ]]=])
_p7_type("packages[0].contents[0].files must be an array, got string"
    [=["packages": [ { "name": "K", "contents": [ { "to": "x", "from": "lib", "files": "*" } ] } ]]=])

# E001: a path given but empty. "." is the project root on purpose.
foreach(_p7_kind IN ITEMS "libraries=Library" "executables=Executable" "tests=Test" "apps=App")
    string(REPLACE "=" ";" _p7_kind "${_p7_kind}")
    list(GET _p7_kind 0 _p7_block)
    list(GET _p7_kind 1 _p7_entity)
    _p7_codes("empty path in ${_p7_block}" "E001" "1.0" "${_p7_glob}"
        "\"${_p7_block}\": [ { \"name\": \"N\", \"path\": \"\" } ]" ""
        "${_p7_entity} 'N': 'path' field is empty")
endforeach()
_p7_codes("empty path of an app test" "E001" "1.0" "${_p7_glob}"
    "${_p7_app_head}, \"path\": \"app\", \"tests\": { \"framework\": \"doctest\",
        \"targets\": [ { \"name\": \"U\", \"type\": \"unit\", \"path\": \"\" } ] } } ]" ""
    "App 'P7App', test 'U': 'path' field is empty")
foreach(_p7_key IN ITEMS from headers_of binary_of output_dir_of)
    _p7_codes("package with empty ${_p7_key}" "E001" "1.0" "${_p7_glob}"
        "\"packages\": [ { \"name\": \"K\", \"contents\": [ { \"to\": \"x\", \"${_p7_key}\": \"\" } ] } ]" ""
        "Package 'K', contents[0]: '${_p7_key}' field is empty")
endforeach()
_p7_codes("package from the project root" "" "1.0" "${_p7_glob}"
    [=["packages": [ { "name": "K", "contents": [ { "to": "x", "from": ".", "files": [ "*.md" ] } ] } ]]=] "")

dbg(${DBG_COMMON} "  Wrong types E004, empty paths E001" ID PHASE7_TEST)

# ==============================================================================
# Summary
# ==============================================================================

dbgspace(ID PHASE7_TEST)
dbg(${DBG_OFTEN} "=== Phase 7 Test PASSED ===" ID PHASE7_TEST)
enddbgblock(ID PHASE7_TEST)

set(PHASE7_TEST_PASSED TRUE CACHE BOOL "Phase 7 Test passed" FORCE)
