# TestCreate.cmake — Modul-Dokumentation

> **Version:** 1.1.6  
> **Datum:** 2026-12-26  
> **Typ:** ModuleDoc  
> **Status:** In Entwicklung (Pre-Release)  
> **Basiert auf:** ModuleDoc v0.5, master_concept v0.5, guidelines v0.5  
> **Zielgruppe:** Build-System-Entwickler  
> **Sprache:** Deutsch  
> **English:** [TestCreate.md](../../../../en/guide/module/project/TestCreate.md)  
> **Modul:** [`cmake/project/TestCreate.cmake`](../../../../../cmake/project/TestCreate.cmake)  
> **Modul-Version:** 1.2.0

---

## Inhaltsverzeichnis

1. [Übersicht](#1-übersicht)
2. [Abhängigkeiten](#2-abhängigkeiten)
3. [API-Referenz](#3-api-referenz)
4. [Verarbeitung](#4-verarbeitung)
5. [Framework-Integration](#5-framework-integration)
6. [CTest-Registrierung](#6-ctest-registrierung)
7. [Fehlerbehandlung](#7-fehlerbehandlung)
8. [Siehe auch](#8-siehe-auch)
9. [Changelog](#changelog)

---

## 1. Übersicht

Das `TestCreate.cmake` Modul **erstellt Test-Targets** aus einem vorbereiteten Context. Es behandelt Framework-Integration, CTest-Registrierung und Dependencies.

### Kernidee

Analog zu ExecutableCreate — aber mit Test-spezifischer Logik (Framework, CTest).

### Verantwortlichkeiten

| Bereich | Beschreibung |
|---------|--------------|
| Target-Erstellung | add_executable() für Test |
| Framework | doctest, catch2, googletest Integration |
| CTest | add_test(), Labels, Timeout; mit `discover` ein CTest-Test je Testfall |
| Dependencies | Libraries, Externals |

---

## 2. Abhängigkeiten

| Modul | Version | Verwendung |
|-------|---------|------------|
| Context.cmake | 1.0.0 | `ctx_get` |
| Errors.cmake | 1.1.8 | `cmake_fatal`, `cmake_warn` |
| Debug.cmake | 1.0.0 | `dbg` |
| Warnings.cmake | 1.0.0 | `apply_warnings` |
| CompilerOptions.cmake | 1.3.0 | `apply_compiler_options` |
| OutputDirs.cmake | 1.0.0 | `setup_output_dirs` |
| SourceCollect.cmake | 1.1.0 | `collect_sources` |
| Translations.cmake | 1.0.0 | `_craft_apply_translations` |
| Orchestrator.cmake | 1.0.1 | `apply_external_to_target` |
| TestDiscover.cmake | 1.1.1 | `_craft_discover_tests` (bei `discover`) |

---

## 3. API-Referenz

### 3.1 _create_test_target()

Erstellt ein CMake-Test-Target aus dem Context.

```cmake
_create_test_target(<CTX>)
```

**Parameter:**

| Parameter | Typ | Pflicht | Beschreibung |
|-----------|-----|---------|--------------|
| `CTX` | String | ✓ | Context-Prefix (z.B. `TEST_0`) |

**Erwartete Context-Keys:**

| Key | Verwendung |
|-----|------------|
| NAME | Test-Name |
| DISPLAY_NAME | Anzeigename in der IDE |
| PATH | Source-Verzeichnis |
| TYPE | Test-Typ, wird zur Definition `TEST_TYPE_<TYPE>` |
| FRAMEWORK | doctest, catch2, googletest |
| SOURCE_FROM | Executable, dessen Sources der Test übernimmt |
| EXCLUDE_SOURCES | Auszuschließende Sources (mit SOURCE_FROM) |
| DEPENDENCIES | Interne Libraries, auch das zu testende Target |
| EXTERNALS | Externe Dependencies |
| EXTERNAL_OPTIONS | Optionen je External (JSON) |
| DEFINES | Präprozessor-Definitionen |
| COMPILE_OPTIONS | Zusätzliche Compiler-Schalter |
| SKIP | `TRUE`: kein Target anlegen |
| TIMEOUT | CTest Timeout |
| LABELS | CTest Labels |
| PARALLEL | Parallel-Flag |
| DISCOVER | `TRUE`: jeder Testfall ein eigener CTest-Test (§6.4) |

`TARGET` legt TestCollect.cmake zwar im Context ab, das Modul liest es aber nicht: Das Feld `target` linkt nichts. Das zu
testende Target gehört in `dependencies`.

### 3.2 _check_platform_filter()

Prüft, ob die aktuelle Plattform in der Liste steht. Eine leere Liste gilt für alle Plattformen.
[Tests.cmake](Tests.md) ruft die Funktion vor `_create_test_target()` auf.

```cmake
_check_platform_filter(<PLATFORMS> <OUT_VAR>)
```

| Parameter | Typ | Pflicht | Beschreibung |
|-----------|-----|---------|--------------|
| `PLATFORMS` | Liste | ✓ | `windows`, `linux`, `macos`; darf leer sein |
| `OUT_VAR` | String | ✓ | Ergebnisvariable: `TRUE` oder `FALSE` |

---

## 4. Verarbeitung

### 4.1 Ablauf

```
_create_test_target(CTX)
    │
    ├── 1. Context-Daten lesen
    │
    ├── 2. SKIP: Ende ohne Target
    │
    ├── 3. Sources sammeln
    │   ├── SOURCE_FROM: Sources der Executable ohne EXCLUDE_SOURCES (E308)
    │   └── eigenes Source-Verzeichnis (E305, wenn es fehlt und SOURCE_FROM leer ist)
    │
    ├── 4. Test-Executable erstellen
    │   └── add_executable(${name} ${sources})
    │
    ├── 5. Framework prüfen (E302) und den Externals voranstellen, falls es dort fehlt
    │
    ├── 6. Dependencies linken (E101)
    │   └── target_link_libraries(name PRIVATE dependency)
    │
    ├── 7. Externals anwenden, auch das Framework (E010)
    │   └── apply_external_to_target(name, external, options)
    │
    ├── 8. Definitionen, Compiler-Schalter und Standard-Module anwenden
    │   ├── DEFINES, TEST_TYPE_<TYPE>, COMPILE_OPTIONS
    │   ├── apply_warnings()
    │   ├── apply_compiler_options()
    │   └── setup_output_dirs()
    │
    └── 9. CTest registrieren
        ├── discover: _craft_discover_tests(name framework timeout labels parallel)
        └── sonst:
            ├── add_test(NAME name COMMAND name)
            ├── set_tests_properties(TIMEOUT)
            ├── set_tests_properties(LABELS)
            └── set_tests_properties(RUN_SERIAL) wenn !parallel
```

---

## 5. Framework-Integration

### 5.1 doctest (Default)

```json
{
    "name": "MyTests",
    "framework": "doctest"
}
```

Das Framework muss im `externals`-Block der Solution definiert sein (sonst E010). In `externals` des Tests darf es fehlen,
das Modul ergänzt es. Das gilt für alle drei Frameworks.

### 5.2 Catch2

```json
{
    "framework": "catch2"
}
```

### 5.3 Google Test

```json
{
    "framework": "googletest"
}
```

---

## 6. CTest-Registrierung

### 6.1 Basis-Registrierung

```cmake
add_test(
    NAME ${_name}
    COMMAND ${_name}
    WORKING_DIRECTORY ${CMAKE_BINARY_DIR}
)
```

### 6.2 Properties

```cmake
set_tests_properties(${_name} PROPERTIES
    TIMEOUT ${_timeout}
    LABELS "${_labels}"
)

# Wenn nicht parallel
if(NOT _parallel)
    set_tests_properties(${_name} PROPERTIES
        RUN_SERIAL TRUE
    )
endif()
```

### 6.3 Tests ausführen

```bash
ctest --test-dir build              # Alle Tests
ctest -L unit                        # Nur Unit-Tests
ctest -R "Core"                      # Nach Name filtern
ctest --output-on-failure           # Output bei Fehlern
```

### 6.4 Testfälle einzeln (discover)

Ist `DISCOVER` gesetzt, ruft das Modul statt `add_test()` und `set_tests_properties()`
`_craft_discover_tests(name framework timeout labels parallel)` aus [TestDiscover.cmake](TestDiscover.md) auf
(`cmake/project/TestCreate.cmake:342-344`). Jeder Testfall wird ein CTest-Test `<name>: <Fall>`, gelistet beim
Start von ctest; `TIMEOUT`, `LABELS` und `RUN_SERIAL` gelten je Fall. catch2 und doctest listet
CMakeCraft selbst auf ([TestDiscoverList.cmake](TestDiscoverList.md)); das External braucht kein Skript des
Frameworks (seit v0.16.1).

---

## 7. Fehlerbehandlung

### 7.1 Fatal Errors

| Code | Bedingung | Lösung |
|------|-----------|--------|
| E010 | External nicht im `externals`-Block definiert, auch das Framework | External hinzufügen |
| E101 | Dependency existiert nicht | Name und Target-Reihenfolge prüfen |
| E302 | Unbekanntes Framework | `doctest`, `googletest` oder `catch2` angeben |
| E305 | Source-Pfad existiert nicht (ohne `source_from`) | Pfad prüfen/anlegen |
| E308 | Executable aus `source_from` nicht gefunden | Name in `source_from` prüfen |

### 7.2 Warnings

| Code | Bedingung | Empfehlung |
|------|-----------|------------|
| W113 | Keine Sources gefunden | Test-Dateien hinzufügen |

---

## 8. Siehe auch

- [Tests.cmake](Tests.md) — Ruft _create_test_target auf
- [TestCollect.cmake](TestCollect.md) — Befüllt den Context
- [ExecutableCreate.cmake](ExecutableCreate.md) — Analoges Modul
- [Testing_UserGuide.md](../../userguides/Testing.md) — Benutzerhandbuch

---

## Changelog

| Version | Datum | Änderungen |
|---------|-------|------------|
| **1.1.6** | **2026-12-26** | **CMakeCraft v0.21.0: Übersetzungen des Tests und seines `source_from`-Executables ([Translations.md](Translations.md))** |
| **1.1.5** | **2026-12-26** | **Modul-Versionen der Abhängigkeiten nachgeführt (CMakeCraft v0.19.0)** |
| **1.1.4** | **2026-12-26** | **CMakeCraft v0.18.0: §7.2 W113 statt W101** |
| **1.1.3** | **2026-12-26** | **CMakeCraft v0.17.0: E302 für das unbekannte Framework (vorher E301), E305 für den fehlenden Source-Pfad (vorher E303), E308 für `source_from` (vorher E302) — §4.1, §7.1** |
| **1.1.2** | **2026-12-26** | **An den Code angeglichen: `googletest` statt `gtest`; §7.1 E303 statt E001 für den fehlenden Source-Pfad, E301 und E302 ergänzt; TARGET wird nicht gelesen (§3.1); Context-Keys und Ablauf (§4.1) vollständig; `_check_platform_filter()` (§3.2), `WORKING_DIRECTORY` (§6.1), Abhängigkeit SourceCollect.cmake, Modulversionen (§2)** |
| **1.1.1** | **2026-12-16** | **CMakeCraft v0.16.1: §6.4 ohne E307 — kein Skript eines Frameworks nötig** |
| **1.1.0** | **2026-12-16** | **CMakeCraft v0.16.0: Context-Key DISCOVER, Aufruf von `_craft_discover_tests()` (§4.1, neuer §6.4), Abhängigkeit TestDiscover.cmake** |
| **1.0.0** | **2025-12-26** | **Release 1 (aus newCMake übernommen, `2e00db7`)** |
| 0.5.1 | 2025-12-17 | collect_sources() Integration, SourceCollect.cmake Dependency |
| 0.5.0 | 2025-12-15 | Migration auf Blueprint v0.5.0 |
| 0.1.0 | 2025-12-11 | Initial (Clean Start): Test-Target-Erstellung mit CTest |
