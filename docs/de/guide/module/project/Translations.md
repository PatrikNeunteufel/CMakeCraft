# Translations.cmake — Modul-Dokumentation

> **Version:** 1.0.0
> **Datum:** 2026-12-26
> **Typ:** ModuleDoc
> **Status:** Aktiv
> **Basiert auf:** ModuleDoc v0.5
> **Zielgruppe:** Build-System-Entwickler
> **Sprache:** Deutsch
> **English:** [Translations.md](../../../../en/guide/module/project/Translations.md)
> **Modul:** [`cmake/project/Translations.cmake`](../../../../../cmake/project/Translations.cmake)
> **Modul-Version:** 1.0.0
> **Phase:** 14 (Übersetzungen, aufgerufen aus Phase 3, 4, 7 und 8)

---

## Inhaltsverzeichnis

1. [Übersicht](#1-übersicht)
2. [Eintrag in Source.cmake](#2-eintrag-in-sourcecmake)
3. [API-Referenz](#3-api-referenz)
4. [Fehlerbehandlung](#4-fehlerbehandlung)
5. [Im Programm laden](#5-im-programm-laden)
6. [Besonderheiten](#6-besonderheiten)
7. [Siehe auch](#7-siehe-auch)
8. [Changelog](#8-changelog)

---

## 1. Übersicht

Das Modul baut die Qt-Übersetzungen (`.ts`) eines Targets als Ressource ein. Ohne die Liste `<Target>_TRANSLATIONS` tut
es nichts. Es prüft nur die Liste; den Bauschritt selbst legt `_Qt6_configure_translations()` in
[Qt6.cmake](../externals/system/packages/Qt6_cmake.md) an.

```
Source.cmake: <Target>_TRANSLATIONS
     │   SourceCollect.cmake legt die Liste ab
     ▼
_craft_apply_translations()      ← nach den Externals des Targets
     │   prüft E108, E111, E110
     ▼
_Qt6_configure_translations()    ← Qt6.cmake
     │   lrelease: .ts → .qm, rcc: .qm → qrc_i18n.cpp
     ▼
:/i18n/<name>_<Sprache>.qm und :/i18n/qtbase_<Sprache>.qm im Programm
```

---

## 2. Eintrag in Source.cmake

```cmake
set(MyApp_TRANSLATIONS
    "${CMAKE_CURRENT_LIST_DIR}/../translations/myapp_de.ts"
    "${CMAKE_CURRENT_LIST_DIR}/../translations/myapp_pt_BR.ts"
)
```

- Ein relativer Pfad zählt ab dem Ordner der Source.cmake.
- Der Dateiname endet auf die Sprache: `_de`, `_pt_BR`, `_zh_Hant`. Sie kommt aus dem Namen, nicht aus dem Attribut
  `language` in der Datei, weil der Name den Pfad im Programm bestimmt.
- Der Name der Variable ist der volle Target-Name: bei einer App `<App>.Core_TRANSLATIONS`, `<App>_TRANSLATIONS`
  (Runner) und `<App>.<Test>_TRANSLATIONS`.
- Im Modus `glob` (`settings.source.mode`) wird Source.cmake nicht gelesen, dort gibt es keine Übersetzungen.

---

## 3. API-Referenz

### 3.1 _craft_apply_translations()

```cmake
_craft_apply_translations(TARGET_NAME [SOURCE_FROM])
```

| Parameter | Typ | Pflicht | Beschreibung |
|-----------|-----|---------|--------------|
| `TARGET_NAME` | String | ✓ | CMake-Target, seine Externals sind schon angewendet |
| `SOURCE_FROM` | String | — | Executable, dessen Quellen das Target mitübersetzt (`tests[].source_from`) |

Die Übersetzungen des `SOURCE_FROM`-Executables kommen mit, wenn der Test Qt6 linkt. Ohne Qt6 bleiben sie weg.

**Aufrufer:** LibraryCreate.cmake, ExecutableCreate.cmake, AppCreate.cmake (Core, Runner, Tests), TestCreate.cmake.

---

## 4. Fehlerbehandlung

| Code | Bedingung |
|------|-----------|
| E106 | Quellpaket einer Library mit Übersetzungen ([SourcePackage.cmake](SourcePackage.md)) |
| E108 | Datei existiert nicht |
| E110 | Target hat Übersetzungen, linkt Qt6 aber nicht selbst |
| E111 | Dateiname nicht `<name>_<Sprache>.ts`, oder zwei Dateien gleichen Namens |
| E506 | Die Qt-Installation hat kein `lrelease` oder kein `qtbase_<Sprache>.qm` (Qt6.cmake) |

Alle brechen beim Konfigurieren ab.

---

## 5. Im Programm laden

```cpp
QTranslator qtTexts;
QTranslator ownTexts;
if (qtTexts.load(":/i18n/qtbase_de.qm"))  QCoreApplication::installTranslator(&qtTexts);
if (ownTexts.load(":/i18n/myapp_de.qm"))  QCoreApplication::installTranslator(&ownTexts);
```

Steht die Liste an einer **statischen Bibliothek** (auch am Core einer App), lässt der Linker die Ressource sonst weg. Das
Programm ruft deshalb vorher auf, außerhalb eines Namensraums:

```cpp
Q_INIT_RESOURCE(MyApp_Core_i18n);   // <Target>_i18n, aus "MyApp.Core" wird "MyApp_Core"
```

---

## 6. Besonderheiten

- **Unfertige Texte** (`type="unfinished"`) kommen nicht in die `.qm`; das Programm zeigt sie in der Sprache des
  Quelltexts.
- **Texte von Qt selbst** liegen je Sprache einmal bei. Fehlt `qtbase_pt_BR.qm`, gilt `qtbase_pt.qm`; im Programm heißt
  die Datei trotzdem `qtbase_pt_BR.qm`.
- **Gleicher Name in zwei Targets eines Programms:** Beide Ressourcen hätten denselben Pfad, geladen wird nur eine. Das
  prüft das Modul nicht; die Dateien je Target verschieden benennen.
- **`lupdate`** (Texte aus dem Quelltext in die `.ts` übernehmen) ruft CMakeCraft nicht auf.
- Erzeugte Dateien liegen unter `<build>/i18n/<Target>/`.

---

## 7. Siehe auch

- [SourceCollect.cmake](../core/SourceCollect.md) §5.4 — liest die Liste
- [Qt6.cmake](../externals/system/packages/Qt6_cmake.md) §2.6 — Bauschritt
- [Qt6_Integration.md](../../userguides/Qt6_Integration.md) §5.8 — Anleitung
- [ErrorCodes.md](../../references/ErrorCodes.md) — E106, E108, E110, E111, E506
- [Phase14_doc.md](../buildSystemTest/Phase14_doc.md) — Selbsttest

---

## 8. Changelog

| Version | Datum | Änderungen |
|---------|-------|------------|
| **1.0.0** | **2026-12-26** | **Initial (CMakeCraft v0.21.0)** |
