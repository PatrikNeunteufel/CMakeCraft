# ==============================================================================
# Phase14.cmake – Build System Test for Qt Translations
# ==============================================================================
#
# Test:         Phase 14
# Version:      1.0.0
# Date:         2026-12-26
# Part of:      CMake Architecture
#
# Description:
#   Tests (CMakeCraft v0.21.0), list <Target>_TRANSLATIONS in Source.cmake:
#   - Wrong entries abort while configuring: target without Qt6 (E110),
#     missing file (E108), no .ts, no language in the name, two files of the
#     same name (E111), Qt without catalog qtbase_<language>.qm (E506)
#   - A source package of a library with translations aborts (E106)
#   - Every kind of target carries its files as resource :/i18n: executable,
#     STATIC library, app core, app runner, app test, tests[] (own files and
#     those of source_from); each program loads them and checks the texts
#   - pt_BR is taken as a whole (qtbase_pt_BR.qm, not qtbase_BR.qm); two files
#     of one language share one qtbase_<language>.qm
#   - A changed .ts file reaches the program with the next build
#
#   Everything is written below <build>/phase14/. The nested projects use the
#   generator, compilers and Qt of this build. Without Qt6 only E108, E110 and
#   E111 are tested.
#
# ==============================================================================

include_guard(GLOBAL)

dbg_init(ID PHASE14_TEST LEVEL ${DBG_SHOW_ALL} SWITCH ON TAG "Phase14")
dbg(${DBG_OFTEN} "=== Phase 14 Test Start ===" ID PHASE14_TEST)

set(_p14_dir "${CMAKE_BINARY_DIR}/phase14")
file(REMOVE_RECURSE "${_p14_dir}")
file(MAKE_DIRECTORY "${_p14_dir}")

# Generator, platform and compilers of this build for the nested projects
set(_p14_gen_args -G "${CMAKE_GENERATOR}")
if(CMAKE_GENERATOR_PLATFORM)
    list(APPEND _p14_gen_args -A "${CMAKE_GENERATOR_PLATFORM}")
endif()
if(CMAKE_GENERATOR_TOOLSET)
    list(APPEND _p14_gen_args -T "${CMAKE_GENERATOR_TOOLSET}")
endif()
if(CMAKE_MAKE_PROGRAM)
    list(APPEND _p14_gen_args "-DCMAKE_MAKE_PROGRAM=${CMAKE_MAKE_PROGRAM}")
endif()
list(APPEND _p14_gen_args
    "-DCMAKE_CXX_COMPILER=${CMAKE_CXX_COMPILER}"
    "-DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}"
    "-DBUILD_TESTS=ON")
get_property(_p14_multi_config GLOBAL PROPERTY GENERATOR_IS_MULTI_CONFIG)
if(NOT _p14_multi_config)
    list(APPEND _p14_gen_args "-DCMAKE_BUILD_TYPE=Debug")
endif()

set(_p14_qt_prefix "")
if(TARGET Qt6::Core)
    get_property(_p14_qt_prefix GLOBAL PROPERTY QT6_PREFIX)
    list(APPEND _p14_gen_args "-DCMAKE_PREFIX_PATH=${_p14_qt_prefix}")
endif()

# Writes CMakeLists.txt and Solution.json of a nested CMakeCraft consumer and
# configures it; ARGN = further lines for CMakeLists.txt
function(_p14_configure DIR SOLUTION_JSON OUT_RESULT OUT_OUTPUT)
    file(WRITE "${DIR}/CMakeLists.txt"
        "cmake_minimum_required(VERSION 3.26)\n"
        "project(Phase14Nested LANGUAGES NONE)\n"
        "include(\"${CMAKECRAFT_ROOT}/CMakeCraft.cmake\")\n"
        ${ARGN})
    file(WRITE "${DIR}/Solution.json" "${SOLUTION_JSON}")
    execute_process(
        COMMAND "${CMAKE_COMMAND}" -S "${DIR}" -B "${DIR}/build" ${_p14_gen_args}
        RESULT_VARIABLE _result
        OUTPUT_VARIABLE _output
        ERROR_VARIABLE _output)
    set(${OUT_RESULT} "${_result}" PARENT_SCOPE)
    set(${OUT_OUTPUT} "${_output}" PARENT_SCOPE)
