# Modules — CMake Module Documentation

> **Version:** 1.0.5  
> **Date:** 2026-12-26  
> **Language:** English  
> **German:** [README.md](../../../de/guide/module/README.md)

---

## Quick Start

**Want to understand the build system?** All CMake modules are documented here.

Start with:
1. [core/](core/core_README.md) — core modules (Errors, Context, Debug)
2. [project/](project/project_README.md) — project pipeline (Executables, Libraries, Tests)

**Managing externals?**
1. [externals/](externals/README.md) — external management system

---

## Overview

The module documentation describes all CMake modules of the build system. Each module has a standardized documentation following the [ModuleDoc Blueprint](../../autorenwerk/blueprints/ModuleDoc.md).

### Module Categories

| Category | Description | Modules |
|----------|-------------|---------|
| **Core** | Basic functions | 10 modules |
| **Project** | Project creation | 20 modules |
| **Externals** | Dependency management | 9 modules + hooks, includes, system packages |

---

## Files

| File | Description |
|------|-------------|
| [CMakeLists.md](CMakeLists.md) | Entry point `CMakeCraft.cmake` and thin `CMakeLists.txt` |
| [CMakeCraftPackage.md](CMakeCraftPackage.md) | Standalone file in the repo root: fetch and deploy prebuilt packages |

---

## Subfolders

| Folder | Description |
|--------|-------------|
| [buildSystemTest/](buildSystemTest/buildSystemTest_README.md) | Phase test documentation (phase 1–14) |
| [core/](core/core_README.md) | Core modules (Errors, Debug, Context, etc.) |
| [externals/](externals/README.md) | External management system |
| [project/](project/project_README.md) | Project pipeline (Executables, Libraries, Apps, Tests) |

---

## Module Overview

### Core Modules (Phase 1)

```
core/
├── Errors.cmake        → Centralized error messages
├── Debug.cmake         → Debug output system
├── Context.cmake       → Global build context
├── Json.cmake          → JSON parsing
├── Validation.cmake    → Schema validation
├── OutputDirs.cmake    → Output directories
├── Warnings.cmake      → Compiler warnings
├── CompilerOptions.cmake → Compiler options
├── Configurations.cmake → Testing configuration
└── SourceCollect.cmake → Source collection
```

### Project Modules (Phase 2–4, 7, 8, 10, 11)

```
project/
├── Solution.cmake           → Project initialization
├── Executables.cmake        → Executable pipeline
├── ExecutableCollect.cmake  → Executable discovery
├── ExecutableCreate.cmake   → Executable creation
├── Libraries.cmake          → Library pipeline
├── LibraryCollect.cmake     → Library discovery
├── LibraryCreate.cmake      → Library creation
├── Tests.cmake              → Test pipeline
├── TestCollect.cmake        → Test discovery
├── TestCreate.cmake         → Test creation
├── TestDiscover.cmake       → Test cases one by one in CTest (phase 13)
├── TestDiscoverList.cmake   → List the cases of catch2/doctest (under ctest)
├── Translations.cmake       → Translations (*.ts) of a target (phase 14)
├── Apps.cmake               → App container pipeline (phase 8)
├── AppCollect.cmake         → App discovery
├── AppCreate.cmake          → App creation (Core/Runner/Tests)
├── Externals.cmake          → Externals integration
├── Packages.cmake           → Package pipeline (phase 10)
├── SourcePackage.cmake      → Source package of a library (phase 11)
├── Documentation.cmake      → Target docs, Doxygen (phase 12)
└── PackageBuild.cmake       → Build-time script of the package targets
```

### Externals Modules (Phase 5, 6, 9, 10)

```
externals/
├── Orchestrator.cmake       → Main orchestration
├── core/Fetch.cmake         → Git fetch
├── fetched/Handler.cmake    → Fetched library handler
├── archive/Handler.cmake    → Archive external handler (prebuilt packages)
├── local/Attach.cmake       → Local library attach
├── system/Handler.cmake     → System external handler (find_package)
├── system/PathResolver.cmake → Search paths of system externals
├── system/packages/         → Package hooks (Qt6, Boost)
├── registry/Targets.cmake   → Target registry
├── hooks/HookLoader.cmake   → Hook system
└── includes/                → Library include files
```

---

## See Also

- [../blueprints/ModuleDoc.md](../../autorenwerk/blueprints/ModuleDoc.md) — ModuleDoc Blueprint
- [../references/ErrorCodes.md](../references/ErrorCodes.md) — error codes

---

## Changelog

| Version | Date | Changes |
|---------|------|---------|
| **1.0.5** | **2026-12-26** | **CMakeCraft v0.21.0: project 21 modules (`Translations.cmake`), phase tests 1–14** |
| **1.0.4** | **2026-12-16** | **CMakeCraft v0.16.1: project 20 modules (`TestDiscoverList.cmake`)** |
| **1.0.3** | **2026-12-16** | **CMakeCraft v0.16.0: project 19 modules (`TestDiscover.cmake`), phase tests 1–13; `Documentation.cmake` added to the tree of the project modules; header set to the latest entry (had stayed at 1.0.1 since 1.0.2)** |
| **1.0.2** | **2026-11-26** | **CMakeCraft v0.15.0: project 18 modules (`Documentation.cmake`), phase tests 1–12** |
| **1.0.1** | **2026-11-09** | **Aligned with the code: phase tests 1–11; module counts (core 10 with `Configurations.cmake`, project 17); phases of the module groups; externals tree with `local/` and `system/`** |
| 1.0.0 | 2025-12-26 | Release 1 (carried over from newCMake, `2e00db7`) |
