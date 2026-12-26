# ==============================================================================
# CMakeCraft.cmake – Entry Point (relocatable)
# ==============================================================================
#
# Project:      CMakeCraft (CMake Architecture V2)
# Version:      0.21.0
# Date:         2026-12-26
#
# Description:
#   Single entry point of the CMakeCraft build system. Self-locating: all
#   build-system modules are loaded relative to this file (CMAKECRAFT_DIR),
#   so CMakeCraft can live anywhere (project snapshot, .externals/ checkout,
#   submodule, sibling directory).
#
#   Project-owned inputs stay relative to the CONSUMING project
#   (CMAKE_SOURCE_DIR): Solution.json, projects/, externals/, .externals/.
#
# Consumer usage (thin CMakeLists.txt):
#   cmake_minimum_required(VERSION 3.26)
#   project(<Name> LANGUAGES NONE)        # required since v0.13.0 (E005)
#   include("<path-to-cmakecraft>/CMakeCraft.cmake")
#
# Options:
#   -DBUILD_TESTS=ON|OFF          Build project tests (default: OFF)
#   -DRUN_BUILD_SYSTEM_TESTS=ON   Run phase tests (default: OFF; CMakeCraft
#                                 repo itself: use preset "craft-selftest")
#   -DTEST_PHASE=1..14            Specific phase(s) to test (default: all)
#   -DDEBUG_MESSAGES=ON|OFF       Debug output on/off (default: ON)
#   -DDEBUG_DEFAULT_LEVEL=1-5     Debug verbosity (default: 2)
#
# Changelog:
#   v0.21.0 (2026-12-26): Translations of Qt programs. A target lists its .ts
#                        files in Source.cmake, <Target>_TRANSLATIONS; lrelease
#                        and rcc build them in as :/i18n/<name>_<language>.qm
#                        together with :/i18n/qtbase_<language>.qm (texts of Qt
#                        itself). Works for libraries, executables, apps and
#                        tests; for a STATIC library the program calls
#                        Q_INIT_RESOURCE(<Target>_i18n). New codes: E110 target
#                        without Qt6, E111 file name without language or given
#                        twice, E506 Qt without lrelease or catalog. Without
#                        the list nothing changes. New: Translations.cmake,
#                        phase 14.
#   v0.20.0 (2026-12-26): Solution.json: every array, object and path field is
#                        checked for its type (E004, names the place:
#                        libraries[1].dependencies must be an array, got
#                        string). Before, a wrong type counted as "not there":
#                        "dependencies": "CoreLib" dropped the dependency
#                        without a message. null is a wrong type.
#                        Behavior: "path" given but empty aborts with E001 for
#                        libraries, executables, tests and apps (before: the
#                        whole project folder, for apps the default), as does
#                        an empty "from", "headers_of", "binary_of" or
#                        "output_dir_of" of a package. The project root is ".".
#   v0.19.0 (2026-12-26): E001 and E002 have one meaning each. E001 required
#                        field missing or empty, E002 no Solution.json. New:
#                        E006 field combination not allowed, E007 function
#                        called without a mandatory argument, E108 path does
#                        not exist (library, executable, package), E109
#                        headers_of a library without public headers (all were
#                        E001). Invalid JSON and a wrong schemaVersion format
#                        are E004 (were E002). E012 and E215 stay: not exactly
#                        one source field / version reference.
#                        Behavior: schemaVersion must be MAJOR.MINOR as a whole
#                        ("1.0-beta" was accepted); an empty tag, branch or
#                        commit aborts (an empty tag fetched the default
#                        branch). Phase 7 checks every code.
#   v0.18.0 (2026-12-26): One code per cause for the remaining codes, the
#                        same for every kind of target. New: W113 no source
#                        files (was W101, W403), W114 PCH header not found
#                        (was W101, W402), W306 fetched external not ready
#                        (was W101), W404 tests.targets empty (was W401).
#                        An empty Source.cmake is always W111. Invalid library
#                        type E003 -> E004, app without name always E401.
#                        Behavior: an invalid settings.sources.mode aborts
#                        with E004 (before: W101, went on with explicit).
#                        Phase 7 checks every code.
#   v0.17.0 (2026-12-26): One error code per cause for tests. Before, E301,
#                        E302 and E303 meant one thing for tests[] and another
#                        for app tests. The app numbers now apply to both.
#                        For tests[]: unknown framework E301 -> E302, source
#                        path missing E303 -> E305, source_from executable not
#                        found E302 -> E308 (new). App tests keep their codes.
#                        Phase 7 checks every code. Nothing to change in
#                        Solution.json.
#   v0.16.4 (2026-12-26): IntelliSense of the clang++ presets. win-ninja-clang
#                        (CMakePresets.json) carries the Visual Studio vendor
#                        block with intelliSenseMode "windows-clang-x64".
#                        Without it Visual Studio (seen with 18.13) reads
#                        clang++ code as C++17 and reports errors the compiler
#                        does not have (finding of Novaseed). The build is not
#                        affected. Consumers copy the block into their own
#                        CMakePresets.json. Presets and documentation only, no
#                        module changed.
#   v0.16.3 (2026-12-25): VS presets work in the Visual Studio IDE again.
#                        windows-vs-base (CMakePresets.json) names the
#                        generator "Visual Studio 18 2026", in this one place.
#                        Without a generator the IDE (Open Folder) does not
#                        search like CMake but takes Ninja, which fails with
#                        -A x64 (finding of Novaseed). The VS presets now
#                        need CMake 4.2 or newer; for another VS version
#                        change the line or pass -G. Consumers copy the line
#                        into their own CMakePresets.json. Presets and
#                        documentation only, no module changed.
#   v0.16.2 (2026-12-18): Visual Studio generator generic. The windows-vs-*
#                        presets (CMakePresets.json) name no generator: CMake
#                        takes the newest installed Visual Studio (VS 2026
#                        needs CMake 4.2 or newer). architecture and toolset
#                        use strategy "set": the ClangCL and ARM64 presets
#                        now really pass -T/-A to the VS generator (with
#                        "external" CMake ignored them and built x64 with
#                        cl), and a non-VS generator (old CMake,
#                        CMAKE_GENERATOR) stops with an error instead of
#                        falling back silently. Consumers copy the change
#                        into their own CMakePresets.json and configure an
#                        existing VS build folder once with --fresh.
#                        New W305 (Fetch.cmake 1.2.0): a FetchContent
#                        sub-build of another generator, platform or toolset
#                        is removed before FetchContent runs (E221 if that
#                        fails), instead of CMake's "Does not match the
#                        generator used previously" from inside FetchContent.
#                        The top-level cache CMake checks before CMakeCraft
#                        runs: there --fresh stays necessary.
#   v0.16.1 (2026-12-16): discover: cases with ";" in the name keep labels
#                        and timeout (v0.16.0 set them over TEST_LIST, which
#                        splits such names; finding of Novaseed). catch2 and
#                        doctest cases are listed by CMakeCraft
#                        (TestDiscoverList.cmake), name and properties written
#                        together; googletest via the module's PROPERTIES,
#                        labels separated by "\;". catch_discover_tests kept
#                        only the first label, doctest's script split names at
#                        ";" into tests that passed without selecting a case.
#                        No framework script needed: E307 no longer raised.
#   v0.16.0 (2026-12-16): Test cases registered one by one. New field
#                        "discover": true on tests[] and
#                        apps[].tests.targets[] registers each case as CTest
#                        test "<Target>: <case>" (catch2, googletest, doctest),
#                        listed when ctest runs (PRE_TEST, per configuration).
#                        timeout, labels and parallel=false apply per case,
#                        catch2 adds SKIP_RETURN_CODE 4. Not built ->
#                        <Target>_NOT_BUILT, no case -> <Target>_NO_TESTS, both
#                        failing. doctest needs doctestAddTests.cmake in its
#                        external, else E307. Without the field nothing
#                        changes. New: TestDiscover.cmake, phase 13.
#   v0.15.0 (2026-11-26): Target "docs" for the API reference. New block
#                        "documentation": { "doxygen": { "doxyfile": "...",
#                        "target": "docs" } } runs Doxygen with the project's
#                        own Doxyfile, unchanged, in the project root; not
#                        part of ALL; Doxygen's exit code is passed through.
#                        Doxygen missing -> W202, the target fails when built;
#                        Doxyfile missing -> E107. Without the block nothing
#                        changes. schemaVersion stays 1.0. New:
#                        Documentation.cmake, phase 12.
#   v0.14.1 (2026-11-09): Explicit entry point /ENTRY:WinMainCRTStartup for
#                        Windows GUI executables that link Qt6 (MSVC and
#                        clang, MSVC ABI; Qt6.cmake 1.1.0). Qt6EntryPoint.lib
#                        defines WinMain and wWinMain; lld-link warned on
#                        every link, link.exe chose the same silently.
#                        Phase 9 test 11.
#   v0.14.0 (2026-11-07): "compile_options" for libraries[] (PRIVATE, after
#                        apply_compiler_options; E105 on INTERFACE). Source
#                        package of a STATIC library: packages[] entry with
#                        "library" -> sources, headers, generated plain
#                        CMakeLists.txt (language rules, compile_options
#                        verbatim, CXX_* as in the solution), local header
#                        externals as transferred INTERFACE targets, VERSION,
#                        SHA256SUMS; E106. craft_language_rules() as single
#                        source of the language-rule switches. Files the
#                        package script writes (also .zip.sha256) use LF on
#                        every platform. New: SourcePackage.cmake, phase 11.
#   v0.13.1 (2026-10-24): /bigobj for every target CMakeCraft creates, every
#                        configuration, MSVC only. Testing (/O2 + /Zi) broke
#                        the limit of 2^16 sections per object file (C1128)
#                        in large files of LumiViz. CompilerOptions.cmake 1.2.0.
#   v0.13.0 (2026-10-24): the Testing configuration is optimized, with asserts
#                        and debug info (MSVC /O2 /Ob1 /Zi, linker /DEBUG
#                        /INCREMENTAL:NO; GCC/Clang -O2 -g; no NDEBUG) - until
#                        now it had no flags at all (/Od, -O0). New module
#                        core/Configurations.cmake.
#                        The consumer's top-level CMakeLists.txt needs the line
#                        project(<Name> LANGUAGES NONE), otherwise E005.
#                        Without it CMake enabled the compilers under old
#                        policies: CMAKE_MSVC_RUNTIME_LIBRARY was ignored and
#                        Testing built with the static CRT (/MT).
#                        Existing build directories: configure with --fresh.
#   v0.12.0 (2026-10-23): MSVC compiles the files of a target in parallel
#                        (/MP<n>). New field settings.msvc.parallel_compile,
#                        default 8; 0 or 1 switch it off. Applies to every
#                        target CMakeCraft creates (libraries, executables,
#                        apps incl. their test targets, tests), only when the
#                        compiler is MSVC - clang-cl, Clang and GCC unchanged.
#                        New error code E004 (invalid value in settings).
#   v0.11.1 (2026-10-11): the deploy target of an archive external writes no
#                        deploy recipe file under the Visual Studio generators
#                        (MSBuild warning on every build in projects that
#                        redirect IntDir through Directory.Build.targets).
#                        CMakeCraftPackage.cmake 1.1.1.
#   v0.11.0 (2026-10-09): runtime files of an archive external are copied by a
#                        target of their own (<executable>_deploy_<external>)
#                        that the executable depends on, no longer as a
#                        POST_BUILD step. The copy runs on every build - after
#                        a change of the pinned package version the new files
#                        arrive without linking the executable again.
#                        CMakeCraftPackage.cmake 1.1.0 (argument NAME).
#                        App test targets (apps[].tests.targets[]) know
#                        "compile_options".
#   v0.10.0 (2026-10-09): build and consume prebuilt packages. New block
#                        "packages" (target package_<name> writes folder, zip
#                        and checksum to out/package/), new external kind
#                        "archive" (pinned download with checksum, include
#                        path, define, files next to the executable), and the
#                        standalone CMakeCraftPackage.cmake behind it.
#                        Libraries: "output_name" and "defines"; {version} in
#                        defines of libraries and executables. Nothing is
#                        active unless a project uses it. Requires CMake 3.26.
#   v0.9.2 (2026-10-05): external_options of app test targets
#                        (apps[].tests.targets[]) are applied - until now the
#                        test target received every external with empty
#                        options. Entries that were silently ignored take
#                        effect for the first time. The test framework
#                        external stays without options.
#                        lua54: documented default of LUA_EMBEDDED corrected
#                        to false (dynamic); the 'default true' block never
#                        took effect and is removed. No behaviour change.
#   v0.9.1 (2026-08-27): aborted clones in .externals/ are detected and removed
#                        instead of being mistaken for a cached version. The
#                        check pins git to the directory - asked from inside,
#                        git walks up into the consuming project's repository
#                        and reports debris as complete. New: W303, E219.
#   v0.9.0 (2026-08-08): first publicly usable version - dual license MIT/
#                        Apache-2.0, third-party notices, consumer bootstrap
#                        template under templates/consumer/. BASS is no longer
#                        shipped (proprietary): externals/bass/ holds only
#                        SETUP.md. No functional change to the build system.
#   v0.8.0 (2026-07-20): dependencies array for app test targets
#   v0.7.1 (2026-07-18): enable_testing() moved before app container tests
#   v0.7.0 (2026-07-18): relocatable entry point (CMAKECRAFT_DIR), phase-test
#                        block reactivated (was commented out)
#   v0.6.x (2026-07-17): case fixes (lowercase), packages/ tracked, selftest preset
#   v0.5.0 (2025-12-17): Phase 8 (App-Container)
#
# ==============================================================================