endfunction()

# Writes a .ts file with one text: context "Demo", source "Hello"
function(_p14_write_ts FILE LANGUAGE TEXT)
    file(WRITE "${FILE}"
        "<?xml version=\"1.0\" encoding=\"utf-8\"?>\n<!DOCTYPE TS>\n"
        "<TS version=\"2.1\" language=\"${LANGUAGE}\" sourcelanguage=\"en\">\n"
        "<context><name>Demo</name><message><source>Hello</source>"
        "<translation>${TEXT}</translation></message></context>\n</TS>\n")
endfunction()

# ==============================================================================
# Test 1: Module loaded
# ==============================================================================

dbg(${DBG_COMMON} "Test 1: Function..." ID PHASE14_TEST)

if(NOT COMMAND _craft_apply_translations)
    cmake_fatal("ASSERT" "_craft_apply_translations() is not defined")
endif()

# ==============================================================================
# Test 2: Wrong entries abort with their code
# ==============================================================================
# One project, configured again for each case (the compiler is checked once).

dbg(${DBG_COMMON} "Test 2: Wrong entries..." ID PHASE14_TEST)

set(_p14_cases "${_p14_dir}/cases")
file(WRITE "${_p14_cases}/app/main.cpp" "int main() { return 0; }\n")
_p14_write_ts("${_p14_cases}/ts/app_de.ts" "de" "Hallo")
_p14_write_ts("${_p14_cases}/ts/more/app_de.ts" "de" "Hallo")
_p14_write_ts("${_p14_cases}/ts/app.ts" "de" "Hallo")
_p14_write_ts("${_p14_cases}/ts/app_xx.ts" "xx" "Hallo")
file(WRITE "${_p14_cases}/ts/app_de.txt" "no translation\n")

set(_p14_qt_external [=["Qt6": { "system": true, "package": "Qt6", "components": [ "Core" ] }]=])

# ENTRY: value of Case_TRANSLATIONS; ARGN: texts the output must contain
function(_p14_expect_failure NAME WITH_QT ENTRY)
    file(WRITE "${_p14_cases}/app/Source.cmake"
        "set(Case_SOURCES \"\${CMAKE_CURRENT_LIST_DIR}/main.cpp\")\n"
        "set(Case_TRANSLATIONS ${ENTRY})\n")
    set(_externals "")
    set(_uses "")
    if(WITH_QT)
        set(_externals "${_p14_qt_external}")
        set(_uses "\"Qt6\"")
    endif()
    _p14_configure("${_p14_cases}" "{
    \"schemaVersion\": \"1.0\",
    \"solution\": { \"name\": \"P14Cases\", \"version\": \"1.0.0\" },
    \"externals\": { ${_externals} },
    \"executables\": [ { \"name\": \"Case\", \"type\": \"CONSOLE\", \"path\": \"app\", \"externals\": [ ${_uses} ] } ]
}" _r _o)
    if(_r EQUAL 0)
        cmake_fatal("ASSERT" "Test 2 ${NAME}: configure must fail:\n${_o}")
    endif()
    foreach(_needle IN LISTS ARGN)
        string(FIND "${_o}" "${_needle}" _pos)
        if(_pos EQUAL -1)
            cmake_fatal("ASSERT" "Test 2 ${NAME}: output lacks '${_needle}':\n${_o}")
        endif()
    endforeach()
    dbg(${DBG_RARE} "  ${NAME}: ${ARGN}" ID PHASE14_TEST)
endfunction()

set(_p14_ts "\"\${CMAKE_CURRENT_LIST_DIR}/../ts")
_p14_expect_failure("no-qt"       FALSE "${_p14_ts}/app_de.ts\"" "[E110]" "Case_TRANSLATIONS")
_p14_expect_failure("missing"     FALSE "${_p14_ts}/none_de.ts\"" "[E108]" "none_de.ts")
_p14_expect_failure("no-ts"       FALSE "${_p14_ts}/app_de.txt\"" "[E111]" "app_de.txt")
_p14_expect_failure("no-language" FALSE "${_p14_ts}/app.ts\"" "[E111]" "app.ts")
_p14_expect_failure("same-name"   FALSE "${_p14_ts}/app_de.ts\" ${_p14_ts}/more/app_de.ts\"" "[E111]" "app_de")
if(_p14_qt_prefix)
    _p14_expect_failure("no-catalog" TRUE "${_p14_ts}/app_xx.ts\"" "[E506]" "qtbase_xx.qm")
