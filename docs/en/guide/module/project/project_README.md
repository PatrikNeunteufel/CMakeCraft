# Project — Project Pipeline Modules

> **Version:** 1.1.2  
> **Date:** 2026-12-26  
> **Language:** English  
> **German:** [README.md](../../../../de/guide/module/project/project_README.md)

---

## Quick Start

**Creating an executable?**
1. [Executables.md](Executables.md) — Pipeline overview
2. [ExecutableCollect.md](ExecutableCollect.md) — JSON parsing
3. [ExecutableCreate.md](ExecutableCreate.md) — Target creation

**Creating a library?**
1. [Libraries.md](Libraries.md) — Pipeline overview
2. [LibraryCollect.md](LibraryCollect.md) — JSON parsing
3. [LibraryCreate.md](LibraryCreate.md) — Target creation

**Creating an app container?** (Phase 8)
1. [Apps.md](Apps.md) — Pipeline overview
2. [AppCollect.md](AppCollect.md) — JSON parsing
3. [AppCreate.md](AppCreate.md) — Target creation (Core/Runner/Tests)

**Defining tests?**
1. [Tests.md](Tests.md) — Test pipeline
2. [TestCollect.md](TestCollect.md) — JSON parsing
3. [TestCreate.md](TestCreate.md) — Test target creation
4. [TestDiscover.md](TestDiscover.md) — Register test cases one by one with CTest (`discover`, phase 13)
5. [TestDiscoverList.md](TestDiscoverList.md) — List the cases of catch2 and doctest (when ctest starts)

**Building a package?** (Phase 10)
1. [Packages.md](Packages.md) — Block `packages` → target `package_<name>`
2. [PackageBuild.md](PackageBuild.md) — Build-time script (folder, zip, checksum)
3. [SourcePackage.md](SourcePackage.md) — Source package of a library with a plain `CMakeLists.txt` (Phase 11)

**Building the API reference?** (Phase 12)
1. [Documentation.md](Documentation.md) — Block `documentation.doxygen` → target `docs`

**Build in translations?** (phase 14)
1. [Translations.md](Translations.md) — list `<Target>_TRANSLATIONS` → resource `:/i18n` (Qt)

---

## Overview

The project modules form the main pipeline of the build system. They process `Solution.json` and create CMake targets for executables, libraries, tests and app containers.

### Pipeline Architecture

```
Solution.json
     │
     ▼
Solution.cmake          ← Loads and parses Solution.json
     │
     ├── Externals.cmake      ← External dependencies
     │
     ├── Libraries.cmake      ← Library pipeline
     │   ├── LibraryCollect   → JSON → Context
     │   └── LibraryCreate    → Context → Target
     │
     ├── Executables.cmake    ← Executable pipeline
     │   ├── ExecutableCollect → JSON → Context
     │   └── ExecutableCreate  → Context → Target
     │
     ├── Apps.cmake           ← App container pipeline (Phase 8)
     │   ├── AppCollect       → JSON → Context
     │   └── AppCreate        → Core/Runner/Tests Targets
     │
     ├── Packages.cmake       ← Package pipeline (Phase 10)
     │   ├── SourcePackage    → Source package of a library (Phase 11)
     │   └── PackageBuild     → Build-time script (cmake -P)
     │
     ├── Documentation.cmake  ← Target docs, Doxygen (Phase 12)
     │
     └── Tests.cmake          ← Test pipeline
         ├── TestCollect      → JSON → Context
         ├── TestCreate       → Context → Test Target
         └── TestDiscover     → one CTest test per test case (phase 13; also from AppCreate)
             └── TestDiscoverList → list catch2/doctest (runs under ctest)
```

---

## Files

### Solution & Externals

| File | Phase | Description |
|------|-------|-------------|
| [Solution.md](Solution.md) | 2 | Load and parse Solution.json |
| [Externals.md](Externals.md) | 5-6 | Orchestrate external integration |

### Executables (Phase 3)

| File | Description |
|------|-------------|
| [Executables.md](Executables.md) | Executable pipeline orchestrator |
| [ExecutableCollect.md](ExecutableCollect.md) | JSON parsing → context |
| [ExecutableCreate.md](ExecutableCreate.md) | Context → CMake target |

