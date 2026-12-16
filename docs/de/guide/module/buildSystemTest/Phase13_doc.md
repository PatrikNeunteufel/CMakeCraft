# phase13.cmake — Modul-Dokumentation

> **Version:** 1.1.0  
> **Datum:** 2026-12-16  
> **Typ:** ModuleDoc  
> **Pfad:** `cmake/buildSystemTest/phase13.cmake`  
> **Status:** Stabil  
> **Sprache:** Deutsch  
> **English:** [Phase13_doc.md](../../../../en/guide/module/buildSystemTest/Phase13_doc.md)

---

## Inhaltsverzeichnis

1. [Übersicht](#1-übersicht)
2. [Tests](#2-tests)
3. [Erfolgs-Flag](#3-erfolgs-flag)
4. [Siehe auch](#4-siehe-auch)
5. [Changelog](#5-changelog)

---

## 1. Übersicht

**Phase 13** testet das Feld `"discover": true` (seit CMakeCraft v0.16.0, berichtigt in v0.16.1): Jeder Testfall
einer Test-Exe wird ein eigener CTest-Test `<Target>: <Fall>`, für catch2, googletest und doctest, in `tests[]` und
in `apps[].tests.targets[]`.

| Aspekt | Beschreibung |
|--------|--------------|
| **Zweck** | Platzhalter, ein Test je Fall, Namen mit `;`, `,` und `[`, Eigenschaften je Fall, Auswahl mit `-L`/`-R`, `SKIP` als übersprungen, `<Target>_NO_TESTS`, catch2 ohne `Catch.cmake` validieren |
| **Debug-ID** | `PHASE13_TEST` |
| **Abhängigkeiten** | TestDiscover.cmake, TestDiscoverList.cmake (über TestCreate.cmake und AppCreate.cmake) |
| **Demo** | keine Fälle der Demo-Solution; alles läuft in geschachtelten Projekten |
| **Voraussetzung** | `catch2` und `googletest` im Fetch-Cache dieses Builds, `doctest.h` unter `externals/doctest/` (Test 1) |
| **Dauer** | einige Minuten: Phase 13 baut Catch2 und GoogleTest |

Alles wird unter `<build>/phase13/` geschrieben. Die geschachtelten Projekte nutzen Generator, Plattform, Toolset,
`CMAKE_MAKE_PROGRAM` und Compiler dieses Builds, dazu den Fetch-Cache dieses Builds (`EXTERNALS_FETCH_ROOT`,
`EXTERNALS_OFFLINE=ON`) — catch2 und googletest werden nicht neu geklont. Sie konfigurieren mit `BUILD_TESTS=ON`,
bei Single-Config mit `CMAKE_BUILD_TYPE=Debug`; ctest läuft immer mit `-C Debug`.

Testnamen vergleicht die Phase mit `;` als `<SEMI>` und `[` als `<LB>`, weil eine CMake-Liste sie sonst zerlegen
würde.

Das Projekt `discover` hat fünf Einträge in `tests[]` und eine App mit einem Test-Target:

| Target | Framework | Felder | Fälle |
|--------|-----------|--------|-------|
| `Cat_Tests` | catch2 | `timeout` 7, Labels `unit`, `fast`, `cat`, `parallel: false`, `discover` | `alpha passes`, `beta, with comma`, `skipped case` (endet mit `SKIP`), `gamma; with semicolon`, `hidden case` (`[.]`) |
| `G_Tests` | googletest | `timeout` 8, Labels `unit`, `gt`, `discover` | `Suite.One`, `Suite.Two` |
| `D_Tests` | doctest | `timeout` 9, Labels `unit`, `dt`, `discover` | `first`, `second`, `third; with semicolon`, `fourth, with comma`, `fifth [bracket` |
| `Empty_Tests` | catch2 | Label `empty`, `discover` | keine |
| `Plain_Tests` | catch2 | `timeout` 10, Labels `unit`, `plain`, **ohne** `discover` | zwei |
| `P13App.AppTests` | doctest (App) | `timeout` 11, Labels `unit`, `app`, `discover` | `answer is 42` |

---

## 2. Tests

### 2.1 Modul geladen, Quellen vorhanden

`_craft_discover_tests` ist definiert. `catch2/extras/Catch.cmake` und `googletest/CMakeLists.txt` liegen im
Fetch-Cache, `doctest.h` unter `externals/doctest/` der Demo-Solution. Fehlt etwas, bricht die Phase mit dem
Hinweis ab, die Demo-Solution einmal mit Netz zu konfigurieren. (`Catch.cmake` dient hier nur als Zeichen, dass
catch2 im Cache liegt; `discover` braucht es seit v0.16.1 nicht mehr.)

### 2.2 Vor dem Bau: Platzhalter mit Labels

Nach dem Konfigurieren, vor dem Bau, listet `ctest -L unit` genau `Cat_Tests_NOT_BUILT`, `G_Tests_NOT_BUILT`,
`D_Tests_NOT_BUILT`, `P13App.AppTests_NOT_BUILT` und `Plain_Tests`; `ctest -L empty` genau
`Empty_Tests_NOT_BUILT`. Damit ist belegt, dass die Platzhalter die Labels ihres Eintrags tragen.

### 2.3 Nach dem Bau: ein Test je Fall

`cmake --build … --config Debug` baut alles (auch Catch2 und GoogleTest). Danach listet ctest genau 14 Tests: die
vier sichtbaren Catch2-Fälle (der verborgene `[.]`-Fall fehlt), zwei googletest-Fälle, fünf doctest-Fälle, den
App-Fall, `Empty_Tests_NO_TESTS` und `Plain_Tests` als einen Test. Namen mit `;` (catch2, doctest), `,` (catch2,
doctest) und `[` (doctest) kommen unzerteilt an.

### 2.4 Eigenschaften je Fall

Aus `ctest --show-only=json-v1` je Stichprobe `TIMEOUT`, `LABELS`, `RUN_SERIAL` und `SKIP_RETURN_CODE`:

| Test | TIMEOUT | LABELS | RUN_SERIAL | SKIP_RETURN_CODE |
|------|---------|--------|------------|------------------|
| `Cat_Tests: skipped case` | 7 | `unit`, `fast`, `cat` | gesetzt | 4 |
| `Cat_Tests: gamma; with semicolon` | 7 | `unit`, `fast`, `cat` | gesetzt | 4 |
| `D_Tests: third; with semicolon` | 9 | `unit`, `dt` | — | — |
| `G_Tests: Suite.Two` | 8 | `unit`, `gt` | — | — |
| `D_Tests: second` | 9 | `unit`, `dt` | — | — |
| `P13App.AppTests: answer is 42` | 11 | `P13App`, `unit`, `app` | — | — |
| `Plain_Tests` | 10 | `unit`, `plain` | — | — |

Die beiden Fälle mit `;` belegen den Befund von Novaseed: in v0.16.0 bekamen sie weder Labels noch `TIMEOUT`.
Verglichen werden ganze Sekunden und die Labels als sortierte Liste (ctest meldet `7.0` und sortiert). `RUN_SERIAL`
muss bei `parallel: false` gesetzt sein und darf sonst fehlen.

### 2.5 Auswahl und Lauf

`ctest -L fast` wählt genau die vier Catch2-Fälle, `ctest -R G_Tests` genau die zwei googletest-Fälle.
`ctest -L unit --output-on-failure` läuft grün durch, und `Cat_Tests: skipped case` wird als `***Skipped` gemeldet,
nicht als Fehler. `ctest -L empty` muss scheitern, weil `Empty_Tests` keinen Fall listet.

### 2.6 catch2 ohne Catch.cmake

Zweites Projekt `e307`: ein lokales External `catch2`, das nur aus einem Ordner mit `Include.cmake` besteht (kein
`extras/Catch.cmake`), und ein Eintrag `C_Tests` (eigenes `main`) mit `"discover": true`. Das Konfigurieren muss
gelingen und darf kein `[E307]` melden — seit v0.16.1 braucht `discover` kein Skript eines Frameworks.

---

## 3. Erfolgs-Flag

```cmake
set(PHASE13_TEST_PASSED TRUE CACHE BOOL "Phase 13 Test passed" FORCE)
```

---

## 4. Siehe auch

- [TestDiscover.cmake](../project/TestDiscover.md)
- [TestDiscoverList.cmake](../project/TestDiscoverList.md)
- [Solution_Schema.md](../../references/Solution_Schema.md) §8.8

---

## 5. Changelog

| Version | Datum | Änderungen |
|---------|-------|------------|
| **1.1.0** | **2026-12-16** | **CMakeCraft v0.16.1 (`phase13.cmake` 1.1.0): Fälle mit `;` (catch2, doctest), `,` und `[` (doctest), 14 Tests nach dem Bau, Namen maskiert verglichen; Test 6 prüft catch2 ohne `Catch.cmake` statt E307; Voraussetzung ohne `doctestAddTests.cmake`** |
| **1.0.0** | **2026-12-16** | **Initial (CMakeCraft v0.16.0)** |