endif()

if(_p14_qt_prefix)

# ==============================================================================
# Nested project: every kind of target with translations
# ==============================================================================

set(_p14_proj "${_p14_dir}/targets")
file(COPY "${CMAKE_SOURCE_DIR}/externals/doctest/doctest.h" DESTINATION "${_p14_proj}/externals/doctest")

# shown(): "<text of the .ts>|<text of Qt itself>"
file(WRITE "${_p14_proj}/common/show.hpp" [==[
#pragma once
#include <QCoreApplication>
#include <QString>
#include <QTranslator>

inline QString shown(const QString& name, const QString& code)
{
    QTranslator own;
    QTranslator qt;
    if (!own.load(":/i18n/" + name + "_" + code + ".qm")) return "no " + name;
    if (!qt.load(":/i18n/qtbase_" + code + ".qm")) return "no qtbase";
    return own.translate("Demo", "Hello") + "|" + qt.translate("QPlatformTheme", "Cancel");
}
]==])

# --- executable (two languages, two files of one language) and STATIC library
file(WRITE "${_p14_proj}/exec/part.cpp" "int part() { return 7; }\n")
file(WRITE "${_p14_proj}/exec/main.cpp" [==[
#include "../common/show.hpp"
#include <cstdio>
void libInit();
int part();
int main(int argc, char** argv)
{
    QCoreApplication app(argc, argv);
    libInit();
    std::printf("app_de=%s\n", qPrintable(shown("app", "de")));
    std::printf("extra_de=%s\n", qPrintable(shown("extra", "de")));
    std::printf("app_pt_BR=%s\n", qPrintable(shown("app", "pt_BR")));
    std::printf("lib_de=%s\n", qPrintable(shown("lib", "de")));
    return part() == 7 ? 0 : 1;
}
]==])
# A relative path counts from the folder of Source.cmake
file(WRITE "${_p14_proj}/exec/Source.cmake" [==[
set(TrApp_SOURCES "${CMAKE_CURRENT_LIST_DIR}/main.cpp" "${CMAKE_CURRENT_LIST_DIR}/part.cpp")
set(TrApp_TRANSLATIONS "${CMAKE_CURRENT_LIST_DIR}/../ts/app_de.ts" "../ts/app_pt_BR.ts" "../ts/extra_de.ts")
]==])
file(WRITE "${_p14_proj}/lib/lib.cpp" [==[
#include <QtCore/qglobal.h>
#include <QtCore/qresource.h>
void libInit() { Q_INIT_RESOURCE(Tr_Lib_i18n); }
]==])
file(WRITE "${_p14_proj}/lib/Source.cmake" [==[
set(Tr.Lib_SOURCES "${CMAKE_CURRENT_LIST_DIR}/lib.cpp")
set(Tr.Lib_TRANSLATIONS "${CMAKE_CURRENT_LIST_DIR}/../ts/lib_de.ts")
]==])

# --- tests[] with source_from: files of the executable and own files
file(WRITE "${_p14_proj}/tests/own.cpp" [==[
#define DOCTEST_CONFIG_IMPLEMENT_WITH_MAIN
#include <doctest.h>
#include "../common/show.hpp"
int part();
TEST_CASE("translations")
{
    CHECK(part() == 7);
    CHECK((shown("app", "de") == "Hallo|Abbrechen"));
    CHECK((shown("own", "de") == "Test|Abbrechen"));
}
]==])
file(WRITE "${_p14_proj}/tests/Source.cmake" [==[
set(Tr_Tests_SOURCES "${CMAKE_CURRENT_LIST_DIR}/own.cpp")
set(Tr_Tests_TRANSLATIONS "${CMAKE_CURRENT_LIST_DIR}/../ts/own_de.ts")
]==])

