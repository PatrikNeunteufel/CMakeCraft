# AppCreate.cmake — Dokumentation

> **Version:** 1.0.7  
> **Datum:** 2026-12-26  
> **Typ:** ModuleDoc  
> **Status:** In Entwicklung  
> **Zielgruppe:** Build-System-Entwickler  
> **Modul:** [cmake/project/AppCreate.cmake](../../../../../cmake/project/AppCreate.cmake)  
> **Modul-Version:** 1.2.0  
> **Basiert auf:** ModuleDoc v0.5  
> **Sprache:** Deutsch  
> **English:** [AppCreate.md](../../../../en/guide/module/project/AppCreate.md)

---

## Inhaltsverzeichnis

1. [Übersicht](#1-übersicht)
2. [Abhängigkeiten](#2-abhängigkeiten)
3. [Konzept](#3-konzept)
4. [API-Referenz](#4-api-referenz)
   - 4.1 [_create_app_core()](#41-_create_app_core)
   - 4.2 [_create_app_runner()](#42-_create_app_runner)
   - 4.3 [_create_app_tests()](#43-_create_app_tests)
   - 4.4 [_create_app_test_target()](#44-_create_app_test_target)
5. [Verzeichnisstruktur](#5-verzeichnisstruktur)
6. [PCH-Behandlung](#6-pch-behandlung)
7. [Verwendungsbeispiele](#7-verwendungsbeispiele)
8. [Fehlerbehandlung](#8-fehlerbehandlung)
9. [Best Practices](#9-best-practices)
10. [Siehe auch](#10-siehe-auch)
11. [Changelog](#11-changelog)

---

## 1. Übersicht

Das `AppCreate`-Modul ist verantwortlich für die **Erstellung aller CMake-Targets** eines App-Containers. Es enthält drei Hauptfunktionen, die jeweils einen Teil des App-Containers erstellen.

### Zweck

- Erstellung der Core Library (`{AppName}.Core`)
- Erstellung des Runner Executable (`{AppName}`)
- Erstellung der Test Executables (`{AppName}.*Tests`)

### Generierte Targets

| Funktion | Target | Typ | Beschreibung |
|----------|--------|-----|--------------|
| `_create_app_core()` | `{AppName}.Core` | STATIC Library | Business-Logik |
| `_create_app_runner()` | `{AppName}` | Executable | Entry-Point mit main() |
| `_create_app_tests()` | `{AppName}.UnitTests` | Executable | Unit Tests |
| `_create_app_tests()` | `{AppName}.IntegrationTests` | Executable | Integration Tests |

---

## 2. Abhängigkeiten

| Abhängigkeit | Typ | Beschreibung |
|--------------|-----|--------------|
| CMake 3.19+ | System | JSON-Funktionen, FILE_SET |
| `Context.cmake` | Modul | Context-Daten lesen |
| `Errors.cmake` | Modul | Fehlerbehandlung |
| `Debug.cmake` | Modul | Debug-Ausgabe |
| `OutputDirs.cmake` | Modul | Ausgabeverzeichnisse |
| `Warnings.cmake` | Modul | Warning-Konfiguration |
| `CompilerOptions.cmake` | Modul | Compiler-Einstellungen |
| `Orchestrator.cmake` | Modul | External-Integration |
| `TestDiscover.cmake` | Modul | Testfälle einzeln anmelden (`discover`) |
| `Translations.cmake` | Modul | Übersetzungen einbauen (`<Target>_TRANSLATIONS`) |

---

## 3. Konzept

### 3.1 Target-Hierarchie

```
{AppName}.Core (STATIC Library)
       │
       │ PUBLIC link
       │
       ├──────────────────┬────────────────────┐
       │                  │                    │
       ▼                  ▼                    ▼
{AppName}          {AppName}.UnitTests  {AppName}.IntegrationTests
(Executable)       (Test Executable)    (Test Executable)
```

### 3.2 Dependency-Propagation

| Link-Typ | Von → Zu | Bedeutung |
|----------|----------|-----------|
| PUBLIC | Core.Dependencies → Core | Transitiv zu Runner/Tests |
| PUBLIC | Core.Externals → Core | Transitiv zu Runner/Tests |
| PUBLIC | Core.pch/ Include → Core | Transitiv zu Runner/Tests |
| PRIVATE | Runner.Externals → Runner | Nur für Runner |
| PRIVATE | Integration.Externals → Integration | Nur für Integration Tests |

### 3.3 Warum STATIC Library?

- **Testbarkeit:** Tests können gegen Core linken ohne main()-Konflikt
- **Compilation:** Einmalige Kompilierung, mehrfache Nutzung
- **Isolation:** Core enthält keine Entry-Point-Logik
- **PCH-Sharing:** Runner und Tests können PCH von Core wiederverwenden

---

## 4. API-Referenz

### 4.1 _create_app_core()

```cmake
_create_app_core(CTX)
```

**Beschreibung:**  
Erstellt die `{AppName}.Core` STATIC Library mit allen Business-Logik-Sources.

**Parameter:**

| Parameter | Pflicht | Beschreibung |
|-----------|---------|--------------|
| `CTX` | ✓ | Context-Prefix (z.B. `APP_0`) |

**Erwartete Context-Keys:**

| Key | Verwendung |
|-----|------------|
| `NAME` | Target-Name Basis |
| `PATH` | Basis-Verzeichnis |
| `VERSION` | Target-Version |
| `PCH_ENABLED` | Precompiled Headers aktivieren |
| `PCH_HEADER` | PCH Header-Dateiname |
| `PCH_PATH` | Optionaler Custom-Pfad für PCH |
| `CORE_DEPENDENCIES` | Interne Libraries |
| `CORE_EXTERNALS` | Externe Dependencies |
| `CORE_EXTERNAL_OPTIONS` | Per-External Optionen (JSON) |

**Erwartete Verzeichnisse:**

```
{PATH}/
├── include/    ← PUBLIC Headers (optional, W401 wenn fehlt)
├── src/        ← Implementation (Pflicht, E403 wenn fehlt)
└── pch/        ← Precompiled Header (optional)
```

**Generiertes Target:**
- `{AppName}.Core` — STATIC Library

**Target Properties (gesetzt):**

| Property | Beschreibung |
|----------|--------------|
| `APP_PCH_ENABLED` | Boolean: PCH aktiv |
| `APP_PCH_PATH` | Pfad zum PCH-Header |

**Fehler:**
- `E402` — Pfad existiert nicht
- `E403` — Kein src/ Verzeichnis
- `E404` — Keine Sources in src/
- `E405` — Dependency nicht gefunden
- `E010` — External nicht definiert
- `W401` — Kein include/ Verzeichnis
- `W114` — PCH Header nicht gefunden

---

### 4.2 _create_app_runner()

```cmake
_create_app_runner(CTX)
```

**Beschreibung:**  
Erstellt das `{AppName}` Executable mit dem Entry-Point (main()). Verwendet **kein PCH** — main.cpp ist typisch minimal und profitiert kaum davon.

**Parameter:**

| Parameter | Pflicht | Beschreibung |
|-----------|---------|--------------|
| `CTX` | ✓ | Context-Prefix (z.B. `APP_0`) |

**Erwartete Context-Keys:**

| Key | Verwendung |
|-----|------------|
| `NAME` | Target-Name |
| `PATH` | Basis-Verzeichnis |
| `VERSION` | Target-Version |
| `DISPLAY_NAME` | Anzeigename (macOS Bundle) |
| `RUNNER_TYPE` | CONSOLE oder WINDOW/GUI |
| `RUNNER_EXTERNALS` | Runner-spezifische Externals |
| `RUNNER_EXTERNAL_OPTIONS` | Per-External Optionen (JSON) |

**Erwartete Verzeichnisse:**

```
{PATH}/
└── main/    ← Entry-Point (Pflicht, E406 wenn fehlt)
```

**Generiertes Target:**
- `{AppName}` — Executable (WIN32/MACOSX_BUNDLE für GUI)

**PCH-Verhalten:**
- Erbt `pch/` Include-Directory von Core (PUBLIC)
- Verwendet **kein** `target_precompile_headers()`
- `#include "pch.h"` ist in main.cpp **nicht erforderlich**

**Fehler:**
- `E406` — Kein main/ Verzeichnis
- `E407` — Keine Sources in main/
- `E010` — External nicht definiert

---

### 4.3 _create_app_tests()

```cmake
_create_app_tests(CTX)
```

**Beschreibung:**  
Erstellt Test Executables basierend auf der Tests-Konfiguration im Context.

**Parameter:**

| Parameter | Pflicht | Beschreibung |
|-----------|---------|--------------|
| `CTX` | ✓ | Context-Prefix (z.B. `APP_0`) |

**Erwartete Context-Keys:**

| Key | Verwendung |
|-----|------------|
| `NAME` | App-Name für Target-Prefix |
| `PATH` | Basis-Verzeichnis |
| `TESTS_FRAMEWORK` | Default-Framework für alle Test-Targets (doctest, googletest, catch2) |
| `TESTS_SKIP` | `TRUE` überspringt alle Tests der App |
| `TESTS_TARGETS_COUNT` | Anzahl der Einträge in `tests.targets[]` |
| `TESTS_TARGET_{n}_NAME` | Name → Target `{AppName}.{name}` |
| `TESTS_TARGET_{n}_TYPE` | Test-Typ (nur für die Ausgabe; Defaults setzt AppCollect) |
| `TESTS_TARGET_{n}_SKIP` | `TRUE` überspringt dieses Target |
| `TESTS_TARGET_{n}_PATH` | Quellverzeichnis relativ zum App-Verzeichnis |
| `TESTS_TARGET_{n}_FRAMEWORK` | Framework dieses Targets; leer → `TESTS_FRAMEWORK` |
| `TESTS_TARGET_{n}_TIMEOUT` | CTest Timeout |
| `TESTS_TARGET_{n}_LABELS` | CTest Labels |
| `TESTS_TARGET_{n}_DEPENDENCIES` | Interne Libraries, direkt gelinkt |
| `TESTS_TARGET_{n}_EXTERNALS` | Zusätzliche Externals |
| `TESTS_TARGET_{n}_EXTERNAL_OPTIONS` | Optionen je External aus `EXTERNALS` (JSON) |
| `TESTS_TARGET_{n}_PARALLEL` | Parallele Ausführung erlaubt |
| `TESTS_TARGET_{n}_COMPILE_OPTIONS` | Compiler-Flags nur für dieses Test-Target |
| `TESTS_TARGET_{n}_DISCOVER` | `TRUE`: jeder Testfall ein eigener CTest-Test |

Alle Keys setzt [AppCollect § 5.5/5.6](AppCollect.md).

**Erwartete Verzeichnisse:**

```
{PATH}/
└── tests/
    └── {type}/
        └── {name}/   ← TESTS_TARGET_{n}_PATH (Default: tests/{type}/{name})
```

**Generierte Targets:**
- `{AppName}.{name}` — je Eintrag in `tests.targets[]`, sofern weder `TESTS_SKIP` noch `TESTS_TARGET_{n}_SKIP` gesetzt ist

**Fehler:**
- `E301` — Kein Framework angegeben (weder `tests.framework` noch `targets[].framework`)
- `E302` — Unbekanntes Framework
- `E305` — Pfad des Test-Targets existiert nicht
- `E010` — Framework/External nicht definiert
- `E101` — Dependency des Test-Targets existiert nicht
- `W403` — Tests konfiguriert, aber `tests/` fehlt
- `W113` — Test-Target hat keine Sources und wird übersprungen

---

### 4.4 _create_app_test_target()

```cmake
_create_app_test_target(TARGET_NAME SRC_DIR CORE_TARGET DEPENDENCIES FRAMEWORK TIMEOUT LABELS EXTRA_EXTERNALS EXTERNAL_OPTIONS APP_NAME PARALLEL COMPILE_OPTIONS DISCOVER)
```

**Beschreibung:**  
Interne Hilfsfunktion zur Erstellung eines einzelnen Test-Targets.

**Parameter:**

| Parameter | Beschreibung |
|-----------|--------------|
| `TARGET_NAME` | Name des Test-Targets |
| `SRC_DIR` | Verzeichnis mit Test-Sources |
| `CORE_TARGET` | Core Library zum Linken |
| `DEPENDENCIES` | Interne Libraries, die direkt gelinkt werden (Liste) |
| `FRAMEWORK` | Test-Framework |
| `TIMEOUT` | CTest Timeout in Sekunden |
| `LABELS` | CTest Labels (Liste) |
| `EXTRA_EXTERNALS` | Zusätzliche Externals |
| `EXTERNAL_OPTIONS` | JSON-Objekt mit Optionen je External aus `EXTRA_EXTERNALS`; das Framework-External bekommt immer `{}` |
| `APP_NAME` | App-Name für IDE-Folder |
| `PARALLEL` | `TRUE` erlaubt parallele Ausführung, `FALSE` erzwingt seriell |
| `COMPILE_OPTIONS` | Compiler-Flags nur für dieses Test-Target (Liste, PRIVATE; nach `apply_compiler_options()` gesetzt) |
| `DISCOVER` | `TRUE`: jeder Testfall ein eigener CTest-Test; `TIMEOUT`, Labels und `PARALLEL` gelten je Fall |

**CTest-Registrierung:** Die Labels sind der App-Name, gefolgt von `LABELS`. Ohne `DISCOVER` meldet die Funktion
einen CTest-Test `TARGET_NAME` mit `TIMEOUT`, Labels und bei `PARALLEL` = `FALSE` `RUN_SERIAL` an; mit `DISCOVER`
ruft sie `_craft_discover_tests(TARGET_NAME FRAMEWORK TIMEOUT <Labels> PARALLEL)` aus
[TestDiscover.cmake](TestDiscover.md) auf (`cmake/project/AppCreate.cmake:841-872`).

---

## 5. Verzeichnisstruktur

### 5.1 Vollständige App-Struktur

```
projects/apps/{AppName}/
├── include/                 ← PUBLIC Headers (Core)
│   └── Application.hpp
├── src/                     ← Implementation (Core)
│   └── Application.cpp
├── main/                    ← Entry Point (Runner)
│   └── main.cpp
├── pch/                     ← Precompiled Headers (optional)
│   └── pch.h
└── tests/                   ← Tests
    ├── unit/
    │   └── Application_Tests.cpp
    └── integration/
        └── Application_Integration_Tests.cpp
```

### 5.2 Include-Verzeichnisse

| Verzeichnis | Visibility | Zweck |
|-------------|------------|-------|
| `include/` | PUBLIC | Öffentliche Header für Runner/Tests |
| `pch/` | PUBLIC | PCH-Header für Runner/Tests |
| `src/` | PRIVATE | Nur wenn private Headers existieren |

### 5.3 Minimale App-Struktur

```
projects/apps/{AppName}/
├── src/
│   └── Logic.cpp
└── main/
    └── main.cpp
```

---

## 6. PCH-Behandlung

### 6.1 Aktivierung

PCH wird in Solution.json aktiviert:

```json
"apps": [{
    "name": "MyApp",
    "pch": {
        "enabled": true,
        "header": "pch.h"    // Optional, Default: "pch.h"
    }
}]
```

### 6.2 Suchpfad-Priorität

| Priorität | Pfad | Beispiel |
|-----------|------|----------|
| 1 | `{PATH}/pch/{header}` | `projects/apps/MyApp/pch/pch.h` |
| 2 | `{PATH}/src/{header}` | `projects/apps/MyApp/src/pch.h` |
| 3 | `{PATH}/{header}` | `projects/apps/MyApp/pch.h` |

### 6.3 PCH nur für Core

**Wichtige Vereinfachung:** PCH wird **nur für Core** aktiviert, nicht für Runner oder Tests.

```
Core Target:
  ├── target_include_directories(PUBLIC ${pch_dir})   ← pch/ ist sichtbar
  └── target_precompile_headers(PRIVATE ${pch_path})  ← Kompiliert PCH

Runner:
  ├── Erbt pch/ include dir via PUBLIC link           ← Könnte pch.h finden
  └── KEIN target_precompile_headers()                ← Verwendet PCH nicht

Tests:
  ├── Erbt pch/ include dir via PUBLIC link           ← Könnte pch.h finden
  └── KEIN target_precompile_headers()                ← Verwendet PCH nicht
```

### 6.4 Warum kein PCH für Runner/Tests?

| Aspekt | Begründung |
|--------|------------|
| **Core wird nicht neu kompiliert** | Runner/Tests linken nur gegen die fertige `.lib` |
| **main.cpp ist minimal** | Typisch 20-30 Zeilen, PCH-Gewinn vernachlässigbar |
| **Tests haben Framework-Includes** | doctest/googletest dominieren die Kompilierzeit |
| **Einfachere Templates** | Kein `#include "pch.h"` in main.cpp und Tests nötig |
| **Weniger Fehlerquellen** | Kein "PCH not found" bei deaktiviertem PCH |

### 6.5 Warum pch/ trotzdem PUBLIC?

Das `pch/` Verzeichnis ist als **PUBLIC Include** konfiguriert, damit:
- `src/*.cpp` mit `#include "pch.h"` funktioniert
- Bei Bedarf Runner/Tests manuell `#include "pch.h"` nutzen könnten

### 6.6 Warum manuelles #include in Core nötig?

MSVC erfordert `#include "pch.h"` als erste Zeile in jeder `.cpp` die PCH nutzt. GCC/Clang können PCH via `-include` injizieren, aber für **Cross-Platform-Kompatibilität** ist das explizite Include erforderlich.

**Bei deaktiviertem PCH:** `#include "pch.h"` muss nur aus `src/*.cpp` entfernt werden (nicht aus main.cpp oder Tests, da diese es ohnehin nicht verwenden).

---

## 7. Verwendungsbeispiele

### 7.1 Core Library verwenden

```cpp
// main/main.cpp (kein PCH erforderlich)
#include "Application.hpp" // Aus include/ der Core Library

int main(int argc, char* argv[]) {
    MyApp::Application app;
    return app.run(argc, argv);
}
```

### 7.2 Unit Test schreiben

```cpp
// tests/unit/Application_Tests.cpp (kein PCH erforderlich)
#include <doctest/doctest.h>
#include "Application.hpp"        // Aus include/ der Core Library

TEST_CASE("Application functionality") {
    MyApp::Application app;
    CHECK(app.initialize() == true);
}
```

### 7.3 CTest ausführen

```bash
# Alle App-Tests
ctest -L AudioPlayer

# Nur Unit Tests
ctest -R "UnitTests"

# Mit Timeout-Override
ctest --timeout 60
```

---

## 8. Fehlerbehandlung

### 8.1 Core-Fehler (E4xx)

| Code | Funktion | Bedingung |
|------|----------|-----------|
| `E402` | `_create_app_core` | Pfad existiert nicht |
| `E403` | `_create_app_core` | Kein src/ Verzeichnis |
| `E404` | `_create_app_core` | Keine Sources in src/ |
| `E405` | `_create_app_core` | Dependency nicht gefunden |
| `E406` | `_create_app_runner` | Kein main/ Verzeichnis |
| `E407` | `_create_app_runner` | Keine Sources in main/ |

### 8.2 Allgemeine Fehler

| Code | Bedingung |
|------|-----------|
| `E010` | External oder Test-Framework nicht in externals-Block definiert |
| `E101` | Dependency eines Test-Targets existiert nicht |
| `E301` | Kein Test-Framework angegeben (weder `tests.framework` noch `targets[].framework`) |
| `E302` | Unbekanntes Test-Framework (gültig: `doctest`, `googletest`, `catch2`) |
| `E305` | Pfad des Test-Targets existiert nicht |

### 8.3 Warnungen

| Code | Funktion | Bedingung |
|------|----------|-----------|
| `W113` | `_create_app_test_target` | Test-Target ohne Sources |
| `W114` | `_create_app_core` | PCH Header nicht gefunden |
| `W401` | `_create_app_core` | Kein include/ Verzeichnis |
| `W403` | `_create_app_tests` | Tests konfiguriert, aber kein tests/ Verzeichnis |

---

## 9. Best Practices

### 9.1 Do's

| Empfehlung | Begründung |
|------------|------------|
| Headers in include/, Implementation in src/ | Klare Trennung |
| main.cpp minimal halten | Logik gehört in Core |
| PCH für Standard-Includes | Reduziert Build-Zeit |
| Framework in externals definieren | Zentrale Verwaltung |
| Labels für Tests setzen | Einfaches Filtern |

### 9.2 Don'ts

| Vermeiden | Grund |
|-----------|-------|
| Business-Logik in main/ | Nicht testbar |
| Tests ohne Framework-External | E010 Fehler |
| Große main.cpp | Verletzt App-Container-Prinzip |
| PCH in Core ohne #include | MSVC-Fehler in src/*.cpp |

### 9.3 Beispiel: Gute vs. Schlechte Struktur

**Gut:**
```cpp
// main/main.cpp (minimal, kein PCH nötig)
#include "Application.hpp"
int main() { return MyApp::run(); }

// src/Application.cpp (testbar, mit PCH)
#include "pch.h"
#include "Application.hpp"
namespace MyApp {
    int run() { /* Business Logic */ }
}
```

**Schlecht:**
```cpp
// main/main.cpp (zu viel Logik)
int main() {
    // 500 Zeilen Business-Logik...
}
```

---

## 10. Siehe auch

- [Apps.cmake](Apps.md) — Orchestrator
- [AppCollect.cmake](AppCollect.md) — JSON-Parsing
- [ExecutableCreate.cmake](ExecutableCreate.md) — Ähnliches Pattern
- [TestCreate.cmake](TestCreate.md) — Test-Pattern
- [AppContainer_Concept.md](../../../konzepte/abgeschlossen/AppContainer_Concept.md) — Konzept
- [ErrorCodes.md](../../references/ErrorCodes.md) — E4xx, W4xx Codes

---

## 11. Changelog

| Version | Datum | Änderungen |
|---------|-------|------------|
| **1.0.7** | **2026-12-26** | **CMakeCraft v0.21.0: Übersetzungen von Core, Runner und App-Tests ([Translations.md](Translations.md))** |
| **1.0.6** | **2026-12-26** | **CMakeCraft v0.18.0: W114 für den PCH-Header (vorher W402), W113 für den Test ohne Sources (vorher W403) — § 4.1, § 4.3, § 8.3** |
| **1.0.5** | **2026-12-16** | **E307 aus § 4.3 und § 8.2 entfernt: seit CMakeCraft v0.16.1 nicht mehr ausgelöst (kein Skript eines Frameworks nötig)** |
| **1.0.4** | **2026-12-16** | **_create_app_test_target(): neuer Parameter DISCOVER — mit `tests.targets[].discover` wird jeder Testfall ein eigener CTest-Test (`_craft_discover_tests()`, TestDiscover.cmake); Key TESTS_TARGET_{n}_DISCOVER (§ 4.3), E307 (§ 4.3, § 8.2) (CMakeCraft v0.16.0)** |
| **1.0.3** | **2026-11-09** | **An den Code angeglichen: § 8.2 E301 = kein Framework, E302 = unbekanntes Framework (wie § 4.3); E101 und E305 ergänzt** |
| **1.0.2** | **2026-10-09** | **_create_app_test_target(): neuer Parameter COMPILE_OPTIONS — `tests.targets[].compile_options` wird als PRIVATE Compiler-Flags ans Test-Target gesetzt (CMakeCraft v0.11.0)** |
| **1.0.1** | **2026-10-05** | **_create_app_test_target(): neuer Parameter EXTERNAL_OPTIONS — `tests.targets[].external_options` wird je External angewandt statt fest `{}`. Signatur in § 4.4 berichtigt (DEPENDENCIES, PARALLEL fehlten). § 4.3 auf tests.targets[]-Stand gebracht (altes tests.unit/tests.integration-Schema entfernt, Fehlerliste ergänzt)** |
| 1.0.0 | 2025-12-26 | Release 1 (aus newCMake übernommen, `2e00db7`) |
| 0.7.0 | 2025-12-20 | CORE_EXTERNAL_OPTIONS und RUNNER_EXTERNAL_OPTIONS: apply_external_to_target() mit Optionen |
| 0.5.4 | 2025-12-18 | PCH vereinfacht: Nur für Core, nicht für Runner/Tests (kein REUSE_FROM mehr) |
| 0.5.3 | 2025-12-18 | PCH-Include-Directory als PUBLIC hinzugefügt, APP_PCH_* Target Properties |
| 0.5.2 | 2025-12-18 | PCH 3-tier search, implicit activation |
| 0.5.1 | 2025-12-17 | collect_sources() Integration, SourceCollect.cmake Dependency |
| 0.5.0 | 2025-12-17 | Initial: Phase 8 App-Container Target-Erstellung |
