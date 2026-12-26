# phase14.cmake — Modul-Dokumentation

> **Version:** 1.0.0
> **Datum:** 2026-12-26
> **Typ:** ModuleDoc
> **Pfad:** `cmake/buildSystemTest/phase14.cmake`
> **Status:** Stabil
> **Sprache:** Deutsch
> **English:** [Phase14_doc.md](../../../../en/guide/module/buildSystemTest/Phase14_doc.md)

---

## Inhaltsverzeichnis

1. [Übersicht](#1-übersicht)
2. [Tests](#2-tests)
3. [Erfolgs-Flag](#3-erfolgs-flag)
4. [Siehe auch](#4-siehe-auch)
5. [Changelog](#5-changelog)

---

## 1. Übersicht

**Phase 14** testet die Liste `<Target>_TRANSLATIONS` in Source.cmake (seit CMakeCraft v0.21.0): Die `.ts`-Dateien
liegen danach als Ressource im Programm, zusammen mit den Texten von Qt selbst.

| Aspekt | Beschreibung |
|--------|--------------|
| **Zweck** | Fehlercodes falscher Einträge, Texte in jeder Art von Target, geänderte `.ts` validieren |
| **Debug-ID** | `PHASE14_TEST` |
| **Abhängigkeiten** | Translations.cmake, SourceCollect.cmake, Qt6.cmake, SourcePackage.cmake |
| **Demo** | keine Fälle der Demo-Solution; alles läuft in geschachtelten Projekten |
| **Voraussetzung** | Qt6 mit Linguist-Werkzeugen und den Katalogen `de` und `pt_BR`; ohne Qt6 laufen nur E108, E110 und E111 |
| **Dauer** | gemessen 30 s (Ninja, clang) und 80 s (Visual Studio, MSVC) |

Alles wird unter `<build>/phase14/` geschrieben. Die geschachtelten Projekte nutzen Generator, Compiler und Qt dieses
Builds.

---

## 2. Tests

| Test | Prüft |
|------|-------|
| 1 | `_craft_apply_translations()` ist definiert |
| 2 | Falsche Einträge brechen das Konfigurieren ab: kein Qt6 (E110), Datei fehlt (E108), kein `.ts`, keine Sprache im Namen, zwei gleiche Namen (E111), kein `qtbase_xx.qm` (E506) |
| 3 | Quellpaket einer Library mit Übersetzungen bricht ab (E106) |
| 4 | Executable, STATIC-Library, Core, Runner, App-Test und `tests[]` (eigene Dateien und die aus `source_from`): jedes Programm lädt seine Dateien und vergleicht die Texte; `pt_BR` gilt als Ganzes |
| 5 | Eine geänderte `.ts` erreicht das Programm mit dem nächsten Bau |

Nicht geprüft: eine Qt-Installation ohne `lrelease` (von Hand geprobt, E506), Linux und macOS.

---

## 3. Erfolgs-Flag

```cmake
set(PHASE14_TEST_PASSED TRUE CACHE BOOL "Phase 14 Test passed" FORCE)
```

---

## 4. Siehe auch

- [Translations.cmake](../project/Translations.md)
- [Qt6.cmake](../externals/system/packages/Qt6_cmake.md) §2.6

---

## 5. Changelog

| Version | Datum | Änderungen |
|---------|-------|------------|
| **1.0.0** | **2026-12-26** | **Initial (CMakeCraft v0.21.0)** |