# --- app: core, runner, app test
file(WRITE "${_p14_proj}/cont/include/core.hpp" "#pragma once\nvoid coreInit();\n")
file(WRITE "${_p14_proj}/cont/src/core.cpp" [==[
#include "core.hpp"
#include <QtCore/qresource.h>
void coreInit() { Q_INIT_RESOURCE(TrCont_Core_i18n); }
]==])
file(WRITE "${_p14_proj}/cont/src/Source.cmake" [==[
set(TrCont.Core_SOURCES "${CMAKE_CURRENT_LIST_DIR}/core.cpp")
set(TrCont.Core_TRANSLATIONS "${CMAKE_CURRENT_LIST_DIR}/../../ts/core_de.ts")
]==])
file(WRITE "${_p14_proj}/cont/main/main.cpp" [==[
#include "core.hpp"
#include "../../common/show.hpp"
#include <cstdio>
int main(int argc, char** argv)
{
    QCoreApplication app(argc, argv);
    coreInit();
    std::printf("core_de=%s\n", qPrintable(shown("core", "de")));
    std::printf("run_de=%s\n", qPrintable(shown("run", "de")));
    return 0;
}
]==])
file(WRITE "${_p14_proj}/cont/main/Source.cmake" [==[
set(TrCont_SOURCES "${CMAKE_CURRENT_LIST_DIR}/main.cpp")
set(TrCont_TRANSLATIONS "${CMAKE_CURRENT_LIST_DIR}/../../ts/run_de.ts")
]==])
file(WRITE "${_p14_proj}/cont/tests/unit/ContTests/cont.cpp" [==[
#define DOCTEST_CONFIG_IMPLEMENT_WITH_MAIN
#include <doctest.h>
#include "../../../../common/show.hpp"
TEST_CASE("translations") { CHECK((shown("ct", "de") == "AppTest|Abbrechen")); }
]==])
file(WRITE "${_p14_proj}/cont/tests/unit/ContTests/Source.cmake" [==[
set(TrCont.ContTests_SOURCES "${CMAKE_CURRENT_LIST_DIR}/cont.cpp")
set(TrCont.ContTests_TRANSLATIONS "${CMAKE_CURRENT_LIST_DIR}/../../../../ts/ct_de.ts")
]==])

_p14_write_ts("${_p14_proj}/ts/app_de.ts" "de" "Hallo")
_p14_write_ts("${_p14_proj}/ts/app_pt_BR.ts" "pt_BR" "Ola")
_p14_write_ts("${_p14_proj}/ts/extra_de.ts" "de" "Extra")
_p14_write_ts("${_p14_proj}/ts/lib_de.ts" "de" "Bibliothek")
_p14_write_ts("${_p14_proj}/ts/own_de.ts" "de" "Test")
_p14_write_ts("${_p14_proj}/ts/core_de.ts" "de" "Kern")
_p14_write_ts("${_p14_proj}/ts/run_de.ts" "de" "Start")
_p14_write_ts("${_p14_proj}/ts/ct_de.ts" "de" "AppTest")

set(_p14_json [==[
{
    "schemaVersion": "1.0",
    "solution": { "name": "P14Targets", "version": "1.0.0" },
    "externals": {
        "doctest": { "path": "externals/doctest" },
        "Qt6": { "system": true, "package": "Qt6", "components": [ "Core" ] }
    },
    "libraries": [
        { "name": "Tr.Lib", "type": "STATIC", "version": "1.0.0", "path": "lib", "externals": [ "Qt6" ] }
    ],
    "executables": [
        { "name": "TrApp", "type": "CONSOLE", "path": "exec", "dependencies": [ "Tr.Lib" ], "externals": [ "Qt6" ] }
    ],
    "apps": [
        {
            "name": "TrCont", "path": "cont",
            "core": { "externals": [ "Qt6" ] },
            "runner": { "type": "CONSOLE", "externals": [ "Qt6" ] },
            "tests": {
                "framework": "doctest",
                "targets": [ { "name": "ContTests", "type": "unit", "path": "tests/unit/ContTests", "externals": [ "Qt6" ] } ]
            }
        }
    ],
    "tests": [
        { "name": "Tr_Tests", "type": "unit", "framework": "doctest", "path": "tests",
          "source_from": "TrApp", "exclude_sources": [ "main.cpp" ], "externals": [ "Qt6" ] }
    ]@PACKAGES@
}
]==])

# ==============================================================================
# Test 3: Source package of a library with translations -> E106
# ==============================================================================

dbg(${DBG_COMMON} "Test 3: Source package..." ID PHASE14_TEST)

