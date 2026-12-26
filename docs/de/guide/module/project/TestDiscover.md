# TestDiscover.cmake — Modul-Dokumentation

> **Version:** 1.1.1  
> **Datum:** 2026-12-26  
> **Typ:** ModuleDoc  
> **Status:** Aktiv  
> **Basiert auf:** ModuleDoc v0.5  
> **Zielgruppe:** Build-System-Entwickler  
> **Sprache:** Deutsch  
> **English:** [TestDiscover.md](../../../../en/guide/module/project/TestDiscover.md)  
> **Modul:** [`cmake/project/TestDiscover.cmake`](../../../../../cmake/project/TestDiscover.cmake)  
> **Modul-Version:** 1.1.1  
> **Phase:** 13 (Testfälle einzeln, aufgerufen aus Phase 7 und 8)

---

## Inhaltsverzeichnis

1. [Übersicht](#1-übersicht)
2. [Abhängigkeiten](#2-abhängigkeiten)
3. [API-Referenz](#3-api-referenz)
4. [Erzeugte Dateien](#4-erzeugte-dateien)
5. [JSON-Mapping](#5-json-mapping)
6. [Fehlerbehandlung](#6-fehlerbehandlung)
7. [Siehe auch](#7-siehe-auch)
8. [Changelog](#8-changelog)

---

## 1. Übersicht

Das Modul meldet **jeden Testfall** einer Test-Exe als eigenen CTest-Test `<Target>: <Fall>` an. Es greift, wenn
ein Eintrag in `tests[]` oder `apps[].tests.targets[]` `"discover": true` trägt; ohne das Feld bleibt es bei einem
CTest-Test je Target. Unterstützt sind `catch2`, `googletest` und `doctest`.

| Eigenschaft | Wert |
|-------------|------|
| Name je Fall | `<Target>: <Fall>` (Präfix `"<Target>: "`) |
| Wann gelistet | beim Start von ctest (PRE_TEST), je Konfiguration; erneut nur, wenn die Exe neuer ist als die Liste |
| Wie gelistet | catch2 und doctest: CMakeCraft selbst ([TestDiscoverList.cmake](TestDiscoverList.md)); googletest: `gtest_discover_tests` des CMake-Moduls `GoogleTest` |
| Arbeitsverzeichnis | `CMAKE_BINARY_DIR`, wie ohne `discover` |
| Eigenschaften je Fall | `TIMEOUT`, `LABELS`, `RUN_SERIAL` bei `parallel: false`, bei catch2 zusätzlich `SKIP_RETURN_CODE 4` |
| Fallnamen | `;`, `,` und `[` im Namen sind erlaubt (Phasentest 13 belegt sie für catch2 `;`, doctest `;`, `,`, `[`) |
| Exe nicht gebaut | Platzhalter `<Target>_NOT_BUILT`, schlägt fehl, trägt die Labels |
| Exe listet keinen Fall | Platzhalter `<Target>_NO_TESTS`, schlägt fehl, trägt die Labels |
| Multi-Config ohne `-C` | keine Fälle, keine Platzhalter; Hinweis `No configuration for testing specified, use '-C <cfg>'.` |
| Skript eines Frameworks | nicht nötig — weder `Catch.cmake` noch `doctestAddTests.cmake` (seit v0.16.1) |

### Warum PRE_TEST und nicht POST_BUILD

Unter Generatoren mit mehreren Konfigurationen (Visual Studio, Ninja Multi-Config) schreibt `POST_BUILD` **eine**
Liste für alle Konfigurationen, mit dem Pfad der zuletzt gebauten Exe. PRE_TEST listet je Konfiguration getrennt
(Kopfkommentar `cmake/project/TestDiscover.cmake:25-28`).

### Warum CMakeCraft catch2 und doctest selbst auflistet (seit v0.16.1)

Name und Eigenschaften eines Falls müssen zusammen geschrieben werden, sonst geht ein Name mit `;` verloren. Die
Kopfkommentare (`TestDiscover.cmake:41-51`, `TestDiscoverList.cmake:26-35`) nennen die Befunde:

| Weg | Befund |
|-----|--------|
| Eigenschaften über die Variable aus `TEST_LIST` (v0.16.0) | Eine CMake-Liste zerlegt Namen mit `;` — solche Fälle bekamen weder Labels noch `TIMEOUT` (Befund Novaseed) |
| `catch_discover_tests` von Catch2 | behält von mehreren Labels nur das erste |
| `doctestAddTests.cmake` von doctest | zerlegt Namen mit `;` in Tests, die keinen Fall wählen und grün sind (doctest endet mit 0, wenn nichts gewählt ist) |
| Labels am Verzeichnis | ctest gibt sie nur Tests, deren Arbeitsverzeichnis das Verzeichnis selbst ist |

### Warum googletest beim CMake-Modul bleibt

`gtest_discover_tests` übernimmt alle Eigenschaften über `PROPERTIES`; mehrere Labels kommen an, wenn sie mit `\;`
getrennt sind (gemessen 2026-12-16, auch mit dem Build-Root als Arbeitsverzeichnis). Namen von googletest-Fällen
können kein `;` enthalten (`TestDiscover.cmake:33-35`).

### Position im Ablauf

Kein eigener Pipeline-Schritt: [TestCreate.cmake](TestCreate.md) (Phase 7) und [AppCreate.cmake](AppCreate.md)
(Phase 8) binden das Modul ein und rufen `_craft_discover_tests()` an Stelle von `add_test()` auf
(`TestCreate.cmake:328-330`, `AppCreate.cmake:820-822`).

---

## 2. Abhängigkeiten

| Modul | Verwendung |
|-------|------------|
| Errors.cmake | `cmake_fatal` (E302) |
| Debug.cmake | `dbg` (ID `TESTS`, Level `DBG_RARE`) |
| [TestDiscoverList.cmake](TestDiscoverList.md) | Auflisten der Fälle von catch2 und doctest; liest ctest beim Start |
| GoogleTest (CMake-Modul) | `gtest_discover_tests()` für `googletest` |

---

## 3. API-Referenz

### 3.1 _craft_discover_tests()

```cmake
_craft_discover_tests(<TARGET> <FRAMEWORK> <TIMEOUT> <LABELS> <PARALLEL>)
```

| Parameter | Typ | Pflicht | Beschreibung |
|-----------|-----|---------|--------------|
| `TARGET` | String | ✓ | Test-Exe |
| `FRAMEWORK` | String | ✓ | `catch2`, `googletest` oder `doctest` |
| `TIMEOUT` | Int | ✓ | Timeout je Fall in Sekunden |
| `LABELS` | Liste | ✓ | CTest-Labels für jeden Fall (bei App-Tests mit App-Name) |
| `PARALLEL` | Bool | ✓ | `FALSE` → `RUN_SERIAL TRUE` je Fall |

Ablauf (`TestDiscover.cmake:184-210`):

1. Präfix `"<TARGET>: "`, Arbeitsverzeichnis `CMAKE_BINARY_DIR`, Listenvariable `CRAFT_DISCOVERED_<TARGET>` (als
   C-Bezeichner, ein `.` wird `_`).
2. Einwertige Eigenschaften jedes Falls: `TIMEOUT <TIMEOUT>`, bei `PARALLEL` = `FALSE` `RUN_SERIAL TRUE`, bei
   catch2 `SKIP_RETURN_CODE 4` (Catch2 v3 endet mit 4, wenn jeder gewählte Fall übersprungen wurde).
3. catch2 und doctest → `_craft_discover_listed()` (§3.2); googletest → `_craft_discover_gtest()` (§3.3); sonst
   E302 (in der Praxis vorher abgefangen: `TestCreate.cmake:250`, `AppCreate.cmake:634`).

### 3.2 _craft_discover_listed()

```cmake
_craft_discover_listed(<TARGET> <FRAMEWORK> <PREFIX> <WORKING_DIR> <LIST_VAR> <PROPERTIES> <LABELS>)
```

Schreibt über `_craft_ctest_include()` (§3.4) die PRE_TEST-Datei für catch2 und doctest (`TestDiscover.cmake:97-133`).
Beim Start von ctest gilt:

- **Exe vorhanden:** Fehlt die Liste `<TARGET>_discover_tests.cmake` (Multi-Config: `…_tests-<Konfiguration>.cmake`)
  oder ist sie nicht neuer als die Exe oder als die Include-Datei selbst, setzt die Datei die Variablen `TEST_*` und
  `CTEST_FILE` und bindet [TestDiscoverList.cmake](TestDiscoverList.md) ein. Danach liest sie die Liste. Ist die
  Listenvariable danach 0 (kein Fall), meldet sie `<TARGET>_NO_TESTS` mit den Labels an.
- **Exe fehlt:** `<TARGET>_NOT_BUILT` mit den Labels.

### 3.3 _craft_discover_gtest()

```cmake
_craft_discover_gtest(<TARGET> <PREFIX> <WORKING_DIR> <LIST_VAR> <PROPERTIES> <LABELS>)
```

Ruft `gtest_discover_tests(<TARGET> TEST_PREFIX … WORKING_DIRECTORY … TEST_LIST … DISCOVERY_MODE PRE_TEST
PROPERTIES <PROPERTIES> LABELS "<Labels mit \;>")` auf. Eine zweite Include-Datei `<TARGET>_discover_placeholders`
gibt den Platzhaltern ihre Labels: Das Modul legt `<TARGET>_NOT_BUILT` ohne Labels an und schreibt `set(<Liste>)`
ohne Wert, wenn kein Fall gelistet ist. Ist die Liste leer und die Exe vorhanden, meldet die Datei
`<TARGET>_NO_TESTS` an; fehlt die Exe, setzt sie die Labels an `<TARGET>_NOT_BUILT` (`TestDiscover.cmake:146-167`).

### 3.4 _craft_ctest_include()

```cmake
_craft_ctest_include(<BASE> <CONTENT>)
```

Schreibt `CONTENT` (darf Generator-Ausdrücke wie `$<TARGET_FILE:…>` enthalten) mit `file(GENERATE)` nach
`<BASE>_include-<Konfiguration>.cmake` je Konfiguration, bei Single-Config nach `<BASE>_include-single.cmake`, dazu
`<BASE>.cmake`, das ctest liest (`TEST_INCLUDE_FILES` des Verzeichnisses) und die Datei der laufenden Konfiguration
einbindet. Unter Multi-Config ohne `-C` (`CTEST_CONFIGURATION_TYPE` leer) bindet es nichts ein und gibt
`No configuration for testing specified, use '-C <cfg>'.` aus (`TestDiscover.cmake:67-85`).

---

## 4. Erzeugte Dateien

Alle im Binärverzeichnis des Aufrufers (`CMAKE_CURRENT_BINARY_DIR`); ctest liest sie in der Reihenfolge, in der
sie in `TEST_INCLUDE_FILES` stehen.

| Datei | Framework | Inhalt |
|-------|-----------|--------|
| `<Target>_discover.cmake`, `<Target>_discover_include-*.cmake` | catch2, doctest | Aufruf von TestDiscoverList.cmake, Platzhalter mit Labels |
| `<Target>_discover_tests[-<Konfiguration>].cmake` | catch2, doctest (beim Start von ctest) | je Fall `add_test` und `set_tests_properties`, am Ende `set(<Liste> <Anzahl>)` |
| Include-Dateien von `GoogleTest.cmake` | googletest | Liste der Fälle mit Eigenschaften, Platzhalter `<Target>_NOT_BUILT` |
| `<Target>_discover_placeholders.cmake`, `…_include-*.cmake` | googletest | Labels der Platzhalter, `<Target>_NO_TESTS` |

---

## 5. JSON-Mapping

| Feld | Ort | Default | Context-Key |
|------|-----|---------|-------------|
| `discover` | `tests[]` | `false` | `DISCOVER` ([TestCollect](TestCollect.md)) |
| `discover` | `apps[].tests.targets[]` | `false` | `TESTS_TARGET_{n}_DISCOVER` ([AppCollect](AppCollect.md)) |

`timeout`, `labels` und `parallel` desselben Eintrags gehen unverändert in `_craft_discover_tests()` ein; bei
App-Tests steht der App-Name zuerst in den Labels. Schema: [Solution_Schema.md](../../references/Solution_Schema.md)
§8.8.

---

## 6. Fehlerbehandlung

| Code | Auslöser |
|------|----------|
| E302 | Unbekanntes Framework (wird vorher von TestCreate bzw. AppCreate abgefangen) |
| E307 | Nur v0.16.0 (Skript des Frameworks nicht gefunden); seit v0.16.1 nicht mehr ausgelöst |

Die Platzhalter `<Target>_NOT_BUILT` und `<Target>_NO_TESTS` sind keine Fehlercodes: sie lassen den ctest-Lauf
scheitern, nicht das Konfigurieren. Scheitert das Auflisten einer Exe, meldet [TestDiscoverList.cmake](TestDiscoverList.md)
den Fehler beim Start von ctest.

---

## 7. Siehe auch

- [TestDiscoverList.md](TestDiscoverList.md) — Auflisten der Fälle von catch2 und doctest
- [Solution_Schema.md](../../references/Solution_Schema.md) §8.8 — das Feld `discover`
- [Testing.md](../../userguides/Testing.md) §9.7 — Benutzung
- [TestCreate.md](TestCreate.md), [AppCreate.md](AppCreate.md) — Aufrufer
- [Phase13_doc.md](../buildSystemTest/Phase13_doc.md) — Selbsttest

---

## 8. Changelog

| Version | Datum | Änderungen |
|---------|-------|------------|
| **1.1.1** | **2026-12-26** | **CMakeCraft v0.17.0: unbekanntes Framework meldet E302 (vorher E301)** |
| **1.1.0** | **2026-12-16** | **CMakeCraft v0.16.1: neu beschrieben — catch2 und doctest listet CMakeCraft selbst (TestDiscoverList.cmake, `_craft_discover_listed`), googletest über `PROPERTIES` (`_craft_discover_gtest`); Namen mit `;`, `,`, `[`; kein Skript eines Frameworks, E307 nicht mehr ausgelöst; `_craft_external_root`, `_craft_find_discover_script` und `_craft_discover_doctest` entfallen** |
| **1.0.0** | **2026-12-16** | **Initial (CMakeCraft v0.16.0)** |
