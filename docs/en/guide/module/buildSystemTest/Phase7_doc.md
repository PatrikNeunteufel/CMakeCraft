# phase7.cmake — Module Documentation

> **Version:** 1.4.0  
> **Date:** 2026-12-26  
> **Type:** ModuleDoc  
> **Path:** `cmake/buildSystemTest/phase7.cmake`  
> **Status:** Stable  
> **Language:** English  
> **German:** [Phase7_doc.md](../../../../de/guide/module/buildSystemTest/Phase7_doc.md)

---

## Table of Contents

1. [Overview](#1-overview)
2. [Tests](#2-tests)
3. [Success Flag](#3-success-flag)
4. [See Also](#4-see-also)
5. [Changelog](#changelog)

---

## 1. Overview

**Phase 7** tests the **test pipeline** — the creation of test targets and the CTest integration.

| Aspect | Description |
|--------|-------------|
| **Purpose** | Test pipeline validation |
| **Debug ID** | `PHASE7_TEST` |
| **Dependencies** | Phase 1-6, Tests.cmake |
| **Condition** | Runs completely only if `BUILD_TESTS=ON` |

---

## 2. Tests

### 2.1 BUILD_TESTS Option

```cmake
if(BUILD_TESTS)
    # Full tests
else()
    # JSON parsing tests only
endif()
```

### 2.2 Tests Array Parsing

Checks the `tests` array in Solution.json:

```cmake
string(JSON _tests_json GET "${_solution_json}" "tests")
string(JSON _tests_count LENGTH "${_tests_json}")
```

| Field | Description |
|-------|-------------|
| `name` | Test name |
| `type` | unit, integration, system, etc. |
| `framework` | doctest, googletest, catch2 |

### 2.3 Framework Externals

Checks that the test framework externals are defined:

| Framework | Type |
|-----------|------|
| `doctest` | Local |
| `googletest` | Git (Fetched) |
| `catch2` | Git (Fetched) |

### 2.4 Test Targets

Checks target creation (only if `BUILD_TESTS=ON`):

| Target | Framework |
|--------|-----------|
| `BasicLogger_UnitTests` | doctest |
| `AudioEngine_UnitTests` | googletest |
| `Integration_Tests` | catch2 |

### 2.5 CTest Integration

```cmake
if(CMAKE_TESTING_ENABLED)
    # CTest is enabled
endif()
```

Checks test properties:

| Property | Description |
|----------|-------------|
| `TIMEOUT` | Test timeout in seconds |
| `LABELS` | Test labels for filtering |

### 2.6 Test Types

Supported test types:

| Type | Description |
|------|-------------|
| `unit` | Unit tests |
| `integration` | Integration tests |
| `system` | System tests |
| `performance` | Performance tests |
| `smoke` | Smoke tests |

### 2.7 Framework Targets

Checks framework library targets (if `BUILD_TESTS=ON`):

| Target | Framework |
|--------|-----------|
| `doctest` | doctest |
| `gtest_main` | GoogleTest |
| `gmock_main` | GoogleMock |
| `Catch2WithMain` | Catch2 |

### 2.8 Error Codes (since v0.17.0)

Configures a small consumer below `<build>/phase7/`, independent of `BUILD_TESTS`. First a valid solution must succeed;
then every case has exactly one error, and the output may name only its code.

| Error | `tests[]` | App test |
|-------|-----------|----------|
| No framework | — (default `doctest`) | E301 |
| Unknown framework | E302 | E302 |
| `name` missing | — (E001, not checked here) | E303 |
| `type` missing | — (default `unit`) | E304 |
| Source path missing | E305 | E305 |
| Executable from `source_from` missing | E308 | — |

### 2.9 Remaining Codes (since v0.18.0)

The same consumer, each case with its own `Solution.json`. The output may name exactly the expected codes; `W110`
(GLOB hint) is ignored.

| Code | Case |
|------|------|
| E003 | `schemaVersion` 2.0 |
| E004 | invalid `sources.mode`; invalid library type from `libraries[].type` and `settings.defaults.library_type` |
| E401 | app without `name`, through Apps.cmake and directly through `_collect_app()` |
| W111 | empty `Source.cmake` in mode `explicit`, followed by W113 |
| W113 | no source files: library, executable, `tests[]` and app test |
| W114 | PCH header missing: library, executable and app |
| W306 | `git` external applied without the pipeline having processed it |
| W401–W404 | no `include/`; `parallel` on a serial type; no `tests/`; empty `tests.targets` |

### 2.10 E001, E002, E012 and E215 (since v0.19.0)

The same consumer. No case fetches anything, each one stops before.

| Code | Case |
|------|------|
| E001 | `schemaVersion`, `solution` or `contents` missing; `path`, `git`, `tag`, `branch` or `commit` empty |
| E002 | no Solution.json |
| E004 | broken JSON; `schemaVersion` `1`, `1.0.3`, `1.0-beta`, `abc`; `documentation` or `doxygen` as text |
| E006 | package entry with no or two sources; `library` with `contents` |
| E007 | `collect_files()` without `DIRECTORY` or `EXTENSIONS` |
| E012, E215 | no and several sources or version references |
| E108 | path missing: library, executable, `from`, `version_file` |
| E109 | `headers_of` names a library without public headers |

### 2.11 Types and empty paths (since v0.20.0)

First the comparison: every array and object the modules read from Solution.json must be in the tables
`_SOLUTION_TYPES_*` of `Validation.cmake`. It reads the module texts and demands at least 60 places that read, so that a
search pattern that no longer fits is noticed. Then the same consumer as in 2.10:

| Code | Case |
|------|------|
| E004 | wrong type on every level: block, entry, field, `null`; the place named is checked too |
| E001 | empty `path` of a library, executable, test, app and app test; empty source in a package |
| none | `"from": "."` |

---

## 3. Success Flag

```cmake
set(PHASE7_TEST_PASSED TRUE CACHE BOOL "Phase 7 Test passed" FORCE)
```

---

## 4. See Also

- [Tests.md](../project/Tests.md)
- [TestCollect.md](../project/TestCollect.md)
- [TestCreate.md](../project/TestCreate.md)
- [Git_Externals_Testing.md](../../references/externals/Git_Externals_Testing.md)
- [Local_Externals_Testing.md](../../references/externals/Local_Externals_Testing.md)

---

## Changelog

| Version | Date | Changes |
|---------|------|---------|
| **1.4.0** | **2026-12-26** | **CMakeCraft v0.20.0 (`phase7.cmake` 1.4.0): test 11 (§2.11) checks types and empty paths** |
| **1.3.0** | **2026-12-26** | **CMakeCraft v0.19.0 (`phase7.cmake` 1.3.0): test 10 (§2.10) checks E001, E002, E004, E006, E007, E012, E108, E109 and E215** |
| **1.2.0** | **2026-12-26** | **CMakeCraft v0.18.0 (`phase7.cmake` 1.2.0): test 9 (§2.9) checks E003, E004, E401, W111, W113, W114, W306 and W401–W404** |
| **1.1.0** | **2026-12-26** | **CMakeCraft v0.17.0 (`phase7.cmake` 1.1.0): test 8 (§2.8) checks the codes E301–E305 and E308** |
| **1.0.0** | **2025-12-26** | **Release 1 (carried over from newCMake, `2e00db7`)** |
| 0.5.0 | 2025-12-15 | Blueprint v0.5.0 format |
| 0.1.0 | 2025-12-12 | Initial |