### Libraries (Phase 4)

| File | Description |
|------|-------------|
| [Libraries.md](Libraries.md) | Library pipeline orchestrator |
| [LibraryCollect.md](LibraryCollect.md) | JSON parsing → context |
| [LibraryCreate.md](LibraryCreate.md) | Context → CMake target |

### Tests (Phase 7)

| File | Description |
|------|-------------|
| [Tests.md](Tests.md) | Test pipeline orchestrator |
| [TestCollect.md](TestCollect.md) | JSON parsing → context |
| [TestCreate.md](TestCreate.md) | Context → test target |
| [TestDiscover.md](TestDiscover.md) | `discover`: every test case its own CTest test (phase 13; also for app tests) |
| [TestDiscoverList.md](TestDiscoverList.md) | Script under ctest: list the cases of catch2 and doctest, `add_test` with properties per case |

### Translations (phase 14)

| File | Description |
|-------|--------------|
| [Translations.md](Translations.md) | Check and build in `<Target>_TRANSLATIONS`; from Library-, Executable-, App- and TestCreate |

### App Containers (Phase 8)

| File | Description |
|------|-------------|
| [Apps.md](Apps.md) | App container pipeline orchestrator |
| [AppCollect.md](AppCollect.md) | JSON parsing → context |
| [AppCreate.md](AppCreate.md) | Context → Core/Runner/Tests targets |

### Packages (Phase 10)

| File | Description |
|------|-------------|
| [Packages.md](Packages.md) | Block `packages` → target `package_<name>` (manifest, version file) |
| [PackageBuild.md](PackageBuild.md) | Build-time script: package folder, zip archive, SHA256 |
| [SourcePackage.md](SourcePackage.md) | Source package of a library: generated plain `CMakeLists.txt`, carried-over local externals, `SHA256SUMS` |

### Documentation (Phase 12)

| File | Description |
|------|-------------|
| [Documentation.md](Documentation.md) | Block `documentation.doxygen` → target `docs` (the project's Doxyfile, not part of `ALL`) |

---

## Pipeline Pattern

All pipelines follow the same Collect/Create pattern:

```
┌─────────────┐     ┌─────────────┐     ┌─────────────┐
│   JSON      │ ──▶ │   Context   │ ──▶ │   Target    │
│ (Solution)  │     │  (Collect)  │     │  (Create)   │
└─────────────┘     └─────────────┘     └─────────────┘
```

| Phase | Orchestrator | Collect | Create |
|-------|--------------|---------|--------|
| 3 | Executables.cmake | ExecutableCollect | ExecutableCreate |
| 4 | Libraries.cmake | LibraryCollect | LibraryCreate |
| 7 | Tests.cmake | TestCollect | TestCreate |
| 8 | Apps.cmake | AppCollect | AppCreate |

---

## App Container vs. Executable

| Aspect | Executable | App container |
|--------|------------|---------------|
| **Targets** | 1 (executable) | 3+ (Core, Runner, Tests) |
| **Testability** | Limited | Complete (Core testable) |
| **Structure** | Flat | Hierarchical (src/, main/, tests/) |
| **Use case** | Simple tools | Complex applications |

---

## See Also

- [../README.md](../README.md) — Module overview
- [../core/README.md](../core/core_README.md) — Core modules
- [../../references/Solution_Schema.md](../../references/Solution_Schema.md) — JSON schema
- [../../projects/buildsystem/concepts/AppContainer_Concept.md](../../../konzepte/abgeschlossen/AppContainer_Concept.md) — App container concept

---

## Changelog

| Version | Date | Changes |
|---------|------|---------|
| **1.1.2** | **2026-12-26** | **CMakeCraft v0.21.0: Translations.md in quick start and file list** |
| **1.1.1** | **2026-12-16** | **CMakeCraft v0.16.1: TestDiscoverList.md in quick start, pipeline and file list** |
| **1.1.0** | **2026-12-16** | **CMakeCraft v0.16.0: TestDiscover.md (field `discover`, phase 13) in quick start, pipeline and file list; Changelog section new (earlier states only in the Git history)** |
