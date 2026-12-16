# TestDiscover.cmake — Module Documentation

> **Version:** 1.0.0  
> **Date:** 2026-12-16  
> **Type:** ModuleDoc  
> **Status:** Active  
> **Based on:** ModuleDoc v0.5  
> **Target Audience:** Build System Developers  
> **Language:** English  
> **German:** [TestDiscover.md](../../../../de/guide/module/project/TestDiscover.md)  
> **Module:** [`cmake/project/TestDiscover.cmake`](../../../../../cmake/project/TestDiscover.cmake)  
> **Module Version:** 1.0.0  
> **Phase:** 7 and 8 (called from TestCreate and AppCreate); self-test: phase 13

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
| When listed | when ctest starts (`DISCOVERY_MODE PRE_TEST`), per configuration; again only when the executable is newer than the list |
| Working directory | `CMAKE_BINARY_DIR`, as without `discover` |
| Properties per case | `TIMEOUT`, `LABELS`, `RUN_SERIAL` for `parallel: false`, for catch2 additionally `SKIP_RETURN_CODE 4` |
| Executable not built | placeholder `<Target>_NOT_BUILT`, fails, carries the labels |
| Executable lists no case | placeholder `<Target>_NO_TESTS`, fails, carries the labels |
| Multi-config without `-C` | no cases, no placeholders (ctest needs `-C <configuration>`) |

### Why PRE_TEST and not POST_BUILD

Under multi-config generators (Visual Studio, Ninja Multi-Config), `POST_BUILD` writes **one** list for all
configurations, holding the path of the executable built last. `PRE_TEST` lists each configuration separately
(header comment `cmake/project/TestDiscover.cmake:26-29`).

### Why the properties do not go through the frameworks' PROPERTIES

The scripts of Catch2, GoogleTest and doctest split list values in `PROPERTIES`: `LABELS "unit;fast"` would arrive as
`LABELS unit fast`. CMakeCraft therefore sets the properties itself, in a second include file that ctest reads
**after** the list of cases and that evaluates the variable named by `TEST_LIST` (`TestDiscover.cmake:31-35`,
`:221-248`).

### Why doctest is handled separately

`doctest_discover_tests()` from the doctest repo only knows `POST_BUILD`. CMakeCraft therefore writes the PRE_TEST
include file itself — the way `Catch.cmake` and `GoogleTest.cmake` do — and runs the external's
`doctestAddTests.cmake` from it when ctest starts (`TestDiscover.cmake:116-161`).

### Position in the flow

No pipeline step of its own: [TestCreate.cmake](TestCreate.md) (phase 7) and [AppCreate.cmake](AppCreate.md)
(phase 8) include the module and call `_craft_discover_tests()` instead of `add_test()`
(`TestCreate.cmake:328-330`, `AppCreate.cmake:820-822`).

---

## 2. Dependencies

| Module | Usage |
|--------|-------|
| Errors.cmake | `cmake_fatal` (E301, E307) |
| Debug.cmake | `dbg` (ID `TESTS`, level `DBG_RARE`) |
| GoogleTest (CMake module) | `gtest_discover_tests()` for `googletest` |
| `Catch.cmake` of the catch2 external | `catch_discover_tests()` for `catch2` |
| `doctestAddTests.cmake` of the doctest external | listing the cases for `doctest` |
| Global properties of the externals | `EXTERNAL_<name>_SOURCE_DIR` (fetched), `EXTERNAL_<name>_PATH` (local) |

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

Flow:

1. Prefix `"<TARGET>: "`, working directory `CMAKE_BINARY_DIR`, list variable
   `CRAFT_DISCOVERED_<TARGET>` (as a C identifier, a `.` becomes `_`).
2. Per framework:
   - `catch2`: find `Catch.cmake` (§3.3), include it, `catch_discover_tests(… DISCOVERY_MODE PRE_TEST)`.
   - `googletest`: `include(GoogleTest)`, `gtest_discover_tests(… DISCOVERY_MODE PRE_TEST)`.
   - `doctest`: find `doctestAddTests.cmake` (§3.3), `_craft_discover_doctest()` (§3.5).
   - otherwise E301 (caught earlier in practice: `TestCreate.cmake:250`, `AppCreate.cmake:634`).
3. Write the properties include (§4): if cases are listed, `set_tests_properties()` on all of them; otherwise, if the
   executable exists, placeholder `<TARGET>_NO_TESTS` with the labels; otherwise `<TARGET>_NOT_BUILT` gets the labels.

