# phase7.cmake — Modul-Dokumentation

> **Version:** 1.4.0  
> **Datum:** 2026-12-26  
> **Typ:** ModuleDoc  
> **Pfad:** `cmake/buildSystemTest/phase7.cmake`  
> **Status:** Stabil  
> **Sprache:** Deutsch  
> **English:** [Phase7_doc.md](../../../../en/guide/module/buildSystemTest/Phase7_doc.md)  

---

## Inhaltsverzeichnis

1. [Übersicht](#1-übersicht)
2. [Tests](#2-tests)
3. [Erfolgs-Flag](#3-erfolgs-flag)
4. [Siehe auch](#4-siehe-auch)
5. [Changelog](#changelog)

---

## 1. Übersicht

**Phase 7** testet die **Test Pipeline** — das Erstellen von Test-Targets und CTest-Integration.

| Aspekt | Beschreibung |
|--------|--------------|
| **Zweck** | Test Pipeline Validation |
| **Debug-ID** | `PHASE7_TEST` |
| **Abhängigkeiten** | Phase 1-6, Tests.cmake |
| **Bedingung** | Läuft vollständig nur wenn `BUILD_TESTS=ON` |

---

## 2. Tests

### 2.1 BUILD_TESTS Option

```cmake
if(BUILD_TESTS)
    # Vollständige Tests
else()
    # Nur JSON-Parsing Tests
endif()
```

### 2.2 Tests Array Parsing

Prüft `tests` Array in Solution.json:

```cmake
string(JSON _tests_json GET "${_solution_json}" "tests")
string(JSON _tests_count LENGTH "${_tests_json}")
```

| Feld | Beschreibung |
|------|--------------|
| `name` | Test-Name |
| `type` | unit, integration, system, etc. |
| `framework` | doctest, googletest, catch2 |

### 2.3 Framework Externals

Prüft, dass Test-Framework-Externals definiert sind:

| Framework | Typ |
|-----------|-----|
| `doctest` | Local |
| `googletest` | Git (Fetched) |
| `catch2` | Git (Fetched) |

### 2.4 Test Targets

Prüft Target-Erstellung (nur wenn `BUILD_TESTS=ON`):

| Target | Framework |
|--------|-----------|
| `BasicLogger_UnitTests` | doctest |
| `AudioEngine_UnitTests` | googletest |
| `Integration_Tests` | catch2 |

### 2.5 CTest Integration

```cmake
if(CMAKE_TESTING_ENABLED)
    # CTest ist aktiviert
endif()
```

Prüft Test-Properties:

| Property | Beschreibung |
|----------|--------------|
| `TIMEOUT` | Test-Timeout in Sekunden |
| `LABELS` | Test-Labels für Filterung |

### 2.6 Test Types

Unterstützte Test-Typen:

| Type | Beschreibung |
|------|--------------|
| `unit` | Unit Tests |
| `integration` | Integration Tests |
| `system` | System Tests |
| `performance` | Performance Tests |
| `smoke` | Smoke Tests |

### 2.7 Framework Targets

Prüft Framework-Library-Targets (wenn `BUILD_TESTS=ON`):

| Target | Framework |
|--------|-----------|
| `doctest` | doctest |
| `gtest_main` | GoogleTest |
| `gmock_main` | GoogleMock |
| `Catch2WithMain` | Catch2 |

### 2.8 Fehlercodes (seit v0.17.0)

Konfiguriert einen kleinen Konsumenten unter `<build>/phase7/`, unabhängig von `BUILD_TESTS`. Zuerst muss eine gültige
Solution gelingen; danach hat jeder Fall genau einen Fehler, und die Ausgabe darf nur dessen Code nennen.

| Fehler | `tests[]` | App-Test |
|--------|-----------|----------|
| Kein Framework | — (Vorgabe `doctest`) | E301 |
| Unbekanntes Framework | E302 | E302 |
| `name` fehlt | — (E001, hier nicht geprüft) | E303 |
| `type` fehlt | — (Vorgabe `unit`) | E304 |
| Source-Pfad fehlt | E305 | E305 |
| Executable aus `source_from` fehlt | E308 | — |

### 2.9 Übrige Codes (seit v0.18.0)

Derselbe Konsument, je Fall mit eigener `Solution.json`. Die Ausgabe darf genau die erwarteten Codes nennen; `W110`
(GLOB-Hinweis) bleibt außer Betracht.

| Code | Fall |
|------|------|
| E003 | `schemaVersion` 2.0 |
| E004 | ungültiger `sources.mode`; ungültiger Library-Typ aus `libraries[].type` und `settings.defaults.library_type` |
| E401 | App ohne `name`, über Apps.cmake und direkt über `_collect_app()` |
| W111 | leere `Source.cmake` im Modus `explicit`, gefolgt von W113 |
| W113 | keine Quelldateien: Library, Executable, `tests[]` und App-Test |
| W114 | PCH-Header fehlt: Library, Executable und App |
| W306 | `git`-External angewendet, ohne dass die Pipeline es verarbeitet hat |
| W401–W404 | kein `include/`; `parallel` bei seriellem Typ; kein `tests/`; leeres `tests.targets` |

### 2.10 E001, E002, E012 und E215 (seit v0.19.0)

Derselbe Konsument. Kein Fall holt etwas aus dem Netz, jeder bricht vorher ab.

| Code | Fall |
|------|------|
| E001 | `schemaVersion`, `solution` oder `contents` fehlt; `path`, `git`, `tag`, `branch` oder `commit` leer |
| E002 | keine Solution.json |
| E004 | kaputtes JSON; `schemaVersion` `1`, `1.0.3`, `1.0-beta`, `abc`; `documentation` bzw. `doxygen` als Text |
| E006 | Paketeintrag ohne oder mit zwei Quellen; `library` mit `contents` |
| E007 | `collect_files()` ohne `DIRECTORY` bzw. `EXTENSIONS` |
| E012, E215 | keine und mehrere Quellen bzw. Versionsangaben |
| E108 | Pfad fehlt: Library, Executable, `from`, `version_file` |
| E109 | `headers_of` nennt eine Library ohne öffentliche Header |

### 2.11 Typen und leere Pfade (seit v0.20.0)

Zuerst der Abgleich: Jede Liste und jedes Objekt, das die Module aus der Solution.json lesen, muss in den Tabellen
`_SOLUTION_TYPES_*` von `Validation.cmake` stehen. Er liest dazu die Modultexte und verlangt mindestens 60 Lesestellen,
damit ein nicht mehr passendes Suchmuster auffällt. Danach derselbe Konsument wie in 2.10:

| Code | Fall |
|------|------|
| E004 | falscher Typ auf jeder Ebene: Block, Eintrag, Feld, `null`; geprüft wird auch die genannte Stelle |
| E001 | leerer `path` bei Library, Executable, Test, App und App-Test; leere Quelle im Paket |
| keiner | `"from": "."` |

---

## 3. Erfolgs-Flag

```cmake
set(PHASE7_TEST_PASSED TRUE CACHE BOOL "Phase 7 Test passed" FORCE)
```

---

## 4. Siehe auch

- [Tests.md](../project/Tests.md)
- [TestCollect.md](../project/TestCollect.md)
- [TestCreate.md](../project/TestCreate.md)
- [Git_Externals_Testing.md](../../references/externals/Git_Externals_Testing.md)
- [Local_Externals_Testing.md](../../references/externals/Local_Externals_Testing.md)

---

## Changelog

| Version | Datum | Änderungen |
|---------|-------|------------|
| **1.4.0** | **2026-12-26** | **CMakeCraft v0.20.0 (`phase7.cmake` 1.4.0): Test 11 (§2.11) prüft Typen und leere Pfade** |
| **1.3.0** | **2026-12-26** | **CMakeCraft v0.19.0 (`phase7.cmake` 1.3.0): Test 10 (§2.10) prüft E001, E002, E004, E006, E007, E012, E108, E109 und E215** |
| **1.2.0** | **2026-12-26** | **CMakeCraft v0.18.0 (`phase7.cmake` 1.2.0): Test 9 (§2.9) prüft E003, E004, E401, W111, W113, W114, W306 und W401–W404** |
| **1.1.0** | **2026-12-26** | **CMakeCraft v0.17.0 (`phase7.cmake` 1.1.0): Test 8 (§2.8) prüft die Codes E301–E305 und E308** |
| **1.0.0** | **2025-12-26** | **Release 1 (aus newCMake übernommen, `2e00db7`)** |
| 0.5.0 | 2025-12-15 | Blueprint v0.5.0 Format |
| 0.1.0 | 2025-12-12 | Initial |
