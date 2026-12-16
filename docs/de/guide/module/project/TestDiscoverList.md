# TestDiscoverList.cmake — Modul-Dokumentation

> **Version:** 1.0.0  
> **Datum:** 2026-12-16  
> **Typ:** ModuleDoc  
> **Status:** Aktiv  
> **Basiert auf:** ModuleDoc v0.5  
> **Zielgruppe:** Build-System-Entwickler  
> **Sprache:** Deutsch  
> **English:** [TestDiscoverList.md](../../../../en/guide/module/project/TestDiscoverList.md)  
> **Modul:** [`cmake/project/TestDiscoverList.cmake`](../../../../../cmake/project/TestDiscoverList.cmake)  
> **Modul-Version:** 1.0.0  
> **Phase:** 13 (Testfälle einzeln; läuft beim Start von ctest)

---

## Inhaltsverzeichnis

1. [Übersicht](#1-übersicht)
2. [Erwartete Variablen](#2-erwartete-variablen)
3. [Ablauf](#3-ablauf)
4. [Erzeugte Datei](#4-erzeugte-datei)
5. [Fehlerbehandlung](#5-fehlerbehandlung)
6. [Siehe auch](#6-siehe-auch)
7. [Changelog](#7-changelog)

---

## 1. Übersicht

Ein Skript, kein Modul mit Funktionen: Es listet die Testfälle einer **Catch2**- oder **doctest**-Exe auf und
schreibt je Fall einen CTest-Test mit allen Eigenschaften. Es läuft **beim Start von ctest**, eingebunden aus der
PRE_TEST-Include-Datei, die `_craft_discover_listed()` in [TestDiscover.cmake](TestDiscover.md) schreibt — nicht beim
Konfigurieren. googletest geht nicht hier durch, sondern über `gtest_discover_tests` (TestDiscover.md §3.3).

| Framework | Auflisten | Filter je Fall |
|-----------|-----------|----------------|
| `catch2` | `<Exe> --list-tests --verbosity quiet` | der Name, `\`, `,`, `[` und `]` mit `\` maskiert (der Backslash zuerst, wie `CatchAddTests.cmake`) |
| `doctest` | `<Exe> --list-test-cases` (Rahmenzeilen `====…` und Zeilen `[doctest] …` werden übersprungen) | `--test-case=<Name>`, `,` als `\,` (das Komma trennt sonst Filter) |

Das Format der Ausgabe ist das, das die Skripte der Frameworks lesen: ein Name je Zeile
(`cmake/project/TestDiscoverList.cmake:33-35`).

### Warum CMakeCraft selbst auflistet

Name und Eigenschaften eines Falls werden zusammen geschrieben, als Bracket-Argumente; keine CMake-Liste trägt je
einen Fallnamen. Die Skripte der Frameworks lassen das nicht zu: `catch_discover_tests` behält von mehreren Labels nur
das erste, `doctestAddTests.cmake` zerlegt Namen mit `;` in Tests, die keinen Fall wählen und grün sind, und eine
`TEST_LIST`-Variable zerlegt Namen mit `;` (v0.16.0, Befund Novaseed) — `TestDiscoverList.cmake:26-32`.

---

## 2. Erwartete Variablen

Gesetzt von der Include-Datei (`TestDiscover.cmake:112-119`):

| Variable | Inhalt |
|----------|--------|
| `TEST_FRAMEWORK` | `catch2` oder `doctest` |
| `TEST_EXECUTABLE` | Pfad der Test-Exe |
| `TEST_WORKING_DIR` | Arbeitsverzeichnis jedes Falls (`CMAKE_BINARY_DIR`) |
| `TEST_PREFIX` | Namenspräfix `"<Target>: "` |
| `TEST_PROPERTIES` | einwertige Eigenschaften (`NAME;WERT;…`): `TIMEOUT`, ggf. `RUN_SERIAL`, bei catch2 `SKIP_RETURN_CODE` |
| `TEST_LABELS` | Labels jedes Falls (Liste) |
| `TEST_LIST` | Name der Variablen, die die Anzahl der Fälle bekommt |
| `CTEST_FILE` | Datei, in die die Tests geschrieben werden |

---

## 3. Ablauf

1. Exe fehlt → `FATAL_ERROR` (`:37-39`).
2. Auflisten mit `execute_process` im Arbeitsverzeichnis; Exitcode ≠ 0 → `FATAL_ERROR` mit Exitcode und Ausgabe
   (`:49-59`).
3. `;`, `[` und `]` der Ausgabe maskieren, `\r` entfernen, in Zeilen zerlegen; je Zeile die Maskierung zurücknehmen
   (`:61-78`). Leere Zeilen werden übersprungen.
4. Je Fall den Filter bilden (Tabelle §1) und zwei Zeilen anhängen (`:101-103`):
   `add_test([====[<Präfix><Name>]====] [====[<Exe>]====] [====[<Filter>]====])` und
   `set_tests_properties([====[<Präfix><Name>]====] PROPERTIES WORKING_DIRECTORY [====[…]====] <TEST_PROPERTIES> LABELS [====[<Labels>]====])`.
   `LABELS` steht nur dabei, wenn `TEST_LABELS` nicht leer ist (`:69-71`).
5. Am Ende `set(<TEST_LIST> <Anzahl>)` — die Include-Datei erkennt an 0 „kein Fall“ und meldet `<Target>_NO_TESTS`
   an (`:107-108`); dann `file(WRITE CTEST_FILE …)`.

Verborgene Catch2-Fälle (`[.]`) listet `--list-tests` nicht auf; sie werden nicht angemeldet (Phasentest 13).

---

## 4. Erzeugte Datei

`<Target>_discover_tests.cmake` (Multi-Config: `<Target>_discover_tests-<Konfiguration>.cmake`) im Binärverzeichnis,
etwa für einen doctest-Fall `fourth, with comma`:

```cmake
add_test([====[D_Tests: fourth, with comma]====] [====[<build>/…/D_Tests.exe]====] [====[--test-case=fourth\, with comma]====])
set_tests_properties([====[D_Tests: fourth, with comma]====] PROPERTIES WORKING_DIRECTORY [====[<build>]====] TIMEOUT 9 LABELS [====[unit;dt]====])
set(CRAFT_DISCOVERED_D_Tests 5)
```

(Gekürzt: die Datei enthält je Fall ein solches Zeilenpaar, `set(…)` steht einmal am Ende.)

---

## 5. Fehlerbehandlung

Keine Fehlercodes — das Skript läuft unter ctest, nicht beim Konfigurieren. `message(FATAL_ERROR …)` bei:

| Fall | Meldung |
|------|---------|
| Exe fehlt | `Test executable '<Exe>' does not exist` |
| Framework weder catch2 noch doctest | `TestDiscoverList.cmake: unknown framework '<Framework>'` |
| Auflisten scheitert | `Error running test executable '<Exe>' <Argumente>:` mit `Result:` und `Output:` |

---

## 6. Siehe auch

- [TestDiscover.md](TestDiscover.md) — schreibt die Include-Datei, die dieses Skript einbindet
- [Solution_Schema.md](../../references/Solution_Schema.md) §8.8 — das Feld `discover`
- [Phase13_doc.md](../buildSystemTest/Phase13_doc.md) — Selbsttest (Namen mit `;`, `,`, `[`)

---

## 7. Changelog

| Version | Datum | Änderungen |
|---------|-------|------------|
| **1.0.0** | **2026-12-16** | **Initial (CMakeCraft v0.16.1)** |