# Include guard (a consumer must not load the build system twice)
if(DEFINED CMAKECRAFT_INCLUDED)
    return()
endif()
set(CMAKECRAFT_INCLUDED TRUE)

# ==============================================================================
# Self-location: CMAKECRAFT_DIR points to the module tree of THIS checkout
# ==============================================================================

set(CMAKECRAFT_ROOT "${CMAKE_CURRENT_LIST_DIR}")
set(CMAKECRAFT_DIR  "${CMAKE_CURRENT_LIST_DIR}/cmake")

# ==============================================================================
# Options
# ==============================================================================

option(BUILD_TESTS "Build project tests" OFF)
# Default OFF: consumer projects do not need the build-system self-tests.
# In the CMakeCraft repo itself: use preset "craft-selftest" (or -DRUN_BUILD_SYSTEM_TESTS=ON).
option(RUN_BUILD_SYSTEM_TESTS "Run build system phase tests" OFF)
set(TEST_PHASE "" CACHE STRING "Specific phase to test (empty = all completed phases)")

# ==============================================================================
# Phase 1: Core Modules (Order Matters!)
# ==============================================================================

include("${CMAKECRAFT_DIR}/core/Errors.cmake")
include("${CMAKECRAFT_DIR}/core/Debug.cmake")
include("${CMAKECRAFT_DIR}/core/Json.cmake")
include("${CMAKECRAFT_DIR}/core/Validation.cmake")
include("${CMAKECRAFT_DIR}/core/Context.cmake")
include("${CMAKECRAFT_DIR}/core/SourceCollect.cmake")
include("${CMAKECRAFT_DIR}/core/OutputDirs.cmake")
include("${CMAKECRAFT_DIR}/core/Warnings.cmake")
include("${CMAKECRAFT_DIR}/core/CompilerOptions.cmake")
include("${CMAKECRAFT_DIR}/core/Configurations.cmake")

