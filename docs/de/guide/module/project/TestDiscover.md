# TestDiscover.cmake — Modul-Dokumentation

> **Version:** 1.0.0  
> **Datum:** 2026-12-16  
> **Typ:** ModuleDoc  
> **Status:** Aktiv  
> **Basiert auf:** ModuleDoc v0.5  
> **Zielgruppe:** Build-System-Entwickler  
> **Sprache:** Deutsch  
> **English:** [TestDiscover.md](../../../../en/guide/module/project/TestDiscover.md)  
> **Modul:** [`cmake/project/TestDiscover.cmake`](../../../../../cmake/project/TestDiscover.cmake)  
> **Modul-Version:** 1.0.0  
> **Phase:** 7 und 8 (aufgerufen aus TestCreate und AppCreate); Selbsttest: Phase 13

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
| Wann gelistet | beim Start von ctest (`DISCOVERY_MODE PRE_TEST`), je Konfiguration; erneut nur, wenn die Exe neuer ist als die Liste |
| Arbeitsverzeichnis | `CMAKE_BINARY_DIR`, wie ohne `discover` |
| Eigenschaften je Fall | `TIMEOUT`, `LABELS`, `RUN_SERIAL` bei `parallel: false`, bei catch2 zusätzlich `SKIP_RETURN_CODE 4` |
| Exe nicht gebaut | Platzhalter `<Target>_NOT_BUILT`, schlägt fehl, trägt die Labels |
| Exe listet keinen Fall | Platzhalter `<Target>_NO_TESTS`, schlägt fehl, trägt die Labels |
| Multi-Config ohne `-C` | keine Fälle, keine Platzhalter (ctest braucht `-C <Konfiguration>`) |

### Warum PRE_TEST und nicht POST_BUILD

Unter Generatoren mit mehreren Konfigurationen (Visual Studio, Ninja Multi-Config) schreibt `POST_BUILD` **eine**
Liste für alle Konfigurationen, mit dem Pfad der zuletzt gebauten Exe. `PRE_TEST` listet je Konfiguration getrennt
(Kopfkommentar `cmake/project/TestDiscover.cmake:26-29`).

### Warum die Eigenschaften nicht über PROPERTIES der Frameworks laufen

Die Skripte von Catch2, GoogleTest und doctest zerlegen Listenwerte in `PROPERTIES`: `LABELS "unit;fast"` käme als
`LABELS unit fast` an. CMakeCraft setzt die Eigenschaften deshalb selbst, in einer zweiten Include-Datei, die ctest
**nach** der Liste der Fälle liest und die die Variable aus `TEST_LIST` auswertet (`TestDiscover.cmake:31-35`,
`:221-248`).

### Warum doctest eigens behandelt wird

`doctest_discover_tests()` aus dem doctest-Repo kennt nur `POST_BUILD`. CMakeCraft schreibt die PRE_TEST-Include-Datei
deshalb selbst — so, wie `Catch.cmake` und `GoogleTest.cmake` es tun — und ruft daraus beim Start von ctest
`doctestAddTests.cmake` des Externals auf (`TestDiscover.cmake:116-161`).

### Position im Ablauf

Kein eigener Pipeline-Schritt: [TestCreate.cmake](TestCreate.md) (Phase 7) und [AppCreate.cmake](AppCreate.md)
(Phase 8) binden das Modul ein und rufen `_craft_discover_tests()` an Stelle von `add_test()` auf
(`TestCreate.cmake:328-330`, `AppCreate.cmake:820-822`).

---

## 2. Abhängigkeiten

| Modul | Verwendung |
|-------|------------|
| Errors.cmake | `cmake_fatal` (E301, E307) |
| Debug.cmake | `dbg` (ID `TESTS`, Level `DBG_RARE`) |
| GoogleTest (CMake-Modul) | `gtest_discover_tests()` für `googletest` |
| `Catch.cmake` des catch2-Externals | `catch_discover_tests()` für `catch2` |
| `doctestAddTests.cmake` des doctest-Externals | Auflisten der Fälle für `doctest` |
| Global Properties der Externals | `EXTERNAL_<name>_SOURCE_DIR` (gefetcht), `EXTERNAL_<name>_PATH` (lokal) |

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

Ablauf:

1. Präfix `"<TARGET>: "`, Arbeitsverzeichnis `CMAKE_BINARY_DIR`, Listenvariable
   `CRAFT_DISCOVERED_<TARGET>` (als C-Bezeichner, ein `.` wird `_`).
2. Je Framework:
   - `catch2`: `Catch.cmake` suchen (§3.3), einbinden, `catch_discover_tests(… DISCOVERY_MODE PRE_TEST)`.
   - `googletest`: `include(GoogleTest)`, `gtest_discover_tests(… DISCOVERY_MODE PRE_TEST)`.
   - `doctest`: `doctestAddTests.cmake` suchen (§3.3), `_craft_discover_doctest()` (§3.5).
   - sonst E301 (in der Praxis vorher abgefangen: `TestCreate.cmake:250`, `AppCreate.cmake:634`).
3. Eigenschafts-Include schreiben (§4): sind Fälle gelistet, `set_tests_properties()` auf alle; sonst, wenn die Exe
   existiert, Platzhalter `<TARGET>_NO_TESTS` mit den Labels; sonst bekommt `<TARGET>_NOT_BUILT` die Labels.

