# TestCollect.cmake — Modul-Dokumentation

> **Version:** 1.0.2  
> **Datum:** 2026-12-26  
> **Typ:** ModuleDoc  
> **Status:** In Entwicklung (Pre-Release)  
> **Basiert auf:** ModuleDoc v0.5, master_concept v0.5, guidelines v0.5  
> **Zielgruppe:** Build-System-Entwickler  
> **Sprache:** Deutsch  
> **English:** [TestCollect.md](../../../../en/guide/module/project/TestCollect.md)  
> **Modul:** [`cmake/project/TestCollect.cmake`](../../../../../cmake/project/TestCollect.cmake)  
> **Modul-Version:** 1.1.1

---

## Inhaltsverzeichnis

1. [Übersicht](#1-übersicht)
2. [Abhängigkeiten](#2-abhängigkeiten)
3. [API-Referenz](#3-api-referenz)
4. [Context-Keys](#4-context-keys)
5. [Default-Werte](#5-default-werte)
6. [JSON-Mapping](#6-json-mapping)
7. [Siehe auch](#7-siehe-auch)
8. [Changelog](#changelog)

---

## 1. Übersicht

Das `TestCollect.cmake` Modul **sammelt Test-Daten** aus JSON und speichert sie in einem Context. Es behandelt Default-Werte und Pfad-Konventionen.

### Kernidee

Analog zu ExecutableCollect/LibraryCollect — Trennung von Collect und Create.

### Verantwortlichkeiten

| Bereich | Beschreibung |
|---------|--------------|
| JSON-Parsing | Alle Test-Felder extrahieren |
| Defaults | Framework, Timeout, Labels |
| Konventionen | Pfad-Defaults |

---

## 2. Abhängigkeiten

| Modul | Version | Verwendung |
|-------|---------|------------|
| Context.cmake | 0.5.0 | `ctx_set` |
| Json.cmake | 0.5.0 | Alle `_json_*` Funktionen |
| Debug.cmake | 0.5.0 | `dbg` |

---

## 3. API-Referenz

### 3.1 _collect_test()

Sammelt alle Felder eines Tests aus JSON in einen Context.

```cmake
_collect_test(<TEST_JSON> <CTX>)
```

**Parameter:**

| Parameter | Typ | Pflicht | Beschreibung |
|-----------|-----|---------|--------------|
| `TEST_JSON` | String | ✓ | JSON-String des Tests |
| `CTX` | String | ✓ | Context-Prefix (z.B. `TEST_0`) |

---

## 4. Context-Keys

| Key | Typ | Default | Beschreibung |
|-----|-----|---------|--------------|
| `NAME` | String | — | Test-Name (Pflicht) |
| `DISPLAY_NAME` | String | NAME | Anzeigename |
| `VERSION` | String | Solution-Version | Version |
| `TYPE` | String | "unit" | unit, integration, e2e |
| `FRAMEWORK` | String | "doctest" | Test-Framework |
| `PATH` | Path | `projects/tests/{type}/{name}/src` | Source-Pfad; angegeben, aber leer: E001 |
| `TARGET` | String | "" | Zu testendes Target |
| `DEPENDENCIES` | List | "" | Interne Dependencies |
| `EXTERNALS` | List | "" | Externe Dependencies |
| `EXTERNAL_OPTIONS` | JSON | "{}" | External-Optionen |
| `TIMEOUT` | Int | 60 | Timeout in Sekunden |
| `LABELS` | List | [TYPE] | CTest Labels |
| `PARALLEL` | Bool | TRUE | Parallel ausführbar |
| `DISCOVER` | Bool | FALSE | Jeden Testfall als eigenen CTest-Test anmelden ([TestDiscover](TestDiscover.md)) |
| `SKIP` | Bool | FALSE | Überspringen |
| `PLATFORMS` | List | "" | Plattform-Filter |
| `DEFINES` | List | "" | Präprozessor-Definitionen |
| `COMPILE_OPTIONS` | List | "" | Compiler-Optionen |

---

## 5. Default-Werte

| Konstante | Wert | Beschreibung |
|-----------|------|--------------|
| `_TEST_DEFAULT_TYPE` | "unit" | Standard Test-Typ |
| `_TEST_DEFAULT_FRAMEWORK` | "doctest" | Standard Framework |
| `_TEST_DEFAULT_TIMEOUT` | 60 | Sekunden |
| `_TEST_DEFAULT_PARALLEL` | TRUE | Parallel erlaubt |

---

## 6. JSON-Mapping

### 6.1 Minimale JSON

```json
{
    "name": "CoreLibTests"
}
```

### 6.2 Vollständige JSON

```json
{
    "name": "CoreLibTests",
    "displayName": "Core Library Tests",
    "type": "unit",
    "framework": "doctest",
    "path": "tests/core",
    "target": "CoreLib",
    "dependencies": ["UtilLib"],
    "externals": ["doctest"],
    "timeout": 120,
    "labels": ["unit", "core", "fast"],
    "parallel": true,
    "discover": false,
    "skip": false,
    "platforms": ["windows", "linux"],
    "defines": ["TESTING=1"],
    "compile_options": ["-O0"]
}
```

---

## 7. Siehe auch

- [Tests.cmake](Tests.md) — Ruft _collect_test auf
- [TestCreate.cmake](TestCreate.md) — Verwendet den Context
- [ExecutableCollect.cmake](ExecutableCollect.md) — Analoges Modul

---

## Changelog

| Version | Datum | Änderungen |
|---------|-------|------------|
| **1.0.2** | **2026-12-26** | **CMakeCraft v0.20.0: leerer `path` ist E001; Vorgabepfad mit `{type}` berichtigt** |
| **1.0.1** | **2026-12-16** | **CMakeCraft v0.16.0: Context-Key DISCOVER (`discover`, Default `false`) in §4 und im Beispiel §6.2** |
| **1.0.0** | **2025-12-26** | **Release 1 (aus newCMake übernommen, `2e00db7`)** |
| 0.5.0 | 2025-12-15 | Migration auf Blueprint v0.5.0 |
| 0.1.0 | 2025-12-11 | Initial (Clean Start): Test-Datensammlung |