# ==============================================================================
# Build System Info (via Debug Module)
# ==============================================================================

dbg_init(ID CMAKE_MAIN LEVEL ${DBG_SHOW_MUCH} SWITCH ON TAG "CMake")

dbg(${DBG_OFTEN} "=== CMakeCraft (CMake Architecture V2) ===" ID CMAKE_MAIN)
dbg(${DBG_COMMON} "CMakeCraft Dir: ${CMAKECRAFT_DIR}" ID CMAKE_MAIN)
dbg(${DBG_COMMON} "CMake Version: ${CMAKE_VERSION}" ID CMAKE_MAIN)
dbg(${DBG_COMMON} "Generator: ${CMAKE_GENERATOR}" ID CMAKE_MAIN)
dbg(${DBG_COMMON} "Build Tests: ${BUILD_TESTS}" ID CMAKE_MAIN)
dbg(${DBG_COMMON} "Build System Tests: ${RUN_BUILD_SYSTEM_TESTS}" ID CMAKE_MAIN)

# ==============================================================================
# Phase 2: Solution Configuration (reads <project>/Solution.json)
# ==============================================================================

include("${CMAKECRAFT_DIR}/project/Solution.cmake")

# ==============================================================================
# Project Definition (with values from Solution.json)
# ==============================================================================

