# Project — Projekt-Pipeline-Module

> **Version:** 1.1.2  
> **Datum:** 2026-12-26  
> **Sprache:** Deutsch  
> **English:** [README.md](../../../../en/guide/module/project/project_README.md)

---

## Quick-Start

**Executable erstellen?**
1. [Executables.md](Executables.md) — Pipeline-Übersicht
2. [ExecutableCollect.md](ExecutableCollect.md) — JSON-Parsing
3. [ExecutableCreate.md](ExecutableCreate.md) — Target-Erstellung

**Library erstellen?**
1. [Libraries.md](Libraries.md) — Pipeline-Übersicht
2. [LibraryCollect.md](LibraryCollect.md) — JSON-Parsing
3. [LibraryCreate.md](LibraryCreate.md) — Target-Erstellung

**App-Container erstellen?** (Phase 8)
1. [Apps.md](Apps.md) — Pipeline-Übersicht
2. [AppCollect.md](AppCollect.md) — JSON-Parsing
3. [AppCreate.md](AppCreate.md) — Target-Erstellung (Core/Runner/Tests)

**Tests definieren?**
1. [Tests.md](Tests.md) — Test-Pipeline
2. [TestCollect.md](TestCollect.md) — JSON-Parsing
3. [TestCreate.md](TestCreate.md) — Test-Target-Erstellung
4. [TestDiscover.md](TestDiscover.md) — Testfälle einzeln bei CTest anmelden (`discover`, Phase 13)
5. [TestDiscoverList.md](TestDiscoverList.md) — Fälle von catch2 und doctest auflisten (beim Start von ctest)

**Paket schnüren?** (Phase 10)
1. [Packages.md](Packages.md) — Block `packages` → Target `package_<name>`
2. [PackageBuild.md](PackageBuild.md) — Build-Zeit-Skript (Ordner, Zip, Prüfsumme)
3. [SourcePackage.md](SourcePackage.md) — Quellpaket einer Bibliothek mit einfachem `CMakeLists.txt` (Phase 11)

**API-Referenz bauen?** (Phase 12)
1. [Documentation.md](Documentation.md) — Block `documentation.doxygen` → Ziel `docs`

**Übersetzungen einbauen?** (Phase 14)
1. [Translations.md](Translations.md) — Liste `<Target>_TRANSLATIONS` → Ressource `:/i18n` (Qt)

---

## Übersicht

Die Project-Module bilden die Hauptpipeline des Build-Systems. Sie verarbeiten die `Solution.json` und erstellen CMake-Targets für Executables, Libraries, Tests und App-Container.

### Pipeline-Architektur

```
Solution.json
     │
     ▼
Solution.cmake          ← Lädt und parst Solution.json
     │
     ├── Externals.cmake      ← External-Dependencies
     │
     ├── Libraries.cmake      ← Library-Pipeline
     │   ├── LibraryCollect   → JSON → Context
     │   └── LibraryCreate    → Context → Target
     │
     ├── Executables.cmake    ← Executable-Pipeline
     │   ├── ExecutableCollect → JSON → Context
     │   └── ExecutableCreate  → Context → Target
     │
     ├── Apps.cmake           ← App-Container-Pipeline (Phase 8)
     │   ├── AppCollect       → JSON → Context
     │   └── AppCreate        → Core/Runner/Tests Targets
     │
     ├── Packages.cmake       ← Package-Pipeline (Phase 10)
     │   ├── SourcePackage    → Quellpaket einer Bibliothek (Phase 11)
     │   └── PackageBuild     → Build-Zeit-Skript (cmake -P)
     │
     ├── Documentation.cmake  ← Ziel docs, Doxygen (Phase 12)
     │
     └── Tests.cmake          ← Test-Pipeline
         ├── TestCollect      → JSON → Context
         ├── TestCreate       → Context → Test Target
         └── TestDiscover     → ein CTest-Test je Testfall (Phase 13; auch aus AppCreate)
             └── TestDiscoverList → catch2/doctest auflisten (läuft unter ctest)
```

---

## Dateien

### Solution & Externals

| Datei | Phase | Beschreibung |
|-------|-------|--------------|
| [Solution.md](Solution.md) | 2 | Solution.json laden und parsen |
| [Externals.md](Externals.md) | 5-6 | External-Integration orchestrieren |

### Executables (Phase 3)