Die Unterscheidung „kein Fall“ gegen „nicht gebaut“ läuft über die Exe: Die Frameworks schreiben `set(<Liste>)` ohne
Wert, wenn die Exe keinen Fall listet, und das hebt die Variable auf (`TestDiscover.cmake:235-237`).

### 3.2 _craft_external_root()

```cmake
_craft_external_root(<EXT_NAME> <OUT_VAR>)
```

Quellordner eines gefetchten Externals (`EXTERNAL_<EXT_NAME>_SOURCE_DIR`), sonst Wurzel eines lokalen
(`EXTERNAL_<EXT_NAME>_PATH`); leer bei System-Externals und unbekannten Namen. Gesucht wird unter den Namen
`catch2` und `doctest` — dem Schlüssel des Externals, der auch das Framework benennt.

### 3.3 _craft_find_discover_script()

```cmake
_craft_find_discover_script(<TARGET> <FRAMEWORK> <FILE_NAME> <OUT_VAR> <DIR>...)
```

Erster Ordner der Liste, der `FILE_NAME` enthält; leere Einträge werden übersprungen. Kein Treffer → E307 mit allen
durchsuchten Ordnern.

| Framework | Datei | Ordner (in dieser Reihenfolge) |
|-----------|-------|--------------------------------|
| `catch2` | `Catch.cmake` | `<External>/extras`, `Catch2_DIR` |
| `doctest` | `doctestAddTests.cmake` | `<External>/scripts/cmake`, `<External>/cmake`, `<External>` |

### 3.4 _craft_ctest_include()

```cmake
_craft_ctest_include(<BASE> <CONTENT>)
```

Schreibt `CONTENT` (darf Generator-Ausdrücke wie `$<TARGET_FILE:…>` enthalten) mit `file(GENERATE)` nach
`<BASE>_include-<Konfiguration>.cmake` je Konfiguration, bei Single-Config nach `<BASE>_include-single.cmake`, dazu
`<BASE>.cmake`, das ctest liest (`TEST_INCLUDE_FILES` des Verzeichnisses) und die Datei der laufenden Konfiguration
einbindet. Unter Multi-Config ohne `-C` (`CTEST_CONFIGURATION_TYPE` leer) bindet es nichts ein.

### 3.5 _craft_discover_doctest()

```cmake
_craft_discover_doctest(<TARGET> <PREFIX> <WORKING_DIR> <LIST_VAR> <SCRIPT>)
```

Schreibt über `_craft_ctest_include()` die PRE_TEST-Datei für doctest: Existiert die Exe und ist die Liste
`<TARGET>_doctest_tests.cmake` (Multi-Config: `…_tests-<Konfiguration>.cmake`) nicht neuer als die Exe oder als die
Include-Datei selbst, setzt sie die Variablen, die `doctestAddTests.cmake` erwartet (`TEST_TARGET`,
`TEST_EXECUTABLE`, `TEST_PREFIX`, `TEST_LIST`, `CTEST_FILE` u. a.), und bindet das Skript ein; danach die Liste.
Existiert die Exe nicht, meldet sie `<TARGET>_NOT_BUILT` an.

---

## 4. Erzeugte Dateien

Alle im Binärverzeichnis des Aufrufers (`CMAKE_CURRENT_BINARY_DIR`); ctest liest sie in der Reihenfolge, in der
sie in `TEST_INCLUDE_FILES` stehen — die Liste der Fälle vor den Eigenschaften.

| Datei | Von | Inhalt |
|-------|-----|--------|
| Include-Dateien von `Catch.cmake` bzw. `GoogleTest.cmake` | catch2, googletest | Liste der Fälle, Platzhalter `<Target>_NOT_BUILT` |
| `<Target>_doctest.cmake`, `<Target>_doctest_include-*.cmake` | doctest | Aufruf von `doctestAddTests.cmake`, Platzhalter `<Target>_NOT_BUILT` |
| `<Target>_doctest_tests[-<Konfiguration>].cmake` | doctest (beim Start von ctest) | Liste der Fälle |
| `<Target>_craft_properties.cmake`, `<Target>_craft_properties_include-*.cmake` | alle | Eigenschaften je Fall, Platzhalter `<Target>_NO_TESTS` |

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
| E307 | `Catch.cmake` (catch2) bzw. `doctestAddTests.cmake` (doctest) in keinem der Ordner aus §3.3 |
| E301 | Unbekanntes Framework (wird vorher von TestCreate bzw. AppCreate abgefangen) |

Die Platzhalter `<Target>_NOT_BUILT` und `<Target>_NO_TESTS` sind keine Fehlercodes: sie lassen den ctest-Lauf
scheitern, nicht das Konfigurieren.

---

## 7. Siehe auch

- [Solution_Schema.md](../../references/Solution_Schema.md) §8.8 — das Feld `discover`
- [Testing.md](../../userguides/Testing.md) §9.7 — Benutzung
- [TestCreate.md](TestCreate.md), [AppCreate.md](AppCreate.md) — Aufrufer
- [Phase13_doc.md](../buildSystemTest/Phase13_doc.md) — Selbsttest
- [ErrorCodes.md](../../references/ErrorCodes.md) — E307

---

## 8. Changelog

| Version | Datum | Änderungen |
|---------|-------|------------|
| **1.0.0** | **2026-12-16** | **Initial (CMakeCraft v0.16.0)** |
