# ErrorCodes — Reference

> **Version:** 1.14.0  
> **Date:** 2026-12-26  
> **Type:** Reference  
> **Status:** Stable  
> **Target Audience:** All developers  
> **Language:** English  
> **German:** [ErrorCodes.md](../../../de/guide/references/ErrorCodes.md)

---

## Table of Contents

1. [Overview](#1-overview)
2. [Conventions](#2-conventions)
3. [Fatal Errors (E)](#3-fatal-errors-e)
4. [Warnings (W)](#4-warnings-w)
5. [Quick Reference](#5-quick-reference)
6. [Usage in Code](#6-usage-in-code)
7. [See Also](#7-see-also)
8. [Changelog](#8-changelog)

---

## 1. Overview

This reference documents all error codes of the CMake Architecture build system with explanations and suggested fixes.

### Error Code Format

```
[E|W][K][NN]

E = Error (build aborts)
W = Warning (build continues)
K = Category (1 digit)
NN = Number (2 digits)
```

### Target Audience

- Developers troubleshooting a build
- Build system developers, for consistent error messages

---

## 2. Conventions

### 2.1 Error Code Ranges

| Range | Codes | Description |
|-------|-------|-------------|
| JSON/parsing | `E0xx` | Missing required fields, invalid JSON |
| Target creation | `E1xx` | Target already exists, dependency missing |
| Externals | `E2xx` | Fetch failed, Include.cmake missing |
| Tests | `E3xx` | Framework, source errors |
| App container | `E4xx` | App structure, directories |
| System externals | `E5xx` | find_package, components |
| Deprecation | `W0xx` | Outdated features/syntax |
| Configuration | `W1xx` | Suboptimal settings |
| Tools/setup | `W2xx` | Missing tools |
| External caching | `W3xx` | Offline mode, hook reuse |
| App container | `W4xx` | Optional directories |
| System external warnings | `W5xx` | Backup usage |
| Phase tests | `W6xx`–`W9xx` | Warnings of the self-tests (only with `RUN_BUILD_SYSTEM_TESTS=ON`) |

### 2.2 Severity Levels

| Symbol | Type | Meaning |
|--------|------|---------|
| ⛔ | FATAL_ERROR | Build aborts |
| ⚠️ | WARNING | Build continues |

---

## 3. Fatal Errors (E)

### 3.1 E0xx — JSON/Parsing Errors

#### E001 — Required field missing or empty

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.1.0 |

**Message:**
```
[E001] Executable #0 has no 'name' field
[E001] Solution.json: required field 'schemaVersion' missing or empty
[E001] Package 'K': required field 'contents' missing or empty
[E001] Fetched external 'mylib': 'tag' field is empty
[E001] Library 'MyLib': 'path' field is empty
[E001] Package 'K', contents[0]: 'from' field is empty
```

**Cause:** A required field of Solution.json is missing or empty. The text names the object (`Executable`, `Library`,
`Test`, `Package`, `Local external` …) and the field. Up to v0.18.0, E001 also reported other causes; since v0.19.0
they are E004, E006, E007, E108 and E109. Since v0.20.0 this includes a `path` given but empty for a library,
executable, test or app (before: the whole project folder, for apps the default), and an empty source in a package.

**Fix:**
```json
{
    "name": "MyApp",
    "path": "src/apps/myapp"
}
```

Without `path` the default path applies. The project root is `"."`.

---

#### E002 — Solution.json not found

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.1.0 |

**Message:**
```
[E002] Solution.json not found: <path>/Solution.json
```

**Cause:** There is no `Solution.json` in the project root. Up to v0.18.0, E002 also reported broken JSON and a wrong
`schemaVersion` (now E004) and a missing `schemaVersion` (now E001).

**Fix:**
- Make sure `Solution.json` is located in the project root
- Check the spelling (upper/lower case)

---

#### E003 — Schema version incompatible

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.6.0 |

**Message:**
```
[E003] Solution.json: schemaVersion 0.6 incompatible (expected major: 1, current: 1.0)
```

**Cause:** The major version of the schema in Solution.json does not match the version supported by the build
system (currently `1.0`, `cmake/project/Solution.cmake:64`). Since v0.18.0 an invalid library type is E004.

**Fix:**
- Set `schemaVersion` in Solution.json to a compatible version (e.g. `"1.0"`)
- Or update the build system if a newer schema version is needed

---

#### E004 — Invalid value in Solution.json

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.12.0 |

**Message:**
```
[E004] Solution.json: settings.msvc.parallel_compile must be a non-negative integer, got 'viele'
[E004] Solution.json: settings.sources.mode must be one of explicit, glob, auto, got 'globb'
[E004] Invalid library type 'OBJECT' for 'MyLib'. Valid: STATIC, SHARED, INTERFACE
[E004] Solution.json is not valid JSON: * Line 12, Column 5 ...
[E004] Solution.json: 'schemaVersion' has invalid format '1.0.3' (expected: MAJOR.MINOR)
[E004] Solution.json: libraries[1].dependencies must be an array, got string
[E004] Solution.json: externals must be an object, got array
```

**Cause:** The file is not valid JSON, or a field has a value CMakeCraft cannot use. The library type comes from `libraries[].type` or, if the
field is missing, from `settings.defaults.library_type`. Up to v0.17.0 it was reported as E003; an invalid
`settings.sources.mode` was only the warning W101, and `explicit` applied afterwards. Up to v0.18.0,
broken JSON and the format of `schemaVersion` were E002 (`1.0.3` was E003, `1.0-beta` was accepted), the type of
`documentation` was E001. CMakeCraft checks the type of all arrays, objects and paths since v0.20.0; before, a wrong
type counted as "not there", and `"dependencies": "CoreLib"` lost the dependency without a message.

**Fix:**
- Give `settings.msvc.parallel_compile` as an integer ≥ 0 (`0` or `1` = off), see
  [Solution_Schema.md §4.4](Solution_Schema.md#44-msvc)
- `settings.sources.mode`: `explicit`, `glob` or `auto`
- Library type: `STATIC`, `SHARED` or `INTERFACE`
- Invalid JSON: check the line named (comma, bracket, quote)
- Give `schemaVersion` as `"MAJOR.MINOR"` (currently `"1.0"`)
- Wrong type: the message names the place, `libraries[1]` is the second entry. Write lists in `[ ]` even for one value;
  `null` is a wrong type, leave out a field you do not need

---

#### E005 — Top-level CMakeLists.txt without project()

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.13.0 |

**Message:**
```
[E005] .../CMakeLists.txt has no project() line. Add 'project(<Name> LANGUAGES NONE)' directly after cmake_minimum_required() ...
```

**Cause:** Without an explicit `project()` in the top-level `CMakeLists.txt`, CMake inserts its
own `project(Project)` on line 1, **before** `cmake_minimum_required()`. The compilers are then
set up under the old rules: `CMAKE_MSVC_RUNTIME_LIBRARY` has no effect, and the configuration
`Testing` builds with the static CRT (`/MT`).

**Fix:**
```cmake
cmake_minimum_required(VERSION 3.26)
project(MeinProjekt LANGUAGES NONE)   # name/version come from Solution.json
include("${CMAKE_CURRENT_LIST_DIR}/CMakeCraftBootstrap.cmake")
```
Then configure once with `--fresh` — otherwise the cache still holds the old flags.

---

#### E006 — Combination of fields not allowed

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.19.0 |

**Message:**
```
[E006] Package 'K', contents[0]: exactly one of 'headers_of', 'binary_of', 'output_dir_of', 'from' is required
[E006] Package 'K': field 'contents' is not allowed together with 'library'
```

**Cause:** A `contents` entry of a package names no source or several, or a source package (`library`) also has
`contents`, `config` or `version_file`. Up to v0.18.0 it was E001.

**Fix:** Remove the extra field or add the missing source. See [Packages.md](Packages.md).

---

#### E007 — CMakeCraft function without a mandatory argument

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.19.0 |

**Message:**
```
[E007] collect_files: DIRECTORY is mandatory
[E007] collect_files: EXTENSIONS is mandatory
```

**Cause:** A `Source.cmake` calls `collect_files()` without `DIRECTORY` or `EXTENSIONS`. The error is there, not in
Solution.json. Up to v0.18.0 it was E001.

**Fix:** Give both arguments, see [SourceCollect.md](../module/core/SourceCollect.md).

---

#### E010 — External not defined in the externals block

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.1.0 |

**Message:**
```
[E010] External 'imgui' not defined in externals block
[E010] Test framework 'doctest' not defined in externals block
```

**Fix:**
```json
{
    "externals": {
        "imgui": {
            "git": "https://github.com/ocornut/imgui.git",
            "tag": "v1.90.1"
        }
    }
}
```

---

#### E012 — External: not exactly one source field

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.1.0 |

**Message:**
```
[E012] External 'mylib': No source field specified.
  Required: one of 'system', 'git', 'path', or 'archive'
  ...
[E012] External 'mylib': Multiple source fields specified: path;git
  Only one source field is allowed.
```

**Fix:** Exactly ONE source field per external: `system`, `git`, `path` or `archive`
(`Validation.cmake:68`; `vcpkg`, `conan`, `find_package` pass the check but end in the orchestrator with
`[E012] External 'mylib': No valid source field (system/git/path/archive)`).

---

#### E013 — Skipped external used

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.7.1 |

**Message:**
```
[E013] External 'future_lib' is skipped but used by target 'MyApp'. Remove from externals list or set skip: false
```

**Cause:** An external with `skip: true` is referenced by a target.

**Fix:** 
- Remove the external from the target's `externals` list, OR
- Set `skip: false` (or remove `skip`) in the external block

---

### 3.2 E1xx — Target Creation Errors

#### E101 — Dependency does not exist

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.1.0 |

**Fix:** Define the library in Solution.json or correct the typo.

---

#### E102 — Target already exists

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.1.0 |

**Fix:** Target names must be unique across libraries, executables AND tests.

---

#### E103 — Circular dependency

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.1.0 |

> Currently not raised (as of 2026-11-09). The case is not reported: CMakeCraft does
> not detect circular dependencies between targets (`cmake/core/Errors.cmake`).

**Description:** A circular dependency between targets was detected (A → B → C → A).

**Fix:** Extract shared code into a separate library.

---

#### E104 — Source.cmake not found

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.1.0 |

**Description:** The source mode is `explicit` and the source directory contains no `Source.cmake` file.

**Fix:** Create Source.cmake or change the mode to `auto`.

---

#### E105 — compile_options on an INTERFACE library

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.14.0 |

**Description:** A library with `"type": "INTERFACE"` carries `compile_options`. A header
library has no compilation of its own; the flag would have no effect anywhere.

**Fix:** Move the computation into `.cpp` files of a `STATIC` library and set the flags
there — or remove `compile_options`.

---

#### E106 — Source package cannot be expressed

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.14.0 |

**Description:** An entry `{ "library": … }` in the `packages` block names a library that
cannot be described in plain CMake: it is not `STATIC`, has C++20 modules or translations, a file or an include
folder lies outside `path` and `public_headers`, or an external is not local (system, fetched,
archive) or brings more than a header-only `INTERFACE` target with include folders in its own
folder, defines, compile options and compile features. The message names the library and, where
applicable, the external.

**Fix:** Rearrange the library or the external so that it fits, or do not build a source
package (binary package with `contents`). See [Packages.md](Packages.md) §2.5.

---

#### E107 — Doxyfile not found

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.15.0 |

**Description:** The block `documentation.doxygen` names in `doxyfile` a file that does not
exist (relative to the project root). The message names the full path.

```
[E107] documentation.doxygen: Doxyfile not found: <project root>/Doxyfile
```

**Fix:** Correct the path in `doxyfile` or create the Doxyfile. See
[Solution_Schema.md](Solution_Schema.md) §10.

---

#### E108 — Path does not exist

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.19.0 |

**Message:**
```
[E108] Library 'MyLib': Source path does not exist: projects/libs/MyLib/src
[E108] Executable 'MyApp': Source path does not exist: projects/exec/MyApp/src
[E108] Package 'K': folder does not exist: assets
[E108] Package 'K': version_file not found: VERSION.in
[E108] Target 'MyApp': translation file does not exist: <root>/translations/myapp_de.ts
```

**Cause:** A path from Solution.json does not exist on disk: `path` of a library or executable (also the default path
without `path`), `from` or `version_file` of a package. Up to v0.18.0 it was E001. Tests (E305), apps (E402), local
externals (E214) and the Doxyfile (E107) have codes of their own.

Since v0.21.0 this includes a file of `<Target>_TRANSLATIONS` (Source.cmake).

**Fix:** Correct the path or create the folder or file.

---

#### E109 — Package: library without public headers

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.19.0 |

**Message:**
```
[E109] Package 'K': 'headers_of' names library 'MyLib', which has no public headers (set 'public_headers' there)
```

**Cause:** A `contents` entry names with `headers_of` a library that has no `public_headers`. Up to v0.18.0 it was
E001.

**Fix:** Set `public_headers` for the library or remove the entry.

---

#### E110 — Translations without Qt6

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.21.0 |

**Message:**
```
[E110] Target 'MyApp' has MyApp_TRANSLATIONS but does not use Qt6. Add the Qt6 external to the 'externals' of this target.
```

**Cause:** Source.cmake sets `<Target>_TRANSLATIONS`, but the target does not name the Qt6 external itself. An entry
only at a library the target uses is not enough.

**Fix:** Add Qt6 to `externals` of the target (app: `core.externals` or `runner.externals`), or remove the list.

---

#### E111 — Translation file has a wrong name

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.21.0 |

**Message:**
```
[E111] Target 'MyApp': translation file must be named <name>_<language>.ts, e.g. myapp_de.ts or myapp_pt_BR.ts: <file>
[E111] Target 'MyApp': two translation files are named myapp_de.ts - both would become the same resource: <file>
```

**Cause:** The file name does not end in a language and `.ts`, or two files of the target have the same name. The name
becomes the path in the program (`:/i18n/myapp_de.qm`).

**Fix:** Rename the file. See [Translations.md](../module/project/Translations.md).

---

### 3.3 E2xx — Externals Errors

#### E201 — Fetched external: no target in registry

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.1.0 |

**Message:**
```
[E201] Fetched external 'mylib': No target in registry. PostFetch hook required?
[E201] Fetched external 'mylib': No CMake support, PostFetch hook required but no targets created
```

The second message appears with `cmakeSupport: false` when no target is registered after the PostFetch hook
(`cmake/externals/fetched/Handler.cmake:118`).

**Fix:**
1. Check whether the external is a CMake project
2. Create a PostFetch hook if needed
3. Or use a local external with its own Include.cmake

---

#### E202 — External fetch failed

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.1.0 |

**Fix:**
- Check the network connection
- Check the URL in Solution.json
- Does the tag/branch exist?

---

#### E203 — Target of an external not found

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | — |

**Message:**
```
[E203] Target 'glfw' for external 'glfw' not found
```

**Description:** The main target registered for an external does not exist when linking
(`cmake/externals/registry/Targets.cmake:266`).

**Fix:** Check the hook or Include.cmake that creates and registers the target.

---

#### E213 — Local external: Include.cmake not found

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.1.0 |

**Fix:** Create the file: `externals/${name}/Include.cmake`

---

#### E214 — Local external: path does not exist

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.1.0 |

**Fix:** Check the path in Solution.json.

---

#### E215 — Fetched external: not exactly one of tag, branch, commit

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.1.0 |

**Message:**
```
[E215] Fetched external 'mylib': No tag/branch/commit specified
[E215] Fetched external 'mylib': Multiple version refs specified (use only one of tag/branch/commit)
```

**Cause:** A `git` external gives no version reference or several. An empty one is E001 since v0.19.0; before, an empty
`tag` silently fetched the default branch.

**Fix:** Specify exactly one of `tag`, `branch` or `commit`.

---

#### E216 — Explicitly specified hook not found

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.1.0 |

**Fix:** Create the hook file or remove the hook entry.

---

#### E217 — PostFetch hook required but not present

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.1.1 |

**Message:**
```
[E217] External 'imgui': PostFetch hook required (cmakeSupport=false) but not found
```

> Currently not raised (as of 2026-11-09). The case is reported as E201:
> `Fetched external '<name>': No CMake support, PostFetch hook required but no targets created`
> (`cmake/externals/fetched/Handler.cmake:118`).

**Fix:**
1. Create a PostFetch hook: `cmake/externals/hooks/postfetch/${name}.cmake`
2. Or set `cmakeSupport: true` (if the external does have a CMakeLists.txt after all)

---

#### E218 — Not cached and offline mode enabled

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.1.2 |

**Message:**
```
[E218] External 'glfw': Not cached and offline mode enabled
```

**Description:** `EXTERNALS_OFFLINE` forbids fetching, but there is nothing usable under
`.externals/<name>/`. Since v0.9.1 the message also covers the case where something is
there but it is not a complete clone.

**Fix:**
1. Configure once with a network connection and without `EXTERNALS_OFFLINE`
2. Or take over a populated `.externals/` from another working copy

---

#### E219 — Cache directory cannot be removed

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.9.1 |

**Message:**
```
[E219] External 'glfw': Could not remove the cache directory
    .../.externals/glfw
  It is left over from an aborted fetch and has to go before the external can be fetched again.
  ...
```

**Description:** An unusable cache directory has to go before a new clone can be made —
but deleting it failed. The build system can do nothing more at this point.

**Fix:**
1. Close programs that keep something open in the directory (editor, Explorer window,
   terminal that `cd`'d there, virus scanner)
2. Delete `.externals/<name>/` by hand
3. Configure again

If it persists, the **path is usually too long**: the project path plus the directory
depth of the third-party project exceeds the limit of the toolchain on Windows. Then move
the project to a shorter path or enable long paths in Windows and Git
(`git config --global core.longpaths true`).

---

#### E220 — Archive external: field `pin` missing

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.10.0 |

**Message:**
```
[E220] Archive external 'sichttest': 'pin' field is required.
  Example: { "archive": true, "pin": "sichttest.pin" }
```

**Description:** An external with `"archive": true` names no pin file. Version, address and
checksum live only there.

**Fix:** Create a pin file and name it with `"pin"` — see [Packages.md](Packages.md) §4.

---

#### E221 — FetchContent sub-build cannot be removed

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.16.2 |

**Message:**
```
[E221] External 'glfw': Could not remove the FetchContent sub-build
    .../out/build/<preset>/_deps/glfw-subbuild
  It was configured with another generator, platform or toolset and has to go before the external can be configured.
  ...
```

**Description:** A FetchContent sub-build comes from another generator, platform or
toolset (see [W305](#w305--fetchcontent-sub-build-of-another-generator-removed)).
CMakeCraft tried to remove it, but the deletion failed.

**Fix:**
1. Close programs that hold something open in the directory (Visual Studio,
   editor, Explorer window, virus scanner)
2. Delete `out/build/<preset>/_deps/<name>-subbuild` by hand
3. Configure again

The sources in `.externals/` stay.

---

### 3.4 E3xx — Test Errors

#### E301 — App test target without framework

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | — |

**Message:**
```
[E301] App 'MyApp': No framework specified for test 'UnitTests'. Set tests.framework or targets[].framework
```

The code does not occur for `tests[]`: `doctest` is the default there. Up to v0.16.4, E301 reported an unknown framework
for `tests[]` (now E302).

**Fix:** Set `tests.framework` for all test targets of the app or `framework` on the single target.

---

#### E302 — Unknown test framework

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | — |

**Message:**
```
[E302] Test 'MyTests': Unknown framework 'boost'. Valid: doctest;googletest;catch2
[E302] App 'MyApp': Unknown framework 'boost' for test 'UnitTests'. Valid: doctest;googletest;catch2
```

Up to v0.16.4, E302 reported a missing executable from `source_from` for `tests[]` (now E308).

**Fix:** Valid frameworks: `doctest`, `googletest`, `catch2`. GoogleTest is named `googletest`, not `gtest`.

---

#### E303 — App test target without name

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | — |

**Message:**
```
[E303] App 'MyApp': Test target [0] missing required 'name' field
```

An entry in `tests[]` without `name` reports E001. Up to v0.16.4, E303 reported a missing source path for `tests[]`
(now E305).

**Fix:** Set `name` in the entry of `apps[].tests.targets[]`.

---

#### E304 — App test target without type

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | — |

**Message:**
```
[E304] App 'MyApp': Test target 'UnitTests' missing required 'type' field
```

**Fix:** Give `type` in the entry of `apps[].tests.targets[]` (`unit`, `integration`, …).

---

#### E305 — Test source path does not exist

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | — |

**Message:**
```
[E305] Test 'MyTests': Source path does not exist: <path>
[E305] App 'MyApp': Test 'UnitTests' path does not exist: <path>
```

**Fix:** Create the folder or correct `path`. Default for `tests[]`: `projects/tests/{type}/{name}/src`, for apps:
`tests/{type}/{name}` in the folder of the app.

---

#### E307 — discover: script of the test framework not found

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.16.0 (no longer raised since v0.16.1) |

> No longer raised since v0.16.1 (as of 2026-12-16): `discover` no longer needs a script of a test framework;
> CMakeCraft lists catch2 and doctest itself (`cmake/project/TestDiscoverList.cmake`). The code stays reserved
> (`cmake/core/Errors.cmake`, catalog).

**Description (v0.16.0):** A test target with `"discover": true` needed the script its framework uses to list the
test cases: `Catch.cmake` for `catch2`, `doctestAddTests.cmake` for `doctest`. If it was not in the external,
configuring aborted; the message named every folder searched.

```
[E307] Test 'D_Tests': discover=true needs doctestAddTests.cmake of the doctest external, searched:
  <External>/scripts/cmake
  <External>/cmake
  <External>
```

**Fix:** Switch to CMakeCraft v0.16.1 or later (`cmakecraft.pin`). See
[Solution_Schema.md](Solution_Schema.md) §8.8.

---

#### E308 — source_from: executable not found

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.17.0 (was E302) |

**Message:**
```
[E308] source_from: Executable 'MyApp' not found
```

**Fix:** Check the name in `source_from`; the executable must be listed in `executables[]`.

---

### 3.5 E4xx — App Container Errors

#### E400 — App definition without name (no longer raised)

> No longer raised since v0.18.0, the code stays reserved. The check while reading an app
> (`AppCollect.cmake`) now reports E401 like `Apps.cmake`.

---

#### E401 — App: name is a required field

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.2.0 (Phase 8) |

**Message:**
```
[E401] App #0 has no 'name' field
[E401] App definition missing required 'name' field
```

**Fix:** Add the `name` field to the app definition.

---

#### E402 — App path does not exist

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.2.0 (Phase 8) |

**Fix:** Check the path or create the directory.

---

#### E403 — App has no src/ directory

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.2.0 (Phase 8) |

**Fix:** Create a `src/` directory in the app container.

---

#### E404 — App has no source files in src/

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.2.0 (Phase 8) |

**Fix:** Add source files (.cpp) to `src/`.

---

#### E405 — App dependency not found

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.2.0 (Phase 8) |

**Fix:** Define the dependency in Solution.json.

---

#### E406 — App has no main/ directory

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.2.0 (Phase 8) |

**Fix:** Create a `main/` directory for the entry point.

---

#### E407 — App has no source files in main/

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.2.0 (Phase 8) |

**Fix:** Add an entry point file (main.cpp) to `main/`.

---

### 3.6 E5xx — System External Errors

The system handler calls `find_package()` **without** `REQUIRED`
(`cmake/externals/system/Handler.cmake:270`, `:273`). If `<Package>_FOUND` stays false and the
external is `required` (default), `_system_external_not_found()` names the cause as E503, E504
or E505 (`Handler.cmake:290`). CMake's own diagnostics appear before it as a warning. If the
external is `"required": false`, there is no error, only `[<name>] <Package> not found (optional)`
(`Handler.cmake:293`).

#### E502 — package field missing

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.2.0 |

**Message** (`cmake/core/Validation.cmake:104`, `cmake/externals/system/Handler.cmake:180`):
```
[E502] System external 'qt6': 'package' field is required.
  Example: { "system": true, "package": "Qt6" }
```

**Fix:** Specify the `package` field for system externals.

---

#### E503 — find_package failed

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.2.0 |

**Message** when CMake finds no configuration file of the package (`Handler.cmake:128`):
```
[E503] System external 'qt6': find_package(Qt6) failed.

  Possible solutions:
    1. Set Qt6_ROOT environment variable
    2. Add 'hints' in Solution.json
    3. Install Qt6 to a standard location

  Example Solution.json:
    "qt6": {
      "system": true,
      "package": "Qt6",
      "hints": ["C:/Path/To/Qt6"]
    }
```

Two further variants with the same solution lines:

- Configuration files found, but none accepted and no `version` set
  (`Handler.cmake:120`): `find_package(Qt6) failed - no configuration file was accepted.`,
  followed by `Considered:` with one line `<file> (version <version>)` each.
- Configuration accepted, but the package reports itself as not found, without `components`
  being set (`Handler.cmake:101`): additionally
  `Reason given by the package: <Package>_NOT_FOUND_MESSAGE`.

An external that is not registered when it is linked reports
`[E503] System external '<name>' not properly registered` (`Handler.cmake:331`).

**Fix:** Install the package or give its location via `<Package>_ROOT`, `hints` in
Solution.json or `CMAKE_PREFIX_PATH`.

---

#### E504 — Component not found

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.2.0 (raised since v0.14.1) |

**Message** (`Handler.cmake:91`):
```
[E504] System external 'qt6': Qt6 was found (<Qt6_DIR>), but not with all requested components: Core, Widgets, Charts
  Reason given by the package: <Qt6_NOT_FOUND_MESSAGE>

  Possible solutions:
    1. Install the missing component(s) for this Qt6 installation
    2. Remove components the project does not use from 'components' in Solution.json
```

**Description:** The package configuration was accepted (`<Package>_DIR` set), but at least
one of the components in `components` is missing. The message names all requested components;
which one is missing is stated in the package's reason (`<Package>_NOT_FOUND_MESSAGE`).

**Fix:** Install the missing component for this installation or remove it from `components`.

---

#### E505 — Version not satisfied

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.2.0 (raised since v0.14.1) |

**Message** (`Handler.cmake:109`):
```
[E505] System external 'qt6': no Qt6 with a version compatible to the requested '6.9' was found.
  Considered:
    C:/Qt/6.8.0/msvc2022_64/lib/cmake/Qt6/Qt6Config.cmake (version 6.8.0)

  Possible solutions:
    1. Install a compatible Qt6 version and point Qt6_ROOT or 'hints' to it
    2. Adjust 'version' in Solution.json
```

**Description:** `version` is set, and CMake only considered configuration files with an
unsuitable version. Without `version` the same case is E503.

**Fix:** Install a suitable version and point `<Package>_ROOT` or `hints` to it, or adjust
`version` in Solution.json.

---

#### E506 — Qt cannot translate

| Aspect | Value |
|--------|-------|
| **Severity** | ⛔ FATAL |
| **Since** | v0.21.0 |

**Message:**
```
[E506] Target 'MyApp' has translations, but this Qt has no lrelease (package Qt6LinguistTools): C:/Qt/6.10.1/msvc2022_64/lib/cmake/Qt6
[E506] Target 'MyApp' has translations for 'de', but this Qt has no qtbase_de.qm (texts of Qt itself, e.g. of buttons). Searched in: C:/Qt/6.10.1/msvc2022_64/translations
```

**Cause:** A target has `<Target>_TRANSLATIONS`, but the Qt installation found lacks `lrelease` or Qt's own catalog for
this language. Without them the program would silently stay in the language of the source.

**Fix:** Install the Qt Linguist tools and the translations of this Qt installation. On Linux these are separate
packages. If the file name has a typo (`myapp_xx.ts`), rename the file.

---

## 4. Warnings (W)

### 4.1 W0xx — Deprecation Warnings

#### W001 — Outdated schema

| Aspect | Value |
|--------|-------|
| **Severity** | ⚠️ WARNING |
| **Since** | v0.1.0 |

> Currently not raised (as of 2026-11-09). The case is reported as E001, E003, E004, W101 or W102
> (`cmake/project/Solution.cmake:103`, `:115`, `:123`, `:128`, `:130`). W001 only appears in
> `validate_solution_schema()` (`cmake/core/Validation.cmake:407`, `:413`), which nothing calls.

**Description:** The Solution.json uses an outdated schema.

---

#### W002 — Outdated syntax/field

| Aspect | Value |
|--------|-------|
| **Severity** | ⚠️ WARNING |
| **Since** | v0.1.0 |

> Currently not raised (as of 2026-11-09). The case is not reported: no module checks
> for outdated fields.

**Description:** A field or syntax will be removed in the future.

---

### 4.2 W1xx — Configuration/Validation Warnings

#### W101 — Schema version too low

| Aspect | Value |
|--------|-------|
| **Severity** | ⚠️ WARNING |
| **Since** | v0.6.0 |

**Message:**
```
[W101] Solution.json: schemaVersion <MAJOR.MINOR> < 1.0, some features may not be available
```

**Description:** The Solution.json uses an older minor version of the schema. Newer features of the build system
may not be available. With today's `1.0` (minor 0) this message cannot occur.

**Fix:** Update `schemaVersion` in Solution.json to the current version.

---

#### W102 — Schema version too high

| Aspect | Value |
|--------|-------|
| **Severity** | ⚠️ WARNING |
| **Since** | v0.6.0 |

**Message:**
```
[W102] Solution.json: schemaVersion 1.1 > 1.0, some features may not work correctly
```

**Description:** The Solution.json uses a newer schema version than the build system supports. Some features may not work correctly.

**Fix:** Update the build system or lower `schemaVersion`.

---

#### W103 — Include.cmake creates executables

| Aspect | Value |
|--------|-------|
| **Severity** | ⚠️ WARNING |
| **Since** | v0.1.0 |

**Description:** An external's Include.cmake creates executable targets (IDE clutter).

---

#### W104 — Include.cmake includes examples

| Aspect | Value |
|--------|-------|
| **Severity** | ⚠️ WARNING |
| **Since** | v0.1.0 |

**Description:** An Include.cmake includes example or test directories.

---

#### W105 — Version not SemVer-compliant

| Aspect | Value |
|--------|-------|
| **Severity** | ⚠️ WARNING |
| **Since** | v0.1.0 |

> Currently not raised (as of 2026-11-09). The case is not reported: no module checks
> the version format. W106–W108 are never raised either (`cmake/core/Errors.cmake`).

**Correct format:** `MAJOR.MINOR.PATCH` (e.g. `1.0.0`)

---

#### W109 — C++20 modules used

| Aspect | Value |
|--------|-------|
| **Severity** | ⚠️ WARNING |
| **Since** | v0.1.0 |

**Description:** The target uses C++20 module interface units, which are still experimental.

---

#### W110 — GLOB fallback active

| Aspect | Value |
|--------|-------|
| **Severity** | ⚠️ WARNING |
| **Since** | v0.1.0 |

**Description:** No Source.cmake found, GLOB is used as a fallback.

---

#### W111 — Source.cmake present but without source files

| Aspect | Value |
|--------|-------|
| **Severity** | ⚠️ WARNING |
| **Since** | — |

**Message:**
```
[W111] Source.cmake exists but defines no files: <path>/Source.cmake
[W111] Source.cmake for '<target>' defines no compilable files
```

**Description:** A `Source.cmake` lists no source files. In source mode `auto` (first message) the build system falls
back to GLOB. In mode `explicit` (second message, W101 up to v0.17.0) the target has no sources; W113 follows, for an
app E404 or E407.

**Fix:** List the files in `Source.cmake`.

---

#### W112 — Package names a target that does not exist

| Aspect | Value |
|--------|-------|
| **Severity** | ⚠️ WARNING |
| **Since** | v0.10.0 |

**Description:** An entry in `packages[].contents` (`headers_of`, `binary_of`,
`output_dir_of`) names a target that does not exist in this configure — skipped, hidden by
`BUILD_ONLY`, or for another platform. The target `package_<name>` is then not created.

**Fix:** If the name is correct, there is nothing to do. Otherwise correct the name in `Solution.json`.

---

#### W113 — Target without source files

| Aspect | Value |
|--------|-------|
| **Severity** | ⚠️ WARNING |
| **Since** | v0.18.0 |

**Message:**
```
[W113] Library 'CoreLib': No source files found in projects/libs/CoreLib/src
[W113] Executable 'MyApp': No source files found in projects/exec/MyApp/src
[W113] Test 'MyTest': No source files found
```

**Description:** The source directory contains no compilable file, or `Source.cmake` lists none (W111 comes first then).
The same for libraries, executables, `tests[]` and app tests. An app test is skipped; for the others CMake itself
aborts afterwards (`No SOURCES given to target` or `can not determine linker language`), unless the target has other
usable files. Up to v0.17.0 it was W101, for app tests W403.

**Fix:** Add source files or list them in `Source.cmake`. A header-only library is `INTERFACE`.

---

#### W114 — PCH enabled but header not found

| Aspect | Value |
|--------|-------|
| **Severity** | ⚠️ WARNING |
| **Since** | v0.18.0 |

**Message:**
```
[W114] Library|Executable|App '<name>': PCH enabled but '<header>' not found in pch/, src/, or root
```

**Description:** The precompiled header is enabled, but the specified file does not exist. The target builds without
PCH. Up to v0.17.0 it was W101, for apps W402.

**Fix:** Create the header, correct `pch.header`, or turn PCH off.

---

### 4.3 W2xx — Tools/Setup Warnings

#### W201 — Clang-Tidy not found

| Aspect | Value |
|--------|-------|
| **Severity** | ⚠️ WARNING |
| **Since** | v0.1.0 |

**Description:** `ENABLE_CLANG_TIDY=ON` is set, but clang-tidy was not found.

---

#### W202 — Doxygen not found

| Aspect | Value |
|--------|-------|
| **Severity** | ⚠️ WARNING |
| **Since** | v0.15.0 |

**Description:** Solution.json has the block `documentation.doxygen`, but `find_package(Doxygen)`
does not find Doxygen. Configuring continues; the target (`docs` or the name from `target`)
still exists and fails when built with the message that Doxygen is missing.

```
[W202] documentation.doxygen: Doxygen not found - target 'docs' fails when built. Install Doxygen or set DOXYGEN_EXECUTABLE, then configure again.
```

**Fix:** Install Doxygen (or set `DOXYGEN_EXECUTABLE`) and configure again.

---

### 4.4 W3xx — External Caching Warnings

#### W301 — External used from cache (offline mode)

| Aspect | Value |
|--------|-------|
| **Severity** | ⚠️ WARNING |
| **Since** | v0.1.2 |

> Currently not raised (as of 2026-11-09). The case is not reported: a matching cache
> is used silently (`cmake/externals/core/Fetch.cmake:147–150`); if the version differs, W302
> follows (`Fetch.cmake:155`).

**Description:** Offline mode active, the cached external is used.

---

#### W302 — Version differs, offline mode uses the cache

| Aspect | Value |
|--------|-------|
| **Severity** | ⚠️ WARNING |
| **Since** | v0.1.2 |

**Message:**
```
[W302] External 'glfw': Version mismatch but offline mode - using cached
```

**Description:** The cached version does not match the tag/branch/commit given in
`Solution.json`. Because `EXTERNALS_OFFLINE` is set, it is used anyway instead of aborting
the build.

**Fix:** Configure without offline mode so that the right version is fetched.

---

#### W303 — Incomplete clone in the cache

| Aspect | Value |
|--------|-------|
| **Severity** | ⚠️ WARNING |
| **Since** | v0.9.1 |

**Message:**
```
[W303] External 'glfw': Incomplete clone in cache (leftover of an aborted fetch) - removing and fetching again: .../.externals/glfw
[W303] External 'glfw': Cache directory is not a git clone - removing and fetching again: .../.externals/glfw
```

**Description:** `.externals/<name>/` contained the remains of an aborted clone — a `.git`
without a checked-out state. `git clone` creates `.git` early and fills it afterwards; if the
operation aborts (network gone, Ctrl-C, disk full), exactly that is left behind.

CMakeCraft detects this, deletes the directory and fetches again. **There is nothing to
do** — the warning only says why a download happens at this point although something
seemed to be in the cache.

Before v0.9.1 this state was reported as "Version mismatch", which pointed in the wrong
direction.

**Fix:** none. If the warning appears on *every* configure, the clone aborts
reproducibly — then check the network connection or the disk space.

---

#### W304 — Archive external not available

| Aspect | Value |
|--------|-------|
| **Severity** | ⚠️ WARNING |
| **Since** | v0.10.0 |

**Message:**
```
[W304] Archive external 'sichttest' is not available - targets build without it
```

**Description:** The package could not be obtained from any source (cache empty, no network,
no match in the fallback paths, checksum or version does not match). Immediately before it
there is a `[CraftPackage]` warning that names every source tried, with the reason.

The build continues: targets that name the external get neither include path nor define nor
runtime files.

**Fix:** Restore the network, put the archive into a fallback path, or set
`-D<NAME>_LOCAL_DIR=<unpacked package>` — see [Packages.md](Packages.md) §3.4.

---

#### W305 — FetchContent sub-build of another generator removed

| Aspect | Value |
|--------|-------|
| **Severity** | ⚠️ WARNING |
| **Since** | v0.16.2 |

**Message:**
```
[W305] External 'glfw': FetchContent sub-build of another generator, platform or toolset - removing it, FetchContent sets it up again:
    .../out/build/<preset>/_deps/glfw-subbuild
    generator: 'Visual Studio 17 2022' -> 'Visual Studio 18 2026'
  The build folder comes from another Visual Studio version or another preset setting; '--fresh' clears only the top-level cache.
```

**Description:** FetchContent sets up a small sub-build in `_deps/<name>-subbuild`
for every fetched external, with a `CMakeCache.txt` of its own. `--fresh` clears
only the top-level cache. If the generator (another Visual Studio version), the
platform or the toolset changes — for example when moving to CMakeCraft v0.16.2,
whose VS presets set `-A x64` explicitly — CMake would stop inside FetchContent
with "Does not match the generator (platform) used previously". CMakeCraft compares
the sub-builds first and removes one that differs; FetchContent sets it up again.
The sources in `.externals/` stay.

CMakeCraft cannot check the top-level cache: CMake compares it before it reads
any `CMakeLists.txt`. There `--fresh` helps.

**Fix:** None needed. If the sub-build cannot be removed,
[E221](#e221--fetchcontent-sub-build-cannot-be-removed) follows.

---

#### W306 — Fetched external not ready

| Aspect | Value |
|--------|-------|
| **Severity** | ⚠️ WARNING |
| **Since** | v0.18.0 |

**Message:**
```
[W306] External 'glfw' not ready when applying to MyApp
[W306] External 'glfw': No target to link
```

**Description:** A target uses a `git` external the externals pipeline has not processed yet; it then has no target to link
either. This does not happen in the normal flow, because externals are processed before all targets. The target builds
without the external. Up to v0.17.0 it was W101.

**Fix:** Call `apply_external_to_target()` only after the externals pipeline.

---

### 4.5 W4xx — App Container Warnings

#### W401 — App has no include/ directory

| Aspect | Value |
|--------|-------|
| **Severity** | ⚠️ WARNING |
| **Since** | v0.2.0 (Phase 8) |

**Description:** The app container directory has no `include/` for public headers.

---

#### W402 — parallel on a serial test type

| Aspect | Value |
|--------|-------|
| **Severity** | ⚠️ WARNING |
| **Since** | v0.2.0 (Phase 8) |

**Message:**
```
[W402] App 'MyApp': Test 'Speed' (type 'performance') has parallel=true. This type typically runs serial for accurate results.
```

**Description:** A test target sets `parallel: true`, but its type usually runs serially (`performance`, `system`, `fuzz`,
`security`, `ui`). The test still runs in parallel. Since v0.18.0 a missing PCH header of an app is W114.

**Fix:** Omit `parallel`, or do nothing if it is intended.

---

#### W403 — tests.targets without tests/ directory

| Aspect | Value |
|--------|-------|
| **Severity** | ⚠️ WARNING |
| **Since** | v0.2.0 (Phase 8) |

**Message:**
```
[W403] App 'MyApp': tests.targets configured but no tests/ directory
```

**Description:** The app describes test targets, but the app container has no `tests/` directory. No tests are created.
Since v0.18.0 an app test without source files is W113.

**Fix:** Create `tests/<type>/<name>/` or remove `tests`.

---

#### W404 — tests.targets is empty

| Aspect | Value |
|--------|-------|
| **Severity** | ⚠️ WARNING |
| **Since** | v0.18.0 |

**Message:**
```
[W404] App 'MyApp': tests.targets is empty
```

**Description:** The list `tests.targets` is present but has no entry. Up to v0.17.0 it was W401.

**Fix:** Add a test target or remove `tests`.

---

### 4.6 W5xx — System External Warnings

#### W501 — Backup path used

| Aspect | Value |
|--------|-------|
| **Severity** | ⚠️ WARNING |
| **Since** | v0.2.0 |

**Message** (`cmake/externals/system/Handler.cmake:245`):
```
[W501] [qt6] Using backup location: C:/Qt/6.8.0/msvc2022_64
  Consider setting Qt6_ROOT environment variable.
```

**Description:** Primary path not found, the backup path is used.

---

### 4.7 W6xx–W9xx — Phase Test Warnings

Only in the self-test (`RUN_BUILD_SYSTEM_TESTS=ON`, preset `craft-selftest`); files under
`cmake/buildSystemTest/`. They indicate that a check step could not run, or not completely.

| Code | File | Message | Meaning |
|------|------|---------|---------|
| W601 | `phase6.cmake:36`, `:213` | `GLFW target not found - may not be used by any executable` / `Phase 6: could not create the test repository - clone detection not verified` | Git external test: target `glfw` missing, or the test repository for clone detection could not be created |
| W602 | `phase6.cmake:117` | `SOLUTION_EXTERNALS_JSON not set` | externals block not loaded, check skipped |
| W701 | `phase7.cmake:85` | `SOLUTION_JSON not available` | Solution.json not loaded, phase 7 skipped |
| W801 | `phase8.cmake:75` | `SOLUTION_JSON not available` | Solution.json not loaded, phase 8 (app container) skipped |
| W802 | `phase8.cmake:253` | `Core library should be STATIC, found: <type>` | `<App>.Core` is not a STATIC library |
| W803 | `phase8.cmake:289` | `Runner does not link against Core` | The app executable does not link `<App>.Core` |
| W901 | `phase9.cmake:121` | `System external '<name>' missing 'package' field` | System external without `package` |
| W902 | `phase9.cmake:217` | `<n> external(s) have conflicting type fields` | Externals with more than one of `system`, `git`, `path` |
| W999 | `phase1.cmake:120`, `phase3.cmake:68`, `:235`, `phase5.cmake:88` | `Test warning (expected, can be ignored)` and others | Probe warning of phase 1 (expected); phase 3: no executables defined or no targets created; phase 5: `bass` not linked |

---

## 5. Quick Reference

### 5.1 Fatal Errors (E)

| Code | Category | Description |
|------|----------|-------------|
| E001 | JSON | Required field missing or empty |
| E002 | JSON | Solution.json not found |
| E003 | JSON | Schema version incompatible (major) |
| E004 | JSON | Invalid value in Solution.json |
| E005 | Setup | Top-level CMakeLists.txt without project() |
| E006 | JSON | Combination of fields not allowed (packages) |
| E007 | Setup | CMakeCraft function without a mandatory argument |
| E010 | JSON | External not in the externals block |
| E012 | JSON | Not exactly one source field |
| E013 | External | Skipped external used |
| E101 | Target | Dependency does not exist |
| E102 | Target | Target already exists |
| E103 | Target | Circular dependency (currently not raised) |
| E104 | Target | Source.cmake not found (mode=explicit) |
| E105 | Target | compile_options on an INTERFACE library |
| E106 | Target | Source package cannot be expressed in plain CMake |
| E107 | Target | Doxyfile from `documentation.doxygen` not found |
| E108 | Target | Path does not exist (library, executable, package, translation file) |
| E109 | Target | Package: library of `headers_of` without public headers |
| E110 | Target | Translations, but the target does not use Qt6 |
| E111 | Target | Translation file has a wrong name or appears twice |
| E201 | External | Fetched external: no target in registry |
| E202 | External | External fetch failed |
| E203 | External | Target of an external not found |
| E213 | External | Local external: Include.cmake missing |
| E214 | External | Local external: path does not exist |
| E215 | External | Fetched external: not exactly one of tag/branch/commit |
| E216 | External | Explicitly specified hook missing |
| E217 | External | PostFetch hook required (cmakeSupport=false; currently not raised, reported as E201) |
| E218 | External | Not cached and offline mode enabled |
| E219 | External | Cache directory cannot be removed |
| E220 | External | Archive external: field `pin` missing |
| E221 | External | FetchContent sub-build (another generator) cannot be removed |
| E301 | Test | App test target without framework |
| E302 | Test | Unknown test framework |
| E303 | Test | App test target without name |
| E304 | Test | App test target without type |
| E305 | Test | Test source path does not exist |
| E307 | Test | `discover`: script of the test framework not found (v0.16.0 only; no longer raised since v0.16.1) |
| E308 | Test | `source_from`: executable not found |
| E400 | AppContainer | No longer raised since v0.18.0 (E401) |
| E401 | AppContainer | name is a required field |
| E402 | AppContainer | App path does not exist |
| E403 | AppContainer | No src/ directory |
| E404 | AppContainer | No sources in src/ |
| E405 | AppContainer | Dependency not found |
| E406 | AppContainer | No main/ directory |
| E407 | AppContainer | No sources in main/ |
| E502 | System | package field missing |
| E503 | System | find_package failed |
| E504 | System | Component not found |
| E505 | System | Version not satisfied |
| E506 | System | Qt without `lrelease` or without `qtbase_<language>.qm` |

### 5.2 Warnings (W)

| Code | Category | Description |
|------|----------|-------------|
| W001 | Deprecation | Outdated schema (currently not raised) |
| W002 | Deprecation | Outdated syntax/field (currently not raised) |
| W101 | Config | Schema version too low |
| W102 | Config | Schema version too high |
| W103 | Config | Include.cmake creates executables |
| W104 | Config | Include.cmake includes example directories |
| W105 | Config | Version not SemVer-compliant (currently not raised) |
| W109 | Config | C++20 modules used (experimental) |
| W110 | Config | GLOB fallback active |
| W111 | Config | Source.cmake present but without source files |
| W112 | Config | Package names a target that does not exist |
| W113 | Config | Target without source files |
| W114 | Config | PCH enabled but header not found |
| W201 | Tools | Clang-Tidy not found |
| W202 | Tools | Doxygen not found — target `docs` fails when built |
| W301 | Caching | External from cache (offline mode; currently not raised) |
| W302 | Caching | Version differs, offline mode uses the cache |
| W303 | Caching | Incomplete clone in the cache — removed and fetched again |
| W304 | Externals | Archive external not available — targets build without it |
| W305 | Externals | FetchContent sub-build of another generator, platform or toolset — removed |
| W306 | Externals | Fetched external not ready |
| W401 | AppContainer | No include/ directory |
| W402 | AppContainer | parallel on a serial test type |
| W403 | AppContainer | tests.targets without tests/ directory |
| W404 | AppContainer | tests.targets is empty |
| W501 | System | Backup path used |
| W601–W999 | Phase tests | Warnings of the self-tests, see §4.7 |

---

## 6. Usage in Code

```cmake
include("${CMAKECRAFT_DIR}/core/Errors.cmake")

# Raise an error (build aborts)
cmake_fatal("E002" "Solution.json not found: ${_solution_file}")

# Multi-part message: all parts after CODE are joined without separator,
# also parts with a semicolon (since Errors.cmake 1.1.0, CMakeCraft v0.14.1)
cmake_fatal("E012"
    "External '${EXT_NAME}': Multiple source fields specified: ${_found_fields}\n"
    "  Only one source field is allowed.")

# Raise a warning (build continues)
cmake_warn("W201" "ENABLE_CLANG_TIDY=ON but clang-tidy not found for target '${TARGET_NAME}'")

# Assertion (should never occur)
cmake_assert(condition "Internal error: invalid state")
```

---

## 7. See Also

- [Errors.cmake](../module/core/Errors.md) — Error module documentation
- [Debug.cmake](../module/core/Debug.md) — Debug system
- [Solution_Schema.md](Solution_Schema.md) — JSON schema reference

---

## 8. Changelog

| Version | Date | Changes |
|---------|------|---------|
| **1.14.0** | **2026-12-26** | **CMakeCraft v0.21.0: new: E110, E111 and E506 (translations); E108 also for a translation file, E106 also for a library with translations** |
| **1.13.0** | **2026-12-26** | **CMakeCraft v0.20.0: E004 also for the wrong type of arrays, objects and paths, with the place in the file; E001 also for an empty `path` and an empty source in a package** |
| **1.12.0** | **2026-12-26** | **CMakeCraft v0.19.0: E001 (required field missing or empty) and E002 (no Solution.json) have one meaning each. New: E006 (field combination), E007 (mandatory argument), E108 (path does not exist), E109 (`headers_of` without headers). E004 also covers invalid JSON, the format of `schemaVersion` and the type of `documentation`; E012 and E215 mean "not exactly one"** |
| **1.11.0** | **2026-12-26** | **CMakeCraft v0.18.0: W101, W401–W403 and E003 have one meaning each. New: W113 (target without source files), W114 (PCH header), W306 (external not ready), W404 (`tests.targets` empty). E004 covers any invalid value, including `sources.mode` (was warning W101) and library type (was E003); E400 no longer raised (E401); W111 in mode `explicit` too** |
| **1.10.0** | **2026-12-26** | **CMakeCraft v0.17.0: E301–E305 have one meaning each, the same for `tests[]` and app tests; for `tests[]` unknown framework changes E301 → E302, missing source path E303 → E305, `source_from` E302 → E308 (new)** |
| **1.9.0** | **2026-12-18** | **W305 (FetchContent sub-build of another generator removed) and E221 (it cannot be removed) added, CMakeCraft v0.16.2** |
| **1.8.1** | **2026-12-16** | **CMakeCraft v0.16.1: E307 no longer raised (`discover` needs no framework script); description as of v0.16.0, fix and quick reference adjusted** |
| **1.8.0** | **2026-12-16** | **E307 (discover: script of the test framework not found) added, CMakeCraft v0.16.0. E306 stays unused: the completed concepts name it for "no source files"** |
| **1.7.0** | **2026-11-26** | **E107 (Doxyfile not found) and W202 (Doxygen not found) added, CMakeCraft v0.15.0** |
| **1.6.1** | **2026-11-09** | **Aligned with the code: messages of E001, E002, E003, E010, E012, E201, E301–E303, E401, W101, W102, W303, W403 verbatim; E003 with schema `1.0` (`cmake/project/Solution.cmake:50`); further triggers of E003, E302, E303, W101, W401, W402; E203, E304, E305, E400, W111 and the phase test warnings W601–W999 (§4.7) added; E217 hook path in lower case; §6 with three-digit codes. CMakeCraft v0.14.1: E501 and W502 dropped; E503 with the three variants from `system/Handler.cmake`, E504 and E505 raised and with message; messages of E502 and W501; E103, E217, W001, W002, W105 (W106–W108) and W301 marked as currently not raised; §6 with a multi-part message** |
| **1.6.0** | **2026-11-07** | **E105 (compile_options on an INTERFACE library) and E106 (source package cannot be expressed) added, CMakeCraft v0.14.0** |
| 1.5.0 | 2026-10-24 | **E005 added (top-level CMakeLists.txt without project(), CMakeCraft v0.13.0)** |
| 1.4.0 | 2026-10-23 | E004 added (invalid value in the settings block, CMakeCraft v0.12.0) |
| **1.3.0** | **2026-10-09** | **E220, W112 and W304 added (packages and archive externals, CMakeCraft v0.10.0)** |
| 1.2.0 | 2026-08-08 | E219 and W303 (incomplete clone in the cache) added; E218 documented retroactively; W302 description corrected to match the code (until then it described "hook reuse") |
| 1.1.0 | 2025-12-28 | E003 (schema major incompatible), W101/W102 (schema minor warnings) added |
| 1.0.0 | 2025-12-14 | Blueprint v0.5.0 format: numbered TOC, E3xx (tests), E4xx/W4xx (AppContainer), E5xx/W5xx (system externals), W3xx (caching) |
| 0.1.1 | 2025-12-09 | E217 added (PostFetch hook required for cmakeSupport=false) |
| 0.1.0 | 2025-12-03 | Initial (clean start): all codes from v1.4 |