| Datei | Beschreibung |
|-------|--------------|
| [Executables.md](Executables.md) | Executable-Pipeline-Orchestrator |
| [ExecutableCollect.md](ExecutableCollect.md) | JSON-Parsing → Context |
| [ExecutableCreate.md](ExecutableCreate.md) | Context → CMake Target |

### Libraries (Phase 4)

| Datei | Beschreibung |
|-------|--------------|
| [Libraries.md](Libraries.md) | Library-Pipeline-Orchestrator |
| [LibraryCollect.md](LibraryCollect.md) | JSON-Parsing → Context |
| [LibraryCreate.md](LibraryCreate.md) | Context → CMake Target |

### Tests (Phase 7)

| Datei | Beschreibung |
|-------|--------------|
| [Tests.md](Tests.md) | Test-Pipeline-Orchestrator |
| [TestCollect.md](TestCollect.md) | JSON-Parsing → Context |
| [TestCreate.md](TestCreate.md) | Context → Test Target |
| [TestDiscover.md](TestDiscover.md) | `discover`: jeder Testfall ein eigener CTest-Test (Phase 13; auch für App-Tests) |
| [TestDiscoverList.md](TestDiscoverList.md) | Skript unter ctest: Fälle von catch2 und doctest auflisten, je Fall `add_test` mit Eigenschaften |

### Übersetzungen (Phase 14)

| Datei | Beschreibung |
|-------|--------------|
| [Translations.md](Translations.md) | `<Target>_TRANSLATIONS` prüfen und einbauen; aus Library-, Executable-, App- und TestCreate |

### App-Container (Phase 8)

| Datei | Beschreibung |
|-------|--------------|
| [Apps.md](Apps.md) | App-Container-Pipeline-Orchestrator |
| [AppCollect.md](AppCollect.md) | JSON-Parsing → Context |
| [AppCreate.md](AppCreate.md) | Context → Core/Runner/Tests Targets |

### Packages (Phase 10)

| Datei | Beschreibung |
|-------|--------------|
| [Packages.md](Packages.md) | Block `packages` → Target `package_<name>` (Manifest, Versionsdatei) |
| [PackageBuild.md](PackageBuild.md) | Build-Zeit-Skript: Paketordner, Zip-Archiv, SHA256 |
| [SourcePackage.md](SourcePackage.md) | Quellpaket einer Bibliothek: erzeugtes einfaches `CMakeLists.txt`, übertragene lokale Externals, `SHA256SUMS` |

### Documentation (Phase 12)

| Datei | Beschreibung |
|-------|--------------|
| [Documentation.md](Documentation.md) | Block `documentation.doxygen` → Ziel `docs` (Doxyfile des Projekts, nicht Teil von `ALL`) |

---

## Pipeline-Pattern

Alle Pipelines folgen dem gleichen Collect/Create-Pattern:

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

## App-Container vs. Executable

| Aspekt | Executable | App-Container |
|--------|------------|---------------|
| **Targets** | 1 (Executable) | 3+ (Core, Runner, Tests) |
| **Testbarkeit** | Eingeschränkt | Vollständig (Core testbar) |
| **Struktur** | Flach | Hierarchisch (src/, main/, tests/) |
| **Use Case** | Einfache Tools | Komplexe Anwendungen |

---

## Siehe auch

- [../README.md](../README.md) — Modul-Übersicht
- [../core/README.md](../core/core_README.md) — Core-Module
- [../../references/Solution_Schema.md](../../references/Solution_Schema.md) — JSON-Schema
- [../../projects/buildsystem/concepts/AppContainer_Concept.md](../../../konzepte/abgeschlossen/AppContainer_Concept.md) — App-Container-Konzept

---

## Changelog

| Version | Datum | Änderungen |
|---------|-------|------------|
| **1.1.2** | **2026-12-26** | **CMakeCraft v0.21.0: Translations.md in Quick-Start und Dateiliste** |
| **1.1.1** | **2026-12-16** | **CMakeCraft v0.16.1: TestDiscoverList.md in Quick-Start, Pipeline und Dateiliste** |
| **1.1.0** | **2026-12-16** | **CMakeCraft v0.16.0: TestDiscover.md (Feld `discover`, Phase 13) in Quick-Start, Pipeline und Dateiliste; Abschnitt Changelog neu (ältere Stände nur im Git-Verlauf)** |
