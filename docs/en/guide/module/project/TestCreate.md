# TestCreate.cmake — Module Documentation

> **Version:** 1.1.6  
> **Date:** 2026-12-26  
> **Type:** ModuleDoc  
> **Status:** In Development (Pre-Release)  
> **Based on:** ModuleDoc v0.5, master_concept v0.5, guidelines v0.5  
> **Target Audience:** Build system developers  
> **Language:** English  
> **German:** [TestCreate.md](../../../../de/guide/module/project/TestCreate.md)  
> **Module:** [`cmake/project/TestCreate.cmake`](../../../../../cmake/project/TestCreate.cmake)  
> **Module Version:** 1.2.0

---

## Table of Contents

1. [Overview](#1-overview)
2. [Dependencies](#2-dependencies)
3. [API Reference](#3-api-reference)
4. [Processing](#4-processing)
5. [Framework Integration](#5-framework-integration)
6. [CTest Registration](#6-ctest-registration)
7. [Error Handling](#7-error-handling)
8. [See Also](#8-see-also)
9. [Changelog](#changelog)

---

## 1. Overview

The `TestCreate.cmake` module **creates test targets** from a prepared context. It handles framework integration, CTest registration and dependencies.

### Core Idea

Analogous to ExecutableCreate — but with test-specific logic (framework, CTest).

### Responsibilities

| Area | Description |
|------|-------------|
| Target creation | add_executable() for the test |
| Framework | doctest, catch2, googletest integration |
| CTest | add_test(), labels, timeout; with `discover` one CTest test per test case |
| Dependencies | Libraries, externals |

---

## 2. Dependencies

| Module | Version | Usage |
|--------|---------|-------|
| Context.cmake | 1.0.0 | `ctx_get` |
| Errors.cmake | 1.1.8 | `cmake_fatal`, `cmake_warn` |
| Debug.cmake | 1.0.0 | `dbg` |
| Warnings.cmake | 1.0.0 | `apply_warnings` |
| CompilerOptions.cmake | 1.3.0 | `apply_compiler_options` |
| OutputDirs.cmake | 1.0.0 | `setup_output_dirs` |
| SourceCollect.cmake | 1.1.0 | `collect_sources` |
| Translations.cmake | 1.0.0 | `_craft_apply_translations` |
| Orchestrator.cmake | 1.0.1 | `apply_external_to_target` |
| TestDiscover.cmake | 1.1.1 | `_craft_discover_tests` (with `discover`) |

---

## 3. API Reference

### 3.1 _create_test_target()

Creates a CMake test target from the context.

```cmake
_create_test_target(<CTX>)
```

**Parameters:**

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `CTX` | String | ✓ | Context prefix (e.g. `TEST_0`) |

**Expected context keys:**

| Key | Usage |
|-----|-------|
| NAME | Test name |
| DISPLAY_NAME | Display name in the IDE |
| PATH | Source directory |
| TYPE | Test type, becomes the definition `TEST_TYPE_<TYPE>` |
| FRAMEWORK | doctest, catch2, googletest |
| SOURCE_FROM | Executable whose sources the test takes over |
| EXCLUDE_SOURCES | Sources to leave out (with SOURCE_FROM) |
| DEPENDENCIES | Internal libraries, including the target under test |
| EXTERNALS | External dependencies |
| EXTERNAL_OPTIONS | Options per external (JSON) |
| DEFINES | Preprocessor definitions |
| COMPILE_OPTIONS | Additional compiler options |
| SKIP | `TRUE`: create no target |
| TIMEOUT | CTest timeout |
| LABELS | CTest labels |
| PARALLEL | Parallel flag |
| DISCOVER | `TRUE`: every test case its own CTest test (§6.4) |

TestCollect.cmake does store `TARGET` in the context, but this module does not read it: the field `target` links nothing.
The target under test belongs in `dependencies`.

### 3.2 _check_platform_filter()

Checks whether the current platform is in the list. An empty list applies to all platforms.
[Tests.cmake](Tests.md) calls the function before `_create_test_target()`.

```cmake
_check_platform_filter(<PLATFORMS> <OUT_VAR>)
```

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `PLATFORMS` | List | ✓ | `windows`, `linux`, `macos`; may be empty |
| `OUT_VAR` | String | ✓ | Result variable: `TRUE` or `FALSE` |

---

## 4. Processing

### 4.1 Flow

```
_create_test_target(CTX)
    │
    ├── 1. Read context data
    │
    ├── 2. SKIP: return without a target
    │
    ├── 3. Collect sources
    │   ├── SOURCE_FROM: sources of the executable without EXCLUDE_SOURCES (E308)
    │   └── own source directory (E305 if it is missing and SOURCE_FROM is empty)
    │
    ├── 4. Create test executable
    │   └── add_executable(${name} ${sources})
    │
    ├── 5. Check the framework (E302) and prepend it to the externals if it is missing there
    │
    ├── 6. Link dependencies (E101)
    │   └── target_link_libraries(name PRIVATE dependency)
    │
    ├── 7. Apply externals, including the framework (E010)
    │   └── apply_external_to_target(name, external, options)
    │
    ├── 8. Apply definitions, compiler options and standard modules
    │   ├── DEFINES, TEST_TYPE_<TYPE>, COMPILE_OPTIONS
    │   ├── apply_warnings()
    │   ├── apply_compiler_options()
    │   └── setup_output_dirs()
    │
    └── 9. Register with CTest
        ├── discover: _craft_discover_tests(name framework timeout labels parallel)
        └── otherwise:
            ├── add_test(NAME name COMMAND name)
            ├── set_tests_properties(TIMEOUT)
            ├── set_tests_properties(LABELS)
            └── set_tests_properties(RUN_SERIAL) if !parallel
```

---

## 5. Framework Integration

### 5.1 doctest (Default)

```json
{
    "name": "MyTests",
    "framework": "doctest"
}
```

The framework must be defined in the `externals` block of the solution (otherwise E010). It may be missing from the
`externals` of the test, the module adds it. This applies to all three frameworks.

### 5.2 Catch2

```json
{
    "framework": "catch2"
}
```

### 5.3 Google Test

```json
{
    "framework": "googletest"
}
```

---

## 6. CTest Registration

### 6.1 Basic Registration

```cmake
add_test(
    NAME ${_name}
    COMMAND ${_name}
    WORKING_DIRECTORY ${CMAKE_BINARY_DIR}
)
```

### 6.2 Properties

```cmake
set_tests_properties(${_name} PROPERTIES
    TIMEOUT ${_timeout}
    LABELS "${_labels}"
)

# If not parallel
if(NOT _parallel)
    set_tests_properties(${_name} PROPERTIES
        RUN_SERIAL TRUE
    )
endif()
```

### 6.3 Running Tests

```bash
ctest --test-dir build              # All tests
ctest -L unit                        # Unit tests only
ctest -R "Core"                      # Filter by name
ctest --output-on-failure           # Output on failure
```

### 6.4 Test Cases One by One (discover)

If `DISCOVER` is set, the module calls `_craft_discover_tests(name framework timeout labels parallel)` from
[TestDiscover.cmake](TestDiscover.md) instead of `add_test()` and `set_tests_properties()`
(`cmake/project/TestCreate.cmake:342-344`). Every test case becomes a CTest test `<name>: <case>`, listed when
ctest starts; `TIMEOUT`, `LABELS` and `RUN_SERIAL` apply per case. CMakeCraft lists catch2 and
doctest itself ([TestDiscoverList.cmake](TestDiscoverList.md)); the external needs no framework script (since
v0.16.1).

---

## 7. Error Handling

### 7.1 Fatal Errors

| Code | Condition | Solution |
|------|-----------|----------|
| E010 | External not defined in the `externals` block, including the framework | Add the external |
| E101 | Dependency does not exist | Check the name and the target order |
| E302 | Unknown framework | Use `doctest`, `googletest` or `catch2` |
| E305 | Source path does not exist (without `source_from`) | Check/create the path |
| E308 | Executable from `source_from` not found | Check the name in `source_from` |

### 7.2 Warnings

| Code | Condition | Recommendation |
|------|-----------|----------------|
| W113 | No sources found | Add test files |

---

## 8. See Also

- [Tests.cmake](Tests.md) — Calls _create_test_target
- [TestCollect.cmake](TestCollect.md) — Fills the context
- [ExecutableCreate.cmake](ExecutableCreate.md) — Analogous module
- [Testing_UserGuide.md](../../userguides/Testing.md) — User guide

---

## Changelog

| Version | Date | Changes |
|---------|------|---------|
| **1.1.6** | **2026-12-26** | **CMakeCraft v0.21.0: translations of the test and of its `source_from` executable ([Translations.md](Translations.md))** |
| **1.1.5** | **2026-12-26** | **Module versions of the dependencies brought up to date (CMakeCraft v0.19.0)** |
| **1.1.4** | **2026-12-26** | **CMakeCraft v0.18.0: §7.2 W113 instead of W101** |
| **1.1.3** | **2026-12-26** | **CMakeCraft v0.17.0: E302 for the unknown framework (was E301), E305 for the missing source path (was E303), E308 for `source_from` (was E302) — §4.1, §7.1** |
| **1.1.2** | **2026-12-26** | **Aligned with the code: `googletest` instead of `gtest`; §7.1 E303 instead of E001 for the missing source path, E301 and E302 added; TARGET is not read (§3.1); context keys and flow (§4.1) complete; `_check_platform_filter()` (§3.2), `WORKING_DIRECTORY` (§6.1), dependency SourceCollect.cmake, module versions (§2)** |
| **1.1.1** | **2026-12-16** | **CMakeCraft v0.16.1: §6.4 without E307 — no framework script needed** |
| **1.1.0** | **2026-12-16** | **CMakeCraft v0.16.0: context key DISCOVER, call of `_craft_discover_tests()` (§4.1, new §6.4), dependency TestDiscover.cmake** |
| **1.0.0** | **2025-12-26** | **Release 1 (carried over from newCMake, `2e00db7`)** |
| 0.5.1 | 2025-12-17 | collect_sources() integration, SourceCollect.cmake dependency |
| 0.5.0 | 2025-12-15 | Migration to Blueprint v0.5.0 |
| 0.1.0 | 2025-12-11 | Initial (clean start): test target creation with CTest |
