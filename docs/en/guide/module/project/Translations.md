# Translations.cmake — Module Documentation

> **Version:** 1.0.0
> **Date:** 2026-12-26
> **Type:** ModuleDoc
> **Status:** Active
> **Based on:** ModuleDoc v0.5
> **Target Audience:** Build System Developers
> **Language:** English
> **German:** [Translations.md](../../../../de/guide/module/project/Translations.md)
> **Module:** [`cmake/project/Translations.cmake`](../../../../../cmake/project/Translations.cmake)
> **Module Version:** 1.0.0
> **Phase:** 14 (translations, called from phases 3, 4, 7 and 8)

---

## Table of Contents

1. [Overview](#1-overview)
2. [Entry in Source.cmake](#2-entry-in-sourcecmake)
3. [API Reference](#3-api-reference)
4. [Error Handling](#4-error-handling)
5. [Loading in the Program](#5-loading-in-the-program)
6. [Particulars](#6-particulars)
7. [See Also](#7-see-also)
8. [Changelog](#8-changelog)

---

## 1. Overview

The module builds the Qt translations (`.ts`) of a target in as a resource. Without the list `<Target>_TRANSLATIONS` it
does nothing. It only checks the list; the build step itself is created by `_Qt6_configure_translations()` in
[Qt6.cmake](../externals/system/packages/Qt6_cmake.md).

```
Source.cmake: <Target>_TRANSLATIONS
     │   SourceCollect.cmake stores the list
     ▼
_craft_apply_translations()      ← after the externals of the target
     │   checks E108, E111, E110
     ▼
_Qt6_configure_translations()    ← Qt6.cmake
     │   lrelease: .ts → .qm, rcc: .qm → qrc_i18n.cpp
     ▼
:/i18n/<name>_<language>.qm and :/i18n/qtbase_<language>.qm in the program
```

---

## 2. Entry in Source.cmake

```cmake
set(MyApp_TRANSLATIONS
    "${CMAKE_CURRENT_LIST_DIR}/../translations/myapp_de.ts"
    "${CMAKE_CURRENT_LIST_DIR}/../translations/myapp_pt_BR.ts"
)
```

- A relative path counts from the folder of Source.cmake.
- The file name ends in the language: `_de`, `_pt_BR`, `_zh_Hant`. It comes from the name, not from the attribute
  `language` in the file, because the name determines the path in the program.
- The name of the variable is the full target name: for an app `<App>.Core_TRANSLATIONS`, `<App>_TRANSLATIONS`
  (runner) and `<App>.<Test>_TRANSLATIONS`.
- In mode `glob` (`settings.source.mode`) Source.cmake is not read, so there are no translations.

---

## 3. API Reference

### 3.1 _craft_apply_translations()

```cmake
_craft_apply_translations(TARGET_NAME [SOURCE_FROM])
```

| Parameter | Type | Mandatory | Description |
|-----------|-----|---------|--------------|
| `TARGET_NAME` | String | ✓ | CMake target, its externals already applied |
| `SOURCE_FROM` | String | — | Executable whose sources the target compiles too (`tests[].source_from`) |

The translations of the `SOURCE_FROM` executable come along if the test links Qt6. Without Qt6 they are left out.

**Callers:** LibraryCreate.cmake, ExecutableCreate.cmake, AppCreate.cmake (core, runner, tests), TestCreate.cmake.

---

## 4. Error Handling

| Code | Condition |
|------|-----------|
| E106 | Source package of a library with translations ([SourcePackage.cmake](SourcePackage.md)) |
| E108 | File does not exist |
| E110 | Target has translations but does not link Qt6 itself |
| E111 | File name is not `<name>_<language>.ts`, or two files have the same name |
| E506 | The Qt installation has no `lrelease` or no `qtbase_<language>.qm` (Qt6.cmake) |

All of them abort while configuring.

---

## 5. Loading in the Program

```cpp
QTranslator qtTexts;
QTranslator ownTexts;
if (qtTexts.load(":/i18n/qtbase_de.qm"))  QCoreApplication::installTranslator(&qtTexts);
if (ownTexts.load(":/i18n/myapp_de.qm"))  QCoreApplication::installTranslator(&ownTexts);
```

If the list belongs to a **static library** (also the core of an app), the linker would otherwise drop the resource. The
program therefore first calls, outside any namespace:

```cpp
Q_INIT_RESOURCE(MyApp_Core_i18n);   // <Target>_i18n, "MyApp.Core" becomes "MyApp_Core"
```

---

## 6. Particulars

- **Unfinished texts** (`type="unfinished"`) do not enter the `.qm`; the program shows them in the language of the
  source.
- **Texts of Qt itself** are included once per language. If `qtbase_pt_BR.qm` is missing, `qtbase_pt.qm` is used; in the
  program the file is still called `qtbase_pt_BR.qm`.
- **Same name in two targets of one program:** Both resources would have the same path, only one is loaded. The module
  does not check this; give the files of each target different names.
- **`lupdate`** (taking texts from the source into the `.ts`) is not called by CMakeCraft.
- Generated files are below `<build>/i18n/<Target>/`.

---

## 7. See Also

- [SourceCollect.cmake](../core/SourceCollect.md) §5.4 — reads the list
- [Qt6.cmake](../externals/system/packages/Qt6_cmake.md) §2.6 — build step
- [Qt6_Integration.md](../../userguides/Qt6_Integration.md) §5.8 — guide
- [ErrorCodes.md](../../references/ErrorCodes.md) — E106, E108, E110, E111, E506
- [Phase14_doc.md](../buildSystemTest/Phase14_doc.md) — self-test

---

## 8. Changelog

| Version | Date | Changes |
|---------|------|---------|
| **1.0.0** | **2026-12-26** | **Initial (CMakeCraft v0.21.0)** |
