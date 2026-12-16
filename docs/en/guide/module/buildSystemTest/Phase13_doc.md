# phase13.cmake — Module Documentation

> **Version:** 1.0.0  
> **Date:** 2026-12-16  
> **Type:** ModuleDoc  
> **Path:** `cmake/buildSystemTest/phase13.cmake`  
> **Status:** Stable  
> **Language:** English  
> **German:** [Phase13_doc.md](../../../../de/guide/module/buildSystemTest/Phase13_doc.md)

---

## Table of Contents

1. [Overview](#1-overview)
2. [Tests](#2-tests)
3. [Success Flag](#3-success-flag)
4. [See Also](#4-see-also)
5. [Changelog](#5-changelog)

---

## 1. Overview

**Phase 13** tests the field `"discover": true` (CMakeCraft v0.16.0): every test case of a test executable becomes its
own CTest test `<Target>: <case>`, for catch2, googletest and doctest, in `tests[]` and in `apps[].tests.targets[]`.

| Aspect | Description |
|--------|-------------|
| **Purpose** | Validate placeholders, one test per case, properties per case, selection with `-L`/`-R`, `SKIP` as skipped, `<Target>_NO_TESTS`, E307 |
| **Debug ID** | `PHASE13_TEST` |
| **Dependencies** | TestDiscover.cmake (via TestCreate.cmake and AppCreate.cmake) |
| **Demo** | no cases of the demo solution; everything runs in nested projects |
| **Prerequisite** | `catch2` and `googletest` in the fetch cache of this build, `doctest.h` and `scripts/cmake/doctestAddTests.cmake` under `externals/doctest/` (test 1) |
| **Duration** | a few minutes: phase 13 builds Catch2 and GoogleTest |

Everything is written below `<build>/phase13/`. The nested projects use the generator, platform, toolset,
`CMAKE_MAKE_PROGRAM` and compilers of this build, plus the fetch cache of this build (`EXTERNALS_FETCH_ROOT`,
`EXTERNALS_OFFLINE=ON`) — catch2 and googletest are not cloned again. They configure with `BUILD_TESTS=ON`, for
single-config with `CMAKE_BUILD_TYPE=Debug`; ctest always runs with `-C Debug`.

The project `discover` has five entries in `tests[]` and one app with one test target:

| Target | Framework | Fields | Cases |
|--------|-----------|--------|-------|
| `Cat_Tests` | catch2 | `timeout` 7, labels `unit`, `fast`, `cat`, `parallel: false`, `discover` | `alpha passes`, `beta, with comma`, `skipped case` (ends with `SKIP`), `hidden case` (`[.]`) |
| `G_Tests` | googletest | `timeout` 8, labels `unit`, `gt`, `discover` | `Suite.One`, `Suite.Two` |
| `D_Tests` | doctest | `timeout` 9, labels `unit`, `dt`, `discover` | `first`, `second` |
| `Empty_Tests` | catch2 | label `empty`, `discover` | none |
| `Plain_Tests` | catch2 | `timeout` 10, labels `unit`, `plain`, **without** `discover` | two |
| `P13App.AppTests` | doctest (app) | `timeout` 11, labels `unit`, `app`, `discover` | `answer is 42` |

---

## 2. Tests

### 2.1 Module Loaded, Sources Present

`_craft_discover_tests` is defined. `catch2/extras/Catch.cmake` and `googletest/CMakeLists.txt` are in the fetch
cache, `doctest.h` and `scripts/cmake/doctestAddTests.cmake` under `externals/doctest/` of the demo solution. If
anything is missing, the phase aborts with the hint to configure the demo solution once with network access.

### 2.2 Before the Build: Placeholders with Labels

After configuring, before building, `ctest -L unit` lists exactly `Cat_Tests_NOT_BUILT`, `G_Tests_NOT_BUILT`,
`D_Tests_NOT_BUILT`, `P13App.AppTests_NOT_BUILT` and `Plain_Tests`; `ctest -L empty` exactly
`Empty_Tests_NOT_BUILT`. This shows that the placeholders carry the labels of their entry.

### 2.3 After the Build: One Test per Case

`cmake --build … --config Debug` builds everything (Catch2 and GoogleTest included). Afterwards ctest lists exactly
ten tests: the three visible Catch2 cases (the hidden `[.]` case is missing), two googletest cases, two doctest cases,
the app case, `Empty_Tests_NO_TESTS` and `Plain_Tests` as one test. A name with a comma
(`Cat_Tests: beta, with comma`) arrives unsplit.

### 2.4 Properties per Case

From `ctest --show-only=json-v1`, per sample `TIMEOUT`, `LABELS`, `RUN_SERIAL` and `SKIP_RETURN_CODE`:

| Test | TIMEOUT | LABELS | RUN_SERIAL | SKIP_RETURN_CODE |
|------|---------|--------|------------|------------------|
| `Cat_Tests: skipped case` | 7 | `unit`, `fast`, `cat` | set | 4 |
| `G_Tests: Suite.Two` | 8 | `unit`, `gt` | — | — |
| `D_Tests: second` | 9 | `unit`, `dt` | — | — |
| `P13App.AppTests: answer is 42` | 11 | `P13App`, `unit`, `app` | — | — |
| `Plain_Tests` | 10 | `unit`, `plain` | — | — |

Whole seconds are compared, and the labels as a sorted list (ctest reports `7.0` and sorts). `RUN_SERIAL` must be set
for `parallel: false` and must be absent otherwise.

### 2.5 Selection and Run

`ctest -L fast` selects exactly the three Catch2 cases, `ctest -R G_Tests` exactly the two googletest cases.
`ctest -L unit --output-on-failure` passes, and `Cat_Tests: skipped case` is reported as `***Skipped`, not as a
failure. `ctest -L empty` must fail because `Empty_Tests` lists no case.

### 2.6 E307

Second project `e307`: the doctest external holds only `doctest.h`, without `doctestAddTests.cmake`; one entry with
`"discover": true`. Configuring must abort with `[E307]` and name `doctestAddTests.cmake`.

---

## 3. Success Flag

```cmake
set(PHASE13_TEST_PASSED TRUE CACHE BOOL "Phase 13 Test passed" FORCE)
```

---

## 4. See Also

- [TestDiscover.cmake](../project/TestDiscover.md)
- [Solution_Schema.md](../../references/Solution_Schema.md) §8.8

---

## 5. Changelog

| Version | Date | Changes |
|---------|------|---------|
| **1.0.0** | **2026-12-16** | **Initial (CMakeCraft v0.16.0)** |