# The consumer's top-level CMakeLists.txt must call project() literally
# (project(<Name> LANGUAGES NONE) is enough). Without it CMake inserts
# project(Project) on line 1 - before cmake_minimum_required() - and enables
# C/CXX under old policies: CMAKE_MSVC_RUNTIME_LIBRARY is ignored, and a
# configuration without default flags (Testing) compiles with the static CRT.
file(STRINGS "${CMAKE_SOURCE_DIR}/CMakeLists.txt" _craft_top_project
    REGEX "^[ \t]*[pP][rR][oO][jJ][eE][cC][tT][ \t]*\\(")
if(NOT _craft_top_project)
    cmake_fatal("E005" "${CMAKE_SOURCE_DIR}/CMakeLists.txt has no project() line. Add 'project(<Name> LANGUAGES NONE)' directly after cmake_minimum_required() - name and version still come from Solution.json. Then configure with --fresh.")
endif()
unset(_craft_top_project)

get_property(_sol_name GLOBAL PROPERTY SOLUTION_NAME)
get_property(_sol_version GLOBAL PROPERTY SOLUTION_VERSION)

project(
    "${_sol_name}"
    VERSION "${_sol_version}"
    LANGUAGES C CXX
)

dbg(${DBG_COMMON} "Project: ${PROJECT_NAME} v${PROJECT_VERSION}" ID CMAKE_MAIN)