"No case" and "not built" are told apart by the executable: the frameworks write `set(<list>)` without a value when
the executable lists no case, which unsets the variable (`TestDiscover.cmake:235-237`).

### 3.2 _craft_external_root()

```cmake
_craft_external_root(<EXT_NAME> <OUT_VAR>)
```

Source directory of a fetched external (`EXTERNAL_<EXT_NAME>_SOURCE_DIR`), otherwise root of a local one
(`EXTERNAL_<EXT_NAME>_PATH`); empty for system externals and unknown names. The lookup uses the names `catch2` and
`doctest` — the key of the external, which also names the framework.

### 3.3 _craft_find_discover_script()

```cmake
_craft_find_discover_script(<TARGET> <FRAMEWORK> <FILE_NAME> <OUT_VAR> <DIR>...)
```

First directory in the list that contains `FILE_NAME`; empty entries are skipped. No hit → E307 with every directory
searched.

| Framework | File | Directories (in this order) |
|-----------|------|-----------------------------|
| `catch2` | `Catch.cmake` | `<External>/extras`, `Catch2_DIR` |
| `doctest` | `doctestAddTests.cmake` | `<External>/scripts/cmake`, `<External>/cmake`, `<External>` |

### 3.4 _craft_ctest_include()

```cmake
_craft_ctest_include(<BASE> <CONTENT>)
```

Writes `CONTENT` (may hold generator expressions such as `$<TARGET_FILE:…>`) with `file(GENERATE)` to
`<BASE>_include-<configuration>.cmake` per configuration, for single-config to `<BASE>_include-single.cmake`, plus
`<BASE>.cmake`, which ctest reads (`TEST_INCLUDE_FILES` of the directory) and which includes the file of the running
configuration. Under multi-config without `-C` (`CTEST_CONFIGURATION_TYPE` empty) it includes nothing.

### 3.5 _craft_discover_doctest()

```cmake
_craft_discover_doctest(<TARGET> <PREFIX> <WORKING_DIR> <LIST_VAR> <SCRIPT>)
```

Writes the PRE_TEST file for doctest via `_craft_ctest_include()`: if the executable exists and the list
`<TARGET>_doctest_tests.cmake` (multi-config: `…_tests-<configuration>.cmake`) is not newer than the executable or
than the include file itself, it sets the variables `doctestAddTests.cmake` expects (`TEST_TARGET`,
`TEST_EXECUTABLE`, `TEST_PREFIX`, `TEST_LIST`, `CTEST_FILE` and others) and includes the script; then the list. If
the executable does not exist, it registers `<TARGET>_NOT_BUILT`.

---

## 4. Generated Files

All in the binary directory of the caller (`CMAKE_CURRENT_BINARY_DIR`); ctest reads them in the order they appear in
`TEST_INCLUDE_FILES` — the list of cases before the properties.

| File | From | Content |
|------|------|---------|
| Include files of `Catch.cmake` or `GoogleTest.cmake` | catch2, googletest | List of cases, placeholder `<Target>_NOT_BUILT` |
| `<Target>_doctest.cmake`, `<Target>_doctest_include-*.cmake` | doctest | Call of `doctestAddTests.cmake`, placeholder `<Target>_NOT_BUILT` |
| `<Target>_doctest_tests[-<configuration>].cmake` | doctest (when ctest starts) | List of cases |
| `<Target>_craft_properties.cmake`, `<Target>_craft_properties_include-*.cmake` | all | Properties per case, placeholder `<Target>_NO_TESTS` |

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
| E307 | `Catch.cmake` (catch2) or `doctestAddTests.cmake` (doctest) in none of the directories from §3.3 |
| E301 | Unknown framework (caught earlier by TestCreate or AppCreate) |

The placeholders `<Target>_NOT_BUILT` and `<Target>_NO_TESTS` are not error codes: they make the ctest run fail, not
the configure step.

---

## 7. See Also

- [Solution_Schema.md](../../references/Solution_Schema.md) §8.8 — the field `discover`
- [Testing.md](../../userguides/Testing.md) §9.7 — usage
- [TestCreate.md](TestCreate.md), [AppCreate.md](AppCreate.md) — callers
- [Phase13_doc.md](../buildSystemTest/Phase13_doc.md) — self-test
- [ErrorCodes.md](../../references/ErrorCodes.md) — E307

---

## 8. Changelog

| Version | Date | Changes |
|---------|------|---------|
| **1.0.0** | **2026-12-16** | **Initial (CMakeCraft v0.16.0)** |
