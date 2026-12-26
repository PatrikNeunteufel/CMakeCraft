# Module — CMake-Modul-Dokumentation

> **Version:** 1.0.5  
> **Datum:** 2026-12-26  
> **Sprache:** Deutsch  
> **English:** [README.md](../../../en/guide/module/README.md)

---

## Quick-Start

**Das Build-System verstehen?** Hier sind alle CMake-Module dokumentiert.

Starte mit:
1. [core/](core/core_README.md) — Kern-Module (Errors, Context, Debug)
2. [project/](project/project_README.md) — Projekt-Pipeline (Executables, Libraries, Tests)

**Externes verwalten?**
1. [externals/](externals/README.md) — External-Management-System

---

## Übersicht

Die Modul-Dokumentation beschreibt alle CMake-Module des Build-Systems. Jedes Modul hat eine standardisierte Dokumentation nach dem [ModuleDoc Blueprint](../../autorenwerk/blueprints/ModuleDoc.md).

### Modul-Kategorien

| Kategorie | Beschreibung | Module |
|-----------|--------------|--------|
| **Core** | Grundlegende Funktionen | 10 Module |
| **Project** | Projekt-Erstellung | 20 Module |
| **Externals** | Dependency-Management | 9 Module + Hooks, Includes, Systempakete |

---

## Dateien

| Datei | Beschreibung |
|-------|--------------|
| [CMakeLists.md](CMakeLists.md) | Einstieg `CMakeCraft.cmake` und Dünnfassung `CMakeLists.txt` |
| [CMakeCraftPackage.md](CMakeCraftPackage.md) | Eigenständige Datei im Repo-Root: vorgebaute Pakete beziehen und ausliefern |

---

## Unterordner

| Ordner | Beschreibung |
|--------|--------------|
| [buildSystemTest/](buildSystemTest/buildSystemTest_README.md) | Phasen-Testdokumentation (Phase 1–14) |
| [core/](core/core_README.md) | Kern-Module (Errors, Debug, Context, etc.) |
| [externals/](externals/README.md) | External-Management-System |
| [project/](project/project_README.md) | Projekt-Pipeline (Executables, Libraries, Apps, Tests) |

---

## Modul-Übersicht

### Core-Module (Phase 1)

```
core/
├── Errors.cmake        → Zentralisierte Fehlermeldungen
├── Debug.cmake         → Debug-Output-System
├── Context.cmake       → Globaler Build-Context
├── Json.cmake          → JSON-Parsing
├── Validation.cmake    → Schema-Validierung
├── OutputDirs.cmake    → Output-Verzeichnisse
├── Warnings.cmake      → Compiler-Warnungen
├── CompilerOptions.cmake → Compiler-Optionen
├── Configurations.cmake → Konfiguration Testing
└── SourceCollect.cmake → Source-Sammlung
```

### Project-Module (Phase 2–4, 7, 8, 10, 11)

```
project/
├── Solution.cmake           → Projekt-Initialisierung
├── Executables.cmake        → Executable-Pipeline
├── ExecutableCollect.cmake  → Executable-Discovery
├── ExecutableCreate.cmake   → Executable-Erstellung
├── Libraries.cmake          → Library-Pipeline
├── LibraryCollect.cmake     → Library-Discovery
├── LibraryCreate.cmake      → Library-Erstellung
├── Tests.cmake              → Test-Pipeline
├── TestCollect.cmake        → Test-Discovery
├── TestCreate.cmake         → Test-Erstellung
├── TestDiscover.cmake       → Testfälle einzeln bei CTest (Phase 13)
├── TestDiscoverList.cmake   → Fälle von catch2/doctest auflisten (unter ctest)
├── Translations.cmake       → Übersetzungen (*.ts) eines Targets (Phase 14)
├── Apps.cmake               → App-Container-Pipeline (Phase 8)
├── AppCollect.cmake         → App-Discovery
├── AppCreate.cmake          → App-Erstellung (Core/Runner/Tests)
├── Externals.cmake          → Externals-Integration
├── Packages.cmake           → Package-Pipeline (Phase 10)
├── SourcePackage.cmake      → Quellpaket einer Bibliothek (Phase 11)
├── Documentation.cmake      → Ziel docs, Doxygen (Phase 12)
└── PackageBuild.cmake       → Build-Zeit-Skript der Package-Targets
```

### Externals-Module (Phase 5, 6, 9, 10)

```
externals/
├── Orchestrator.cmake       → Haupt-Orchestrierung
├── core/Fetch.cmake         → Git-Fetch
├── fetched/Handler.cmake    → Fetched-Library-Handler
├── archive/Handler.cmake    → Archive-External-Handler (vorgebaute Pakete)
├── local/Attach.cmake       → Local-Library-Attach
├── system/Handler.cmake     → System-External-Handler (find_package)
├── system/PathResolver.cmake → Suchpfade der System-Externals
├── system/packages/         → Paket-Hooks (Qt6, Boost)
├── registry/Targets.cmake   → Target-Registry
├── hooks/HookLoader.cmake   → Hook-System
└── includes/                → Library-Include-Files
```

---

## Siehe auch

- [../blueprints/ModuleDoc.md](../../autorenwerk/blueprints/ModuleDoc.md) — ModuleDoc Blueprint
- [../references/ErrorCodes.md](../references/ErrorCodes.md) — Fehlercodes

---

## Changelog

| Version | Datum | Änderungen |
|---------|-------|------------|
| **1.0.5** | **2026-12-26** | **CMakeCraft v0.21.0: Project 21 Module (`Translations.cmake`), Phasentests 1–14** |
| **1.0.4** | **2026-12-16** | **CMakeCraft v0.16.1: Project 20 Module (`TestDiscoverList.cmake`)** |
| **1.0.3** | **2026-12-16** | **CMakeCraft v0.16.0: Project 19 Module (`TestDiscover.cmake`), Phasentests 1–13; `Documentation.cmake` im Baum der Project-Module nachgetragen; Kopf auf den jüngsten Eintrag (stand seit 1.0.2 noch auf 1.0.1)** |
| **1.0.2** | **2026-11-26** | **CMakeCraft v0.15.0: Project 18 Module (`Documentation.cmake`), Phasentests 1–12** |
| **1.0.1** | **2026-11-09** | **An den Code angeglichen: Phasentests 1–11; Modulzahlen (Core 10 mit `Configurations.cmake`, Project 17); Phasen der Modulgruppen; Externals-Baum mit `local/` und `system/`** |
| 1.0.0 | 2025-12-26 | Release 1 (aus newCMake übernommen, `2e00db7`) |
