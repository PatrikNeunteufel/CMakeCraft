# TestDiscoverList.cmake — Module Documentation

> **Version:** 1.0.0  
> **Date:** 2026-12-16  
> **Type:** ModuleDoc  
> **Status:** Active  
> **Based on:** ModuleDoc v0.5  
> **Target Audience:** Build System Developers  
> **Language:** English  
> **German:** [TestDiscoverList.md](../../../../de/guide/module/project/TestDiscoverList.md)  
> **Module:** [`cmake/project/TestDiscoverList.cmake`](../../../../../cmake/project/TestDiscoverList.cmake)  
> **Module Version:** 1.0.0  
> **Phase:** 13 (test cases one by one; runs when ctest starts)

---

## Table of Contents

1. [Overview](#1-overview)
2. [Expected Variables](#2-expected-variables)
3. [Flow](#3-flow)
4. [Generated File](#4-generated-file)
5. [Error Handling](#5-error-handling)
6. [See Also](#6-see-also)
7. [Changelog](#7-changelog)

---

## 1. Overview

A script, not a module with functions: it lists the test cases of a **Catch2** or **doctest** executable and writes
one CTest test per case with all its properties. It runs **when ctest starts**, included from the PRE_TEST include
file that `_craft_discover_listed()` in [TestDiscover.cmake](TestDiscover.md) writes — not at configure time.
googletest does not go through here but through `gtest_discover_tests` (TestDiscover.md §3.3).

| Framework | Listing | Filter per case |
|-----------|---------|-----------------|
| `catch2` | `<exe> --list-tests --verbosity quiet` | the name, `\`, `,`, `[` and `]` escaped with `\` (the backslash first, as `CatchAddTests.cmake` does) |
| `doctest` | `<exe> --list-test-cases` (frame lines `====…` and lines `[doctest] …` are skipped) | `--test-case=<name>`, `,` as `\,` (otherwise the comma separates filters) |

The output format is the one the frameworks' scripts read: one name per line
(`cmake/project/TestDiscoverList.cmake:33-35`).

### Why CMakeCraft lists the cases itself

Name and properties of a case are written together, as bracket arguments; no CMake list ever carries a case name.
The frameworks' scripts do not allow that: `catch_discover_tests` keeps only the first of several labels,
`doctestAddTests.cmake` splits names with `;` into tests that select no case and pass, and a `TEST_LIST` variable
splits names with `;` (v0.16.0, finding of Novaseed) — `TestDiscoverList.cmake:26-32`.

---

## 2. Expected Variables

Set by the include file (`TestDiscover.cmake:112-119`):

| Variable | Content |
|----------|---------|
| `TEST_FRAMEWORK` | `catch2` or `doctest` |
| `TEST_EXECUTABLE` | Path of the test executable |
| `TEST_WORKING_DIR` | Working directory of every case (`CMAKE_BINARY_DIR`) |
| `TEST_PREFIX` | Name prefix `"<Target>: "` |
| `TEST_PROPERTIES` | Single-value properties (`NAME;VALUE;…`): `TIMEOUT`, possibly `RUN_SERIAL`, for catch2 `SKIP_RETURN_CODE` |
| `TEST_LABELS` | Labels of every case (list) |
| `TEST_LIST` | Name of the variable that receives the number of cases |
| `CTEST_FILE` | File the tests are written to |

---

## 3. Flow

1. Executable missing → `FATAL_ERROR` (`:37-39`).
2. Listing with `execute_process` in the working directory; exit code ≠ 0 → `FATAL_ERROR` with exit code and output
   (`:49-59`).
3. Mask `;`, `[` and `]` of the output, remove `\r`, split into lines; undo the masking per line (`:61-78`). Empty
   lines are skipped.
4. Build the filter per case (table in §1) and append two lines (`:101-103`):
   `add_test([====[<prefix><name>]====] [====[<exe>]====] [====[<filter>]====])` and
   `set_tests_properties([====[<prefix><name>]====] PROPERTIES WORKING_DIRECTORY [====[…]====] <TEST_PROPERTIES> LABELS [====[<labels>]====])`.
   `LABELS` is only added when `TEST_LABELS` is not empty (`:69-71`).
5. At the end `set(<TEST_LIST> <count>)` — the include file recognizes "no case" by 0 and registers
   `<Target>_NO_TESTS` (`:107-108`); then `file(WRITE CTEST_FILE …)`.

Hidden Catch2 cases (`[.]`) are not listed by `--list-tests`; they are not registered (phase test 13).

---

## 4. Generated File

`<Target>_discover_tests.cmake` (multi-config: `<Target>_discover_tests-<configuration>.cmake`) in the binary
directory, e.g. for a doctest case `fourth, with comma`:

```cmake
add_test([====[D_Tests: fourth, with comma]====] [====[<build>/…/D_Tests.exe]====] [====[--test-case=fourth\, with comma]====])
set_tests_properties([====[D_Tests: fourth, with comma]====] PROPERTIES WORKING_DIRECTORY [====[<build>]====] TIMEOUT 9 LABELS [====[unit;dt]====])
set(CRAFT_DISCOVERED_D_Tests 5)
```

(Shortened: the file holds one such pair of lines per case, `set(…)` appears once at the end.)

---

## 5. Error Handling

No error codes — the script runs under ctest, not at configure time. `message(FATAL_ERROR …)` when:

| Case | Message |
|------|---------|
| Executable missing | `Test executable '<exe>' does not exist` |
| Framework neither catch2 nor doctest | `TestDiscoverList.cmake: unknown framework '<framework>'` |
| Listing fails | `Error running test executable '<exe>' <arguments>:` with `Result:` and `Output:` |

---

## 6. See Also

- [TestDiscover.md](TestDiscover.md) — writes the include file that includes this script
- [Solution_Schema.md](../../references/Solution_Schema.md) §8.8 — the field `discover`
- [Phase13_doc.md](../buildSystemTest/Phase13_doc.md) — self-test (names with `;`, `,`, `[`)

---

## 7. Changelog

| Version | Date | Changes |
|---------|------|---------|
| **1.0.0** | **2026-12-16** | **Initial (CMakeCraft v0.16.1)** |
