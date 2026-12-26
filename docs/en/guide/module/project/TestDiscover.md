# TestDiscover.cmake — Module Documentation

> **Version:** 1.1.1  
> **Date:** 2026-12-26  
> **Type:** ModuleDoc  
> **Status:** Active  
> **Based on:** ModuleDoc v0.5  
> **Target Audience:** Build System Developers  
> **Language:** English  
> **German:** [TestDiscover.md](../../../../de/guide/module/project/TestDiscover.md)  
> **Module:** [`cmake/project/TestDiscover.cmake`](../../../../../cmake/project/TestDiscover.cmake)  
> **Module Version:** 1.1.1  
> **Phase:** 13 (test cases one by one, called from phases 7 and 8)

---

## Table of Contents

1. [Overview](#1-overview)
2. [Dependencies](#2-dependencies)
3. [API Reference](#3-api-reference)
4. [Generated Files](#4-generated-files)
5. [JSON Mapping](#5-json-mapping)
6. [Error Handling](#6-error-handling)
7. [See Also](#7-see-also)
8. [Changelog](#8-changelog)

---

## 1. Overview

The module registers **every test case** of a test executable as its own CTest test `<Target>: <case>`. It applies
when an entry in `tests[]` or `apps[].tests.targets[]` carries `"discover": true`; without the field there is one
CTest test per target, as before. Supported are `catch2`, `googletest` and `doctest`.

| Property | Value |
|----------|-------|
| Name per case | `<Target>: <case>` (prefix `"<Target>: "`) |
| When listed | when ctest starts (PRE_TEST), per configuration; again only when the executable is newer than the list |
| How listed | catch2 and doctest: CMakeCraft itself ([TestDiscoverList.cmake](TestDiscoverList.md)); googletest: `gtest_discover_tests` of CMake's `GoogleTest` module |
| Working directory | `CMAKE_BINARY_DIR`, as without `discover` |
| Properties per case | `TIMEOUT`, `LABELS`, `RUN_SERIAL` for `parallel: false`, for catch2 additionally `SKIP_RETURN_CODE 4` |
| Case names | `;`, `,` and `[` in the name are allowed (phase test 13 covers catch2 `;`, doctest `;`, `,`, `[`) |
| Executable not built | placeholder `<Target>_NOT_BUILT`, fails, carries the labels |
| Executable lists no case | placeholder `<Target>_NO_TESTS`, fails, carries the labels |
| Multi-config without `-C` | no cases, no placeholders; hint `No configuration for testing specified, use '-C <cfg>'.` |
| Framework script | not needed — neither `Catch.cmake` nor `doctestAddTests.cmake` (since v0.16.1) |

### Why PRE_TEST and not POST_BUILD

Under multi-config generators (Visual Studio, Ninja Multi-Config), `POST_BUILD` writes **one** list for all
configurations, holding the path of the executable built last. PRE_TEST lists each configuration separately
(header comment `cmake/project/TestDiscover.cmake:25-28`).

### Why CMakeCraft lists catch2 and doctest itself (since v0.16.1)

Name and properties of a case must be written together, otherwise a name with `;` gets lost. The header comments
(`TestDiscover.cmake:41-51`, `TestDiscoverList.cmake:26-35`) name the findings:

| Way | Finding |
|-----|---------|
| Properties via the variable named by `TEST_LIST` (v0.16.0) | A CMake list splits names with `;` — such cases got neither labels nor `TIMEOUT` (finding of Novaseed) |
| Catch2's `catch_discover_tests` | keeps only the first of several labels |
| doctest's `doctestAddTests.cmake` | splits names with `;` into tests that select no case and pass (doctest exits with 0 when nothing is selected) |
| Labels on the directory | ctest gives them only to tests whose working directory is that directory |

### Why googletest stays with the CMake module

`gtest_discover_tests` takes all properties via `PROPERTIES`; several labels arrive when they are separated by `\;`
(measured 2026-12-16, also with the build root as working directory). googletest case names cannot contain `;`
(`TestDiscover.cmake:33-35`).

### Position in the flow

No pipeline step of its own: [TestCreate.cmake](TestCreate.md) (phase 7) and [AppCreate.cmake](AppCreate.md)
(phase 8) include the module and call `_craft_discover_tests()` instead of `add_test()`
(`TestCreate.cmake:328-330`, `AppCreate.cmake:820-822`).

---

## 2. Dependencies

| Module | Usage |
|--------|-------|
| Errors.cmake | `cmake_fatal` (E302) |
| Debug.cmake | `dbg` (ID `TESTS`, level `DBG_RARE`) |
| [TestDiscoverList.cmake](TestDiscoverList.md) | listing the cases of catch2 and doctest; read by ctest when it starts |
| GoogleTest (CMake module) | `gtest_discover_tests()` for `googletest` |

---

## 3. API Reference

### 3.1 _craft_discover_tests()

```cmake
_craft_discover_tests(<TARGET> <FRAMEWORK> <TIMEOUT> <LABELS> <PARALLEL>)
```

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `TARGET` | String | ✓ | Test executable |
| `FRAMEWORK` | String | ✓ | `catch2`, `googletest` or `doctest` |
| `TIMEOUT` | Int | ✓ | Timeout per case in seconds |
| `LABELS` | List | ✓ | CTest labels for every case (for app tests including the app name) |
| `PARALLEL` | Bool | ✓ | `FALSE` → `RUN_SERIAL TRUE` per case |

Flow (`TestDiscover.cmake:184-210`):

1. Prefix `"<TARGET>: "`, working directory `CMAKE_BINARY_DIR`, list variable `CRAFT_DISCOVERED_<TARGET>` (as a C
   identifier, a `.` becomes `_`).
2. Single-value properties of every case: `TIMEOUT <TIMEOUT>`, for `PARALLEL` = `FALSE` `RUN_SERIAL TRUE`, for
   catch2 `SKIP_RETURN_CODE 4` (Catch2 v3 exits with 4 when every selected case was skipped).
3. catch2 and doctest → `_craft_discover_listed()` (§3.2); googletest → `_craft_discover_gtest()` (§3.3); otherwise
   E302 (caught earlier in practice: `TestCreate.cmake:250`, `AppCreate.cmake:634`).

### 3.2 _craft_discover_listed()

```cmake
_craft_discover_listed(<TARGET> <FRAMEWORK> <PREFIX> <WORKING_DIR> <LIST_VAR> <PROPERTIES> <LABELS>)
```

Writes the PRE_TEST file for catch2 and doctest via `_craft_ctest_include()` (§3.4) (`TestDiscover.cmake:97-133`).
When ctest starts:

- **Executable present:** if the list `<TARGET>_discover_tests.cmake` (multi-config: `…_tests-<configuration>.cmake`)
  is missing or not newer than the executable or than the include file itself, the file sets the `TEST_*` variables
  and `CTEST_FILE` and includes [TestDiscoverList.cmake](TestDiscoverList.md). Then it reads the list. If the list
  variable is then 0 (no case), it registers `<TARGET>_NO_TESTS` with the labels.
- **Executable missing:** `<TARGET>_NOT_BUILT` with the labels.

### 3.3 _craft_discover_gtest()

```cmake
_craft_discover_gtest(<TARGET> <PREFIX> <WORKING_DIR> <LIST_VAR> <PROPERTIES> <LABELS>)
```

Calls `gtest_discover_tests(<TARGET> TEST_PREFIX … WORKING_DIRECTORY … TEST_LIST … DISCOVERY_MODE PRE_TEST
PROPERTIES <PROPERTIES> LABELS "<labels separated by \;>")`. A second include file `<TARGET>_discover_placeholders`
gives the placeholders their labels: the module adds `<TARGET>_NOT_BUILT` without labels and writes `set(<list>)`
without a value when no case is listed. If the list is empty and the executable exists, the file registers
`<TARGET>_NO_TESTS`; if the executable is missing, it sets the labels on `<TARGET>_NOT_BUILT`
(`TestDiscover.cmake:146-167`).

### 3.4 _craft_ctest_include()

```cmake
_craft_ctest_include(<BASE> <CONTENT>)
```

Writes `CONTENT` (may hold generator expressions such as `$<TARGET_FILE:…>`) with `file(GENERATE)` to
`<BASE>_include-<configuration>.cmake` per configuration, for single-config to `<BASE>_include-single.cmake`, plus
`<BASE>.cmake`, which ctest reads (`TEST_INCLUDE_FILES` of the directory) and which includes the file of the running
configuration. Under multi-config without `-C` (`CTEST_CONFIGURATION_TYPE` empty) it includes nothing and prints
`No configuration for testing specified, use '-C <cfg>'.` (`TestDiscover.cmake:67-85`).

---

## 4. Generated Files

All in the binary directory of the caller (`CMAKE_CURRENT_BINARY_DIR`); ctest reads them in the order they appear in
`TEST_INCLUDE_FILES`.

| File | Framework | Content |
|------|-----------|---------|
| `<Target>_discover.cmake`, `<Target>_discover_include-*.cmake` | catch2, doctest | Call of TestDiscoverList.cmake, placeholders with labels |
| `<Target>_discover_tests[-<configuration>].cmake` | catch2, doctest (when ctest starts) | per case `add_test` and `set_tests_properties`, at the end `set(<list> <count>)` |
| Include files of `GoogleTest.cmake` | googletest | List of cases with properties, placeholder `<Target>_NOT_BUILT` |
| `<Target>_discover_placeholders.cmake`, `…_include-*.cmake` | googletest | Labels of the placeholders, `<Target>_NO_TESTS` |

---

## 5. JSON Mapping

| Field | Location | Default | Context key |
|-------|----------|---------|-------------|
| `discover` | `tests[]` | `false` | `DISCOVER` ([TestCollect](TestCollect.md)) |
| `discover` | `apps[].tests.targets[]` | `false` | `TESTS_TARGET_{n}_DISCOVER` ([AppCollect](AppCollect.md)) |

`timeout`, `labels` and `parallel` of the same entry go into `_craft_discover_tests()` unchanged; for app tests the
app name comes first in the labels. Schema: [Solution_Schema.md](../../references/Solution_Schema.md) §8.8.

---

## 6. Error Handling

| Code | Trigger |
|------|---------|
| E302 | Unknown framework (caught earlier by TestCreate or AppCreate) |
| E307 | v0.16.0 only (framework script not found); no longer raised since v0.16.1 |

The placeholders `<Target>_NOT_BUILT` and `<Target>_NO_TESTS` are not error codes: they make the ctest run fail, not
the configure step. If listing an executable fails, [TestDiscoverList.cmake](TestDiscoverList.md) reports the error
when ctest starts.

---

## 7. See Also

- [TestDiscoverList.md](TestDiscoverList.md) — listing the cases of catch2 and doctest
- [Solution_Schema.md](../../references/Solution_Schema.md) §8.8 — the field `discover`
- [Testing.md](../../userguides/Testing.md) §9.7 — usage
- [TestCreate.md](TestCreate.md), [AppCreate.md](AppCreate.md) — callers
- [Phase13_doc.md](../buildSystemTest/Phase13_doc.md) — self-test

---

## 8. Changelog

| Version | Date | Changes |
|---------|------|---------|
| **1.1.1** | **2026-12-26** | **CMakeCraft v0.17.0: an unknown framework reports E302 (was E301)** |
| **1.1.0** | **2026-12-16** | **CMakeCraft v0.16.1: described anew — catch2 and doctest listed by CMakeCraft itself (TestDiscoverList.cmake, `_craft_discover_listed`), googletest via `PROPERTIES` (`_craft_discover_gtest`); names with `;`, `,`, `[`; no framework script, E307 no longer raised; `_craft_external_root`, `_craft_find_discover_script` and `_craft_discover_doctest` dropped** |
| **1.0.0** | **2026-12-16** | **Initial (CMakeCraft v0.16.0)** |
