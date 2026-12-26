# phase14.cmake — Module Documentation

> **Version:** 1.0.0
> **Date:** 2026-12-26
> **Type:** ModuleDoc
> **Path:** `cmake/buildSystemTest/phase14.cmake`
> **Status:** Stable
> **Language:** English
> **German:** [Phase14_doc.md](../../../../de/guide/module/buildSystemTest/Phase14_doc.md)

---

## Table of Contents

1. [Overview](#1-overview)
2. [Tests](#2-tests)
3. [Success Flag](#3-success-flag)
4. [See Also](#4-see-also)
5. [Changelog](#5-changelog)

---

## 1. Overview

**Phase 14** tests the list `<Target>_TRANSLATIONS` in Source.cmake (since CMakeCraft v0.21.0): the `.ts` files are then
in the program as a resource, together with the texts of Qt itself.

| Aspect | Description |
|--------|--------------|
| **Purpose** | Validate the error codes of wrong entries, the texts in every kind of target, a changed `.ts` |
| **Debug ID** | `PHASE14_TEST` |
| **Dependencies** | Translations.cmake, SourceCollect.cmake, Qt6.cmake, SourcePackage.cmake |
| **Demo** | no cases of the demo solution; everything runs in nested projects |
| **Prerequisite** | Qt6 with the Linguist tools and the catalogs `de` and `pt_BR`; without Qt6 only E108, E110 and E111 run |
| **Duration** | measured 30 s (Ninja, clang) and 80 s (Visual Studio, MSVC) |

Everything is written below `<build>/phase14/`. The nested projects use the generator, compilers and Qt of this build.

---

## 2. Tests

| Test | Checks |
|------|-------|
| 1 | `_craft_apply_translations()` is defined |
| 2 | Wrong entries abort configuring: no Qt6 (E110), file missing (E108), no `.ts`, no language in the name, two equal names (E111), no `qtbase_xx.qm` (E506) |
| 3 | A source package of a library with translations aborts (E106) |
| 4 | Executable, STATIC library, core, runner, app test and `tests[]` (own files and those of `source_from`): each program loads its files and compares the texts; `pt_BR` is taken as a whole |
| 5 | A changed `.ts` reaches the program with the next build |

Not tested: a Qt installation without `lrelease` (probed by hand, E506), Linux and macOS.

---

## 3. Success Flag

```cmake
set(PHASE14_TEST_PASSED TRUE CACHE BOOL "Phase 14 Test passed" FORCE)
```

---

## 4. See Also

- [Translations.cmake](../project/Translations.md)
- [Qt6.cmake](../externals/system/packages/Qt6_cmake.md) §2.6

---

## 5. Changelog

| Version | Date | Changes |
|---------|------|---------|
| **1.0.0** | **2026-12-26** | **Initial (CMakeCraft v0.21.0)** |