craft_setup_testing_configuration()

# ==============================================================================
# Testing (ctest) — MUSS vor allen add_test()-Aufrufen aktiv sein.
# App-Container-Tests werden bereits in Apps.cmake registriert; stand
# enable_testing() erst in Tests.cmake, wurden sie stillschweigend verworfen.
# ==============================================================================

if(BUILD_TESTS)
    enable_testing()
endif()

# ==============================================================================
# Phase 5 & 6: Externals (Local + Fetched) — BEFORE Libraries and Executables!
# ==============================================================================

include("${CMAKECRAFT_DIR}/project/Externals.cmake")

# ==============================================================================
# Phase 4: Libraries — BEFORE Executables!
# ==============================================================================

include("${CMAKECRAFT_DIR}/project/Libraries.cmake")

# ==============================================================================
# Phase 3: Executables
# ==============================================================================

include("${CMAKECRAFT_DIR}/project/Executables.cmake")

# ==============================================================================
# Phase 8: App-Container
# ==============================================================================

include("${CMAKECRAFT_DIR}/project/Apps.cmake")

# ==============================================================================
# Phase 10: Packages (targets package_<name>; needs the targets above)
# ==============================================================================

include("${CMAKECRAFT_DIR}/project/Packages.cmake")

# ==============================================================================
# Phase 12: Documentation (target docs from "documentation.doxygen")
# ==============================================================================

include("${CMAKECRAFT_DIR}/project/Documentation.cmake")

# ==============================================================================
# Phase 7: Tests (only when BUILD_TESTS is enabled)
# ==============================================================================

if(BUILD_TESTS)
    include("${CMAKECRAFT_DIR}/project/Tests.cmake")
endif()

# ==============================================================================
# Close Main Debug Block
# ==============================================================================

dbgspace(ID CMAKE_MAIN)
dbg(${DBG_OFTEN} "=== Configuration Complete ===" ID CMAKE_MAIN)
enddbgblock(ID CMAKE_MAIN)

# ==============================================================================
# Build System Tests (optional, after pipeline)
# ==============================================================================

if(RUN_BUILD_SYSTEM_TESTS)

    dbg_init(ID BUILD_TEST LEVEL ${DBG_SHOW_ALL} SWITCH ON TAG "BuildTest")
    dbg(${DBG_OFTEN} "Running Build System Tests..." ID BUILD_TEST)

    if(NOT "${TEST_PHASE}" STREQUAL "")
        dbg(${DBG_COMMON} "Testing phase(s): ${TEST_PHASE}" ID BUILD_TEST)
    else()
        dbg(${DBG_COMMON} "Testing all completed phases" ID BUILD_TEST)
    endif()

    foreach(_craft_phase RANGE 1 14)
        if("${TEST_PHASE}" STREQUAL "" OR "${_craft_phase}" IN_LIST TEST_PHASE)
            dbgspace(ID BUILD_TEST)
            include("${CMAKECRAFT_DIR}/buildSystemTest/phase${_craft_phase}.cmake")
        endif()
    endforeach()
    unset(_craft_phase)

    dbgspace(ID BUILD_TEST)
    dbg(${DBG_OFTEN} "Build System Tests completed" ID BUILD_TEST)
    enddbgblock(ID BUILD_TEST)

endif()

# ==============================================================================
# Cleanup
# ==============================================================================

unset(_sol_name)
unset(_sol_version)