string(REPLACE "@PACKAGES@" ", \"packages\": [ { \"name\": \"trlib\", \"library\": \"Tr.Lib\" } ]"
    _p14_json_pkg "${_p14_json}")
_p14_configure("${_p14_proj}" "${_p14_json_pkg}" _p14_result _p14_output)
if(_p14_result EQUAL 0 OR NOT _p14_output MATCHES "\\[E106\\]" OR NOT _p14_output MATCHES "has translations")
    cmake_fatal("ASSERT" "Source package of a library with translations must abort with E106 (exit ${_p14_result}):\n${_p14_output}")
endif()

# ==============================================================================
# Test 4: Build, texts in every kind of target
# ==============================================================================

dbg(${DBG_COMMON} "Test 4: Texts in every kind of target..." ID PHASE14_TEST)

string(REPLACE "@PACKAGES@" "" _p14_json "${_p14_json}")
_p14_configure("${_p14_proj}" "${_p14_json}" _p14_result _p14_output
    "foreach(_t IN ITEMS TrApp TrCont Tr_Tests TrCont.ContTests)\n"
    "  file(GENERATE OUTPUT \"\${CMAKE_BINARY_DIR}/path_\${_t}_$<CONFIG>.txt\" CONTENT \"$<TARGET_FILE:\${_t}>\")\n"
    "endforeach()\n")
if(NOT _p14_result EQUAL 0)
    cmake_fatal("ASSERT" "Configure of the nested project failed (exit ${_p14_result}):\n${_p14_output}")
endif()

function(_p14_build)
    execute_process(
        COMMAND "${CMAKE_COMMAND}" --build "${_p14_proj}/build" --config Debug --parallel 8
        RESULT_VARIABLE _result OUTPUT_VARIABLE _output ERROR_VARIABLE _output)
    if(NOT _result EQUAL 0)
        cmake_fatal("ASSERT" "Build of the nested project failed (exit ${_result}):\n${_output}")
    endif()
endfunction()

# Runs TARGET; ARGN = texts its output must contain
function(_p14_run TARGET)
    file(READ "${_p14_proj}/build/path_${TARGET}_Debug.txt" _exe)
    execute_process(
        COMMAND "${CMAKE_COMMAND}" -E env --modify "PATH=path_list_prepend:${_p14_qt_prefix}/bin" -- "${_exe}"
        RESULT_VARIABLE _result OUTPUT_VARIABLE _output ERROR_VARIABLE _output)
    if(NOT _result EQUAL 0)
        cmake_fatal("ASSERT" "${TARGET} failed (exit ${_result}):\n${_output}")
    endif()
    foreach(_needle IN LISTS ARGN)
        string(FIND "${_output}" "${_needle}" _pos)
        if(_pos EQUAL -1)
            cmake_fatal("ASSERT" "${TARGET}: output lacks '${_needle}':\n${_output}")
        endif()
    endforeach()
    dbg(${DBG_RARE} "  ${TARGET}: ${ARGN}" ID PHASE14_TEST)
endfunction()

_p14_build()
_p14_run(TrApp "app_de=Hallo|Abbrechen" "extra_de=Extra|Abbrechen" "app_pt_BR=Ola|Cancelar" "lib_de=Bibliothek|Abbrechen")
_p14_run(TrCont "core_de=Kern|Abbrechen" "run_de=Start|Abbrechen")
_p14_run(Tr_Tests)
_p14_run(TrCont.ContTests)

# ==============================================================================
# Test 5: A changed .ts file reaches the program with the next build
# ==============================================================================

dbg(${DBG_COMMON} "Test 5: Changed .ts file..." ID PHASE14_TEST)

_p14_write_ts("${_p14_proj}/ts/app_de.ts" "de" "Servus")
_p14_build()
_p14_run(TrApp "app_de=Servus|Abbrechen" "app_pt_BR=Ola|Cancelar")

else()
    dbg(${DBG_COMMON} "Tests 3-5 skipped: Qt6 not found" ID PHASE14_TEST)
endif()

# ==============================================================================
# Summary
# ==============================================================================

dbg(${DBG_OFTEN} "=== Phase 14 Test PASSED ===" ID PHASE14_TEST)
enddbgblock(ID PHASE14_TEST)

set(PHASE14_TEST_PASSED TRUE CACHE BOOL "Phase 14 Test passed" FORCE)
