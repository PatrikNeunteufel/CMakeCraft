# Solution Schema — Referenz

> **Version:** 1.1.5  
> **Solution Schema Version:** 1.0  
> **Datum:** 2026-12-26  
> **Typ:** Reference  
> **Status:** Stabil  
> **Zielgruppe:** Alle Entwickler  
> **Sprache:** Deutsch  
> **English:** [Solution_Schema.md](../../../en/guide/references/Solution_Schema.md)

---

## Inhaltsverzeichnis

1. [Übersicht](#1-übersicht)
2. [Konventionen](#2-konventionen)
3. [solution Block](#3-solution-block)
4. [settings Block](#4-settings-block)
5. [externals Block](#5-externals-block)
6. [executables Array](#6-executables-array)
7. [libraries Array](#7-libraries-array)
8. [tests Array](#8-tests-array)
9. [apps Array](#9-apps-array)
10. [documentation Block](#10-documentation-block)
11. [Schnellreferenz](#11-schnellreferenz)
12. [Vollständiges Beispiel](#12-vollständiges-beispiel)
13. [Fehler-Codes](#13-fehler-codes)
14. [Siehe auch](#14-siehe-auch)
15. [Changelog](#15-changelog)

---

## 1. Übersicht

Diese Referenz beschreibt das vollständige Schema der Solution.json für das CMake Architecture Build-System. Die Solution.json ist das Herzstück der deklarativen Konfiguration.

### Root-Level Struktur

```json
{
    "schemaVersion": "1.0",
    "solution": { },
    "settings": { },
    "externalsPolicy": { },
    "externals": { },
    "libraries": [ ],
    "executables": [ ],
    "tests": [ ],
    "apps": [ ],
    "packages": [ ],
    "documentation": { }
}
```

### Block-Übersicht

| Block | Pflicht | Beschreibung |
|-------|---------|--------------|
| `schemaVersion` | ✅ | Version des JSON-Schemas (nur MAJOR.MINOR, sonst E004) |
| `solution` | ✅ | Metadaten (Name, Version, Autoren) |
| `settings` | – | Globale Build-Einstellungen |
| `externalsPolicy` | – | External-Verhalten |
| `externals` | – | Zentrale External-Definitionen |
| `libraries` | – | Interne Libraries |
| `executables` | – | Ausführbare Programme |
| `tests` | – | Test-Targets |
| `apps` | – | App-Container (Core/Runner Separation) |
| `packages` | – | Pakete schnüren: Target `package_<name>` (siehe [Packages.md](Packages.md)) |
| `documentation` | – | Ziel `docs` für die API-Referenz mit der Doxyfile des Projekts (§10) |

---

## 2. Konventionen

### Symbole

| Symbol | Bedeutung |
|--------|-----------|
| ✅ | Pflichtfeld |
| – | Optional / Standard |

### Pfad-Konventionen

Alle Pfade sind relativ zu `CMAKE_SOURCE_DIR` (Projekt-Root).

Ohne `path` gilt bei Libraries, Executables, Tests und Apps der Vorgabepfad. Ein leerer `path` ist ein Fehler (E001);
das Projekt-Root heißt `"."`.

### Typen

Listen, Objekte und Pfade müssen ihren Typ haben, sonst bricht das Konfigurieren mit E004 ab, und die Meldung nennt die
Stelle: `libraries[1].dependencies must be an array, got string`. Eine Liste mit einem Wert ist also `["CoreLib"]`. `null`
ist ein falscher Typ. Unbekannte Felder sind erlaubt und werden nicht gemeldet.

### Umgebungsvariablen

Syntax: `${VAR_NAME}` wird zu `$ENV{VAR_NAME}` expandiert.

```json
"hint": "${QT_ROOT}"        // → C:/Qt/6.10.1/msvc2022_64
"hint": "${HOME}/Qt/6.10.1" // → /home/user/Qt/6.10.1
```

---

## 3. solution Block

```json
"solution": {
    "name": "MySolution",
    "version": "1.0.0",
    "description": "Beschreibung",
    "authors": ["Name"]
}
```

| Feld | Pflicht | Typ | Beschreibung |
|------|---------|-----|--------------|
| `name` | ✅ | string | Projektname (→ PROJECT_NAME) |
| `version` | ✅ | string | Semantische Version (MAJOR.MINOR.PATCH) |
| `description` | – | string | Beschreibung für IDEs/Dokumentation |
| `authors` | – | string[] | Autoren-Liste |

---

## 4. settings Block

```json
"settings": {
    "standards": {
        "cxx_standard": 20,
        "cxx_standard_required": true,
        "cxx_extensions": false
    },
    "defaults": {
        "library_type": "STATIC",
        "executable_type": "CONSOLE"
    },
    "sources": {
        "mode": "auto"
    },
    "msvc": {
        "parallel_compile": 8
    }
}
```

### 4.1 standards

| Feld | Default | Beschreibung |
|------|---------|--------------|
| `cxx_standard` | 20 | C++ Standard (11, 14, 17, 20, 23) |
| `cxx_standard_required` | true | Standard erzwingen |
| `cxx_extensions` | false | Compiler-Erweiterungen |

### 4.2 defaults

| Feld | Default | Beschreibung |
|------|---------|--------------|
| `library_type` | `"STATIC"` | Standard Library-Typ; ungültiger Wert: E004 |
| `executable_type` | `"CONSOLE"` | Standard Executable-Typ |

### 4.3 sources

| Feld | Default | Beschreibung |
|------|---------|--------------|
| `mode` | `"explicit"` | Source-Collection (`explicit`, `glob`, `auto`); ein anderer Wert bricht seit v0.18.0 mit E004 ab |

### 4.4 msvc

Einstellungen, die nur der MSVC-Compiler (`cl.exe`) sieht — clang-cl, Clang und GCC bleiben
unberührt. Seit CMakeCraft v0.12.0.

| Feld | Default | Beschreibung |
|------|---------|--------------|
| `parallel_compile` | 8 | Zahl paralleler Compiler-Prozesse je Ziel (`/MP<n>`). `0` oder `1` = aus. Ganze Zahl ≥ 0, sonst E004 |

`parallel_compile` gilt für jedes Ziel, das CMakeCraft erzeugt: libraries, executables, apps
(Core, Runner und `tests.targets[]`) und tests. Ein Feld je Ziel gibt es nicht. Wirkung hat
`/MP` unter den Visual-Studio-Generatoren: MSBuild kompiliert die Dateien eines Ziels sonst
nacheinander auf einem Kern. Ninja startet ohnehin je Datei einen eigenen Compiler.
Verträgt ein Ziel `/MP` nicht (`#import`, `/Gm`), schaltet `"parallel_compile": 0` es für die
Solution ab.

---

## 5. externals Block

Der zentrale Ort für alle External-Definitionen.

### 5.1 External-Typen

| Typ | Erkennungsmerkmal | Beschreibung |
|-----|-------------------|--------------|
| **Local** | `path` Feld | Vorkompilierte Bibliotheken in `externals/` |
| **Fetched** | `git` Feld | Via Git geklont |
| **System** | `system: true` | Große externe Installationen (Qt6, Boost) via find_package() |
| **Archive** | `archive: true` | Fertiges Paket in gepinnter Version (Archiv mit Prüfsumme) |

> **Typ-Priorität:** `system` → `git` → `path` → `archive`

### 5.2 Local Externals
```json
"externals": {
    "bass": {
        "path": "externals/bass"
    }
}
```

| Feld | Pflicht | Beschreibung |
|------|---------|--------------|
| `path` | ✅ | Pfad relativ zu CMAKE_SOURCE_DIR |
| `include` | — | Pfad zur Include.cmake (optional) |

#### Include.cmake Convention

**Default-Pfad (Convention over Configuration):**

```markdown
cmake/externals/includes/{name}/Include.cmake
```
Wobei `{name}` der External-Schlüssel ist (z.B. `bass`, `lua54`).

**Beispiele:**

| External | Convention-Pfad |
|----------|-----------------|
| `"bass": {...}` | `cmake/externals/includes/bass/Include.cmake` |
| `"lua54": {...}` | `cmake/externals/includes/lua54/Include.cmake` |
| `"doctest": {...}` | `cmake/externals/includes/doctest/Include.cmake` |

**Custom Include (optional):**

Nur verwenden wenn vom Default abgewichen werden muss:
```json
"externals": {
    "mylib": {
        "path": "externals/mylib",
        "include": "cmake/custom/mylib_special.cmake"
    }
}
```

> **Empfehlung:** Immer die Convention verwenden. Das `include` Feld nur für Sonderfälle.

### 5.3 Fetched Externals

```json
"externals": {
    "spdlog": {
        "git": "https://github.com/gabime/spdlog.git",
        "tag": "v1.12.0",
        "shallow": true,
        "cmakeSupport": true
    }
}
```

| Feld | Pflicht | Beschreibung |
|------|---------|--------------|
| `git` | ✅ | Repository-URL |
| `tag` | – | Git Tag oder Branch |
| `commit` | – | Spezifischer Commit-Hash |
| `shallow` | – | Shallow Clone (Default: true) |
| `cmakeSupport` | – | Hat CMakeLists.txt (Default: true) |
| `hooks.preFetch` | – | Pfad zu PreFetch Hook (Objekt `hooks`, relativ zu CMAKE_SOURCE_DIR) |
| `hooks.postFetch` | – | Pfad zu PostFetch Hook (Objekt `hooks`, relativ zu CMAKE_SOURCE_DIR) |
| `hook` | – | Hook-Wiederverwendung |

### 5.4 System Externals (Phase 9)

Für große, extern installierte Bibliotheken wie Qt6, Boost, OpenCV.

**Keine lokale Kopie nötig** – nutzt `find_package()` direkt.

```json
"externals": {
    "qt6": {
        "system": true,
        "package": "Qt6",
        "version": "6.5.0",
        "components": ["Core", "Widgets", "Gui", "OpenGL"],
        "hints": ["${QT_ROOT}", "C:/Qt/6.10.1/msvc2022_64"],
        "backup": "E:/Backup/Qt/6.10.1/msvc2022_64",
        "required": true
    }
}
```

| Feld | Pflicht | Typ | Beschreibung |
|------|---------|-----|--------------|
| `system` | ✅ | boolean | Muss `true` sein |
| `package` | ✅ | string | Name für find_package() (z.B. "Qt6", "Boost") |
| `version` | – | string | Mindestversion, unverändert an find_package() gereicht (z.B. "6.5.0"; kein Vergleichsoperator) |
| `components` | – | string[] | find_package() COMPONENTS |
| `hints` | – | string[] | Zusätzliche Suchpfade |
| `backup` | – | string | Fallback-Pfad (löst W501 aus) |
| `required` | – | boolean | Paket muss gefunden werden, sonst E503/E504/E505 (Default: true); `find_package()` läuft immer ohne `REQUIRED` |

#### Pfad-Auflösung (Reihenfolge)

1. **Umgebungsvariablen:** `Qt6_ROOT`, `QT_ROOT`, `Qt6_DIR`, etc.
2. **hints[]** aus Solution.json (mit `${VAR}` Expansion)
3. **Standard-Pfade** aus Package-Hook (plattformspezifisch)
4. **backup** Pfad (mit W501 Warnung)
5. **find_package() Default** (CMake-eigene Suche)

#### Package-Hooks

Optionale plattformspezifische Konfiguration in:
```
cmake/externals/system/packages/{Package}.cmake
```

Vordefinierte Hooks:
- `Qt6.cmake` – Standard-Installationspfade, AUTOMOC/AUTOUIC/AUTORCC, windeployqt
- `Boost.cmake` – Standard-Pfade, MSVC auto-linking Deaktivierung

#### Migration von Local zu System

**Vorher (Workaround mit leerem Ordner):**
```json
"qt6": {
    "path": "externals/qt6",
    "options": { "hint": "${QT_ROOT}" }
}
```

**Nachher (kein lokaler Ordner nötig):**
```json
"qt6": {
    "system": true,
    "package": "Qt6",
    "hints": ["${QT_ROOT}"]
}
```

### 5.5 cmakeSupport Flag

| Wert | Bedeutung | Hook-Anforderung |
|------|-----------|------------------|
| `true` (default) | External hat CMakeLists.txt | PostFetch optional |
| `false` | Kein CMakeLists.txt | PostFetch **PFLICHT** |

### 5.6 hook Feld (Hook-Wiederverwendung)

```json
"externals": {
    "imgui": {
        "git": "https://github.com/ocornut/imgui.git",
        "tag": "v1.91.6",
        "cmakeSupport": false
    },
    "imgui_docking": {
        "git": "https://github.com/ocornut/imgui.git",
        "tag": "v1.91.6-docking",
        "cmakeSupport": false,
        "hook": "imgui"
    }
}
```

| External | Hook-Datei | `HOOK_EXTERNAL_NAME` | Target |
|----------|------------|----------------------|--------|
| `imgui` | `imgui.cmake` | `"imgui"` | `imgui` |
| `imgui_docking` | `imgui.cmake` | `"imgui_docking"` | `imgui_docking` |

---

### 5.7 Gemeinsame Felder (alle Typen)

Diese Felder funktionieren für Local, Fetched und System Externals:

| Feld | Typ | Default | Beschreibung |
|------|-----|---------|--------------|
| `skip` | bool | `false` | External überspringen (nicht laden) |

#### skip (External deaktivieren)

Mit `skip: true` kann ein External vorbereitet werden, ohne es zu laden:

```json
"externals": {
    "bass": {
        "path": "externals/bass"
    },
    "future_feature": {
        "git": "https://github.com/example/future.git",
        "tag": "v1.0.0",
        "skip": true
    },
    "optional_qt": {
        "system": true,
        "package": "Qt6",
        "components": ["Core", "Widgets"],
        "skip": true
    }
}
```

**Verhalten:**
- External wird nicht geladen (kein FetchContent, kein find_package, kein Include)
- Wird trotzdem im externals-Block validiert
- **FATAL ERROR (E013)** wenn ein geskipptes External von einem Target verwendet wird

**Anwendungsfälle:**
- Externals für spätere Features vorbereiten
- Optionale Abhängigkeiten temporär deaktivieren
- Platform-spezifische Externals (manuell oder via Preset)

---

### 5.8 Archive Externals (seit v0.10.0)

Ein fertiges Paket (Köpfe, Laufzeitdateien, Werkzeuge) in gepinnter Version. Es wird nichts
gelinkt: Targets bekommen einen Include-Pfad, ein Define und — Executables — die Laufzeitdateien
neben die Exe.

```json
"externals": {
    "sichttest": {
        "archive": true,
        "pin": "sichttest.pin",
        "platforms": ["windows"],
        "include_dirs": ["include"],
        "define": "SICHTTEST_VORHANDEN",
        "runtime": { "files": ["bin/SichttestSteuerung1.dll"], "dirs": ["sichttest"] }
    }
}
```

| Feld | Pflicht | Typ | Beschreibung |
|------|---------|-----|--------------|
| `archive` | ✅ | boolean | Muss `true` sein |
| `pin` | ✅ | string | Pin-Datei (Version, Adresse, Prüfsumme, Fallback-Pfade) |
| `platforms` | – | string[] | Plattform-Filter; sonst fehlt das External ohne Warnung |
| `include_dirs` | – | string[] | Include-Ordner im Paket |
| `define` | – | string | Define `<Name>=1` am Target |
| `runtime` | – | object | `files` und `dirs`, die neben jede Exe kopiert werden (bei jedem Bau, über das Ziel `<Exe>_deploy_<External>`) |

Je Target abschaltbar: `"external_options": { "sichttest": { "runtime": false } }`.
Lässt sich das Paket nicht beziehen, gibt es W304 und die Targets bauen ohne es.

Pin-Datei, Reihenfolge der Quellen und der Block `packages` zum Schnüren:
[Packages.md](Packages.md).

---

## 6. executables Array

```json
"executables": [
    {
        "name": "MyApp",
        "displayName": "My Application",
        "version": "1.0.0",
        "type": "GUI",
        "path": "projects/apps/MyApp/src",
        "skip": false,
        "dependencies": ["CoreLib"],
        "externals": ["qt6", "spdlog"],
        "external_options": {
            "bass": { "BASS_FLAC": true }
        }
    }
]
```

### 6.1 Pflichtfelder

| Feld | Beschreibung |
|------|--------------|
| `name` | Eindeutiger Target-Name |

### 6.2 Optionale Felder

| Feld | Default | Beschreibung |
|------|---------|--------------|
| `displayName` | `name` | Anzeigename |
| `version` | Solution-Version | Executable-Version |
| `type` | `CONSOLE` | `CONSOLE`, `GUI`, `WORKER` |
| `path` | `projects/exec/{name}/src` | Source-Verzeichnis |
| `skip` | `false` | Build überspringen |
| `pch` | – | Precompiled Headers Config (siehe [§ 6.5](#65-pch-object-precompiled-headers)) |
| `dependencies` | `[]` | Interne Libraries |
| `externals` | `[]` | External-Referenzen |
| `external_options` | `{}` | Per-External Options |
| `platforms` | `[]` (alle) | Plattform-Filter |
| `defines` | `[]` | Preprocessor-Definitionen; `{version}` wird durch die Version des Targets ersetzt |
| `compile_options` | `[]` | Compiler-Flags |
| `link_options` | `[]` | Linker-Flags |

### 6.3 type Werte

| Typ | Windows | macOS | Linux |
|-----|---------|-------|-------|
| `CONSOLE` | Normal | Normal | Normal |
| `GUI` | WIN32 | MACOSX_BUNDLE | Normal |
| `WORKER` | Normal | Normal | Normal |

### 6.4 external_options

Per-Target Options für Externals:

```json
"external_options": {
    "bass": {
        "BASS_FLAC": true,
        "BASS_FX": true
    }
}
```

### 6.5 pch Object (Precompiled Headers)

```json
"pch": {
    "enabled": true,
    "header": "stdafx.h",
    "path": "common/pch"
}
```

| Feld | Default | Beschreibung |
|------|---------|--------------|
| `enabled` | `false` | PCH aktivieren |
| `header` | `pch.h` | Name der PCH-Datei |
| `path` | – | Custom-Pfad (relativ zu `projects/`) |

**Aktivierung (implizit):**

PCH wird automatisch aktiviert wenn:
- `enabled: true` explizit gesetzt ist, ODER
- `header` angegeben ist und `enabled` nicht `false`, ODER
- `path` angegeben ist und `enabled` nicht `false`

**Suchpfad-Priorität** (wenn `path` nicht angegeben):

| Priorität | Pfad |
|-----------|------|
| 1 | `{target-path}/pch/{header}` |
| 2 | `{target-path}/src/{header}` |
| 3 | `{target-path}/{header}` |

Wenn `path` angegeben: `projects/{path}/{header}`

---

## 7. libraries Array

```json
"libraries": [
    {
        "name": "CoreLib",
        "version": "1.0.0",
        "type": "STATIC",
        "path": "projects/libs/CoreLib/src",
        "public_headers": "projects/libs/CoreLib/include",
        "dependencies": ["UtilsLib"],
        "externals": ["bass"],
        "external_options": {
            "bass": {
                "BASS_FLAC": true
            }
        }
    }
]
```

| Feld | Default | Beschreibung |
|------|---------|--------------|
| `name` | ✅ Pflicht | Target-Name |
| `version` | Solution-Version | Library-Version |
| `type` | Settings-Default | `STATIC`, `SHARED`, `INTERFACE` |
| `path` | Convention | Source-Verzeichnis |
| `public_headers` | – | Public Include-Verzeichnis |
| `output_name` | Target-Name | Dateiname ohne Endung (seit v0.10.0) |
| `defines` | `[]` | Preprocessor-Definitionen; `{version}` wird durch die Version des Targets ersetzt (seit v0.10.0) |
| `compile_options` | `[]` | Compiler-Flags dieser Library (PRIVATE), nur `STATIC`/`SHARED`; bei `INTERFACE` Fehler E105 (seit v0.14.0) |
| `platform` | – (alle) | Plattform-Filter: `windows`, `linux`, `macos`, `unix` |
| `dependencies` | `[]` | Andere Libraries (Abhängigkeiten) |
| `externals` | `[]` | Externe Abhängigkeiten |
| `external_options` | `{}` | Per-External Options |
| `pch` | – | Precompiled Headers Config (siehe [§ 6.5](#65-pch-object-precompiled-headers)) |

### compile_options (seit v0.14.0)

Die Flags gelten **PRIVATE** für die Übersetzung der Library, nicht für ihre Nutzer. Sie
stehen **nach** den Vorgaben von CMakeCraft (Warnungen, `apply_compiler_options`), damit ein
Flag der Library eine Vorgabe überstimmt — bei MSVC gewinnt das spätere `/fp:`. Generator
Expressions gehen durch wie bei den App-Tests (§9.8); so schreibt man Flags je Compiler:

```json
"compile_options": [
    "$<$<CXX_COMPILER_ID:MSVC>:/fp:precise>",
    "$<$<CXX_COMPILER_ID:Clang,AppleClang,GNU>:-ffp-contract=off>",
    "$<$<CXX_COMPILER_ID:Clang,AppleClang,GNU>:-fno-fast-math>"
]
```

Eine `INTERFACE`-Library hat keine eigene Übersetzung; `compile_options` dort ist ein
Konfigurationsfehler (**E105**), nicht still übergangen. Ein Quellpaket der Library
([Packages.md](Packages.md) §2.5) schreibt die Flags wörtlich in sein `CMakeLists.txt`.

---

## 8. tests Array

### 8.1 Grundstruktur

```json
"tests": [
    {
        "name": "CoreLib_UnitTests",
        "displayName": "CoreLib Unit Tests",
        "type": "unit",
        "framework": "doctest",
        "dependencies": ["CoreLib"],
        "externals": ["doctest"],
        "timeout": 30,
        "labels": ["unit", "core", "fast"],
        "parallel": true
    }
]
```

### 8.2 Pflichtfelder

| Feld | Typ | Beschreibung |
|------|-----|--------------|
| `name` | string | Eindeutiger Test-Target-Name |

### 8.3 Optionale Felder

| Feld | Typ | Default | Beschreibung |
|------|-----|---------|--------------|
| `displayName` | string | `name` | Anzeigename |
| `version` | string | Solution-Version | Test-Version |
| `type` | string | `"unit"` | Test-Typ |
| `framework` | string | `"doctest"` | Test-Framework |
| `path` | string | Convention | Source-Verzeichnis |
| `target` | string | – | Zu testendes Target; wird eingelesen, hat aber keine Wirkung. Gelinkt wird über `dependencies` |
| `dependencies` | string[] | `[]` | Interne Libraries |
| `externals` | string[] | `[]` | Externe Libraries |
| `external_options` | object | `{}` | Per-External Options |
| `timeout` | int | 60 | Timeout in Sekunden |
| `labels` | string[] | `[type]` | CTest Labels |
| `parallel` | bool | true | Parallel ausführbar |
| `discover` | bool | false | Jeden Testfall als eigenen CTest-Test anmelden (§8.8, seit v0.16.0) |
| `skip` | bool | false | Test überspringen |
| `source_from` | string | – | Sources von Executable übernehmen |
| `exclude_sources` | string[] | `[]` | Auszuschließende Sources |

### 8.4 Test-Typen

| Typ | Beschreibung | Empfohlene Labels |
|-----|--------------|-------------------|
| `unit` | Einzelne Funktionen/Klassen testen | `fast`, `isolated` |
| `integration` | Komponenten-Zusammenspiel | `slow`, `database` |
| `system` | Gesamtsystem (End-to-End) | `e2e`, `slow` |
| `performance` | Benchmarks, Performance-Tests | `benchmark`, `slow` |
| `smoke` | Schnelle Basis-Tests | `fast`, `critical` |

### 8.5 Unterstützte Frameworks

| Framework | External-Name | Beschreibung |
|-----------|---------------|--------------|
| `doctest` | `doctest` | Schnell, Header-only, ideal für Unit Tests |
| `googletest` | `googletest` | Feature-reich, Mocking (GMock) |
| `catch2` | `catch2` | BDD-Style, Sections, Benchmarks |

### 8.6 source_from (Executable-Sources testen)

Für Tests die Module aus einem Executable testen (ohne dessen main):

```json
"tests": [
    {
        "name": "MyApp_ModuleY_Tests",
        "type": "unit",
        "framework": "doctest",
        "source_from": "MyApp",
        "exclude_sources": ["main.cpp"],
        "externals": ["doctest"]
    }
]
```

### 8.7 CTest-Integration

```bash
# Alle Tests ausführen
ctest --test-dir build

# Nach Label filtern
ctest -L unit        # Nur Unit Tests
ctest -L fast        # Nur schnelle Tests
ctest -LE slow       # Keine langsamen Tests

# Parallel ausführen
ctest -j8            # 8 parallele Jobs
```

### 8.8 discover (Testfälle einzeln anmelden)

> **Seit:** CMakeCraft v0.16.0 · Modul: `cmake/project/TestDiscover.cmake`

Ohne das Feld meldet CMakeCraft je Test-Target **einen** CTest-Test an. Mit `"discover": true` wird jeder Testfall
des Targets ein eigener CTest-Test. Das Feld gilt in `tests[]` und in `apps[].tests.targets[]` (§9.8), für alle
drei Frameworks.

```json
{
    "name": "Sim_Tests",
    "type": "unit",
    "framework": "catch2",
    "timeout": 60,
    "labels": ["unit", "sim"],
    "discover": true
}
```

| Aspekt | Verhalten |
|--------|-----------|
| Name | `<Target>: <Fall>`, etwa `Sim_Tests: Bremsweg bei Nässe`. `ctest -R Sim_Tests` wählt alle Fälle des Targets |
| `timeout` | gilt **je Fall** |
| `labels` | trägt jeder Fall (App-Tests zusätzlich den App-Namen) |
| `parallel: false` | `RUN_SERIAL` je Fall |
| Catch2 `SKIP` | `SKIP_RETURN_CODE 4`: ein Fall, der sich mit `SKIP` verabschiedet, zählt als übersprungen |
| Verborgene Fälle | Catch2-Fälle mit `[.]` werden nicht angemeldet |
| Arbeitsverzeichnis | Build-Verzeichnis, wie ohne `discover` |
| Sonderzeichen im Namen | Fälle mit `;`, `,` oder `[` im Namen werden unzerteilt angemeldet und tragen Labels und `timeout` (seit v0.16.1; in v0.16.0 verloren Namen mit `;` beides) |

**Wann die Fälle gelistet werden:** erst wenn ctest startet (Discovery-Modus `PRE_TEST`), für jede Konfiguration
getrennt und erneut nur, wenn die Exe neuer ist als die Liste. Unter Generatoren mit mehreren Konfigurationen
(Visual Studio, Ninja Multi-Config) braucht ctest deshalb `-C <Konfiguration>`; ohne `-C` listet es keine Fälle.

**Platzhalter:** Ist die Exe nicht gebaut, steht `<Target>_NOT_BUILT` in der Liste; listet die Exe keinen Fall,
`<Target>_NO_TESTS`. Beide schlagen fehl und tragen die Labels des Eintrags, damit `ctest -L <Label>` ein fehlendes
Target nicht verschweigt.

**Was das External mitbringen muss:** nichts über das Framework hinaus. catch2- und doctest-Fälle listet CMakeCraft
selbst auf (`--list-tests` bzw. `--list-test-cases`, `cmake/project/TestDiscoverList.cmake`) und schreibt Name und
Eigenschaften jedes Falls zusammen; googletest geht über `gtest_discover_tests` des CMake-Moduls `GoogleTest`.
`Catch.cmake` und `doctestAddTests.cmake` werden seit v0.16.1 nicht gebraucht (v0.16.0 verlangte sie und brach
sonst mit E307 ab).

**Wann es sich lohnt:** wenn einzelne Fälle lange laufen und eine eigene Grenze brauchen, oder um zu sehen, welcher
Fall hängt. Jeder Fall startet die Exe neu; bei teurer Initialisierung je Prozess wird der ganze Lauf langsamer.

---
## 9. apps Array

Das `apps` Array definiert App-Container mit Core/Runner Separation für maximale Testbarkeit.

### 9.1 Grundstruktur

```json
"apps": [
    {
        "name": "MyVisualizer",
        "displayName": "My Visualizer",
        "version": "1.0.0",
        "description": "Audio visualization application",
        "skip": false,
        
        "core": {
            "dependencies": ["CoreLib"],
            "externals": ["bass"],
            "external_options": {
                "bass": { "BASS_FLAC": true }
            }
        },
        
        "runner": {
            "type": "GUI",
            "externals": ["glad", "glfw"],
            "external_options": {
                "glad": { "GLAD_DEBUG": true }
            }
        },
        
        "pch": {
            "enabled": true,
            "header": "pch.h"
        },
        
        "tests": {
            "skip": false,
            "framework": "doctest",
            "targets": [
                {
                    "name": "UnitTests",
                    "type": "unit",
                    "skip": false,
                    "path": "tests/unit/UnitTests",
                    "timeout": 30,
                    "labels": ["unit", "fast"],
                    "parallel": true
                }
            ]
        },
        
        "platforms": ["windows", "linux", "macos"]
    }
]
```

### 9.2 Pflichtfelder

| Feld | Typ | Beschreibung |
|------|-----|--------------|
| `name` | string | Eindeutiger App-Name (Präfix für alle Targets) |

### 9.3 Optionale Felder (Root)

| Feld | Typ | Default | Beschreibung |
|------|-----|---------|--------------|
| `displayName` | string | `name` | Anzeigename |
| `version` | string | Solution-Version | App-Version |
| `description` | string | `""` | Beschreibung |
| `skip` | bool | `false` | Gesamte App überspringen |
| `path` | string | `projects/apps/{name}` | Pfad zum App-Verzeichnis |
| `core` | object | `{}` | Core-Library Konfiguration |
| `runner` | object | `{}` | Runner-Executable Konfiguration |
| `pch` | object | `{}` | Precompiled Header Konfiguration |
| `tests` | object | `{}` | Test-Konfiguration |
| `platforms` | string[] | `[]` | Plattform-Filter |

### 9.4 core Object

Konfiguriert die Core-Library (`{AppName}.Core`).

```json
"core": {
    "dependencies": ["CoreLib", "UtilsLib"],
    "externals": ["bass", "lua54"],
    "external_options": {
        "bass": {
            "BASS_FLAC": true
        }
    }
}
```

| Feld | Typ | Default | Beschreibung |
|------|-----|---------|--------------|
| `dependencies` | string[] | `[]` | Interne Libraries (aus `libraries[]`) |
| `externals` | string[] | `[]` | Externe Abhängigkeiten |
| `external_options` | object | `{}` | Per-External Options |

### 9.5 runner Object

Konfiguriert das Runner-Executable (`{AppName}`).

```json
"runner": {
    "type": "GUI",
    "externals": ["glad", "glfw"],
    "external_options": {
        "glad": {
            "GLAD_DEBUG": true
        }
    }
}
```

| Feld | Typ | Default | Beschreibung |
|------|-----|---------|--------------|
| `type` | string | `"CONSOLE"` | Executable-Typ (`GUI` / `CONSOLE`) |
| `externals` | string[] | `[]` | Runner-spezifische Externals |
| `external_options` | object | `{}` | Per-External Options |

**runner.type:**

| Typ | Windows | Linux/macOS |
|-----|---------|-------------|
| `GUI` | `WinMain` (kein Konsolenfenster) | `main` |
| `CONSOLE` | `main` (mit Konsole) | `main` |

### 9.6 pch Object

Konfiguriert Precompiled Header.

```json
"pch": {
    "enabled": true,
    "header": "pch.h"
}
```

| Feld | Typ | Default | Beschreibung |
|------|-----|---------|--------------|
| `enabled` | bool | `false` | PCH aktivieren |
| `header` | string | `"pch.h"` | PCH-Header Dateiname |

**PCH-Geltungsbereich:**
- Core (`src/`): Verwendet PCH wenn aktiviert
- Runner (`main/`): Verwendet PCH NICHT
- Tests: Verwenden PCH NICHT

### 9.7 tests Object

Konfiguriert App-Tests mit flexiblem targets[] Array.

```json
"tests": {
    "skip": false,
    "framework": "doctest",
    "targets": [ ... ]
}
```

| Feld | Typ | Default | Beschreibung |
|------|-----|---------|--------------|
| `skip` | bool | `false` | **Alle Tests dieser App überspringen** |
| `framework` | string | — | Default-Framework für alle Tests |
| `targets` | array | `[]` | Test-Target Definitionen |

### 9.8 tests.targets[] Object

Jedes Element definiert ein Test-Target.

```json
{
    "name": "UnitTests",
    "type": "unit",
    "skip": false,
    "path": "tests/unit/UnitTests",
    "framework": "doctest",
    "timeout": 30,
    "labels": ["unit", "fast"],
    "dependencies": ["CoreLib"],
    "externals": ["bass"],
    "external_options": {
        "bass": { "BASS_MIX": true }
    },
    "parallel": true
}
```

| Feld | Typ | Pflicht | Default | Beschreibung |
|------|-----|---------|---------|--------------|
| `name` | string | ✅ | — | Target-Name (→ `{AppName}.{name}`) |
| `type` | string | ✅ | — | Test-Typ |
| `skip` | bool | — | `false` | **Diesen Test überspringen** |
| `path` | string | — | `tests/{type}/{name}` | Pfad relativ zum App-Verzeichnis |
| `framework` | string | — | `tests.framework` | Test-Framework |
| `timeout` | number | — | Typ-abhängig | CTest Timeout (Sekunden) |
| `labels` | string[] | — | Typ-abhängig | CTest Labels |
| `dependencies` | string[] | — | `[]` | Interne Libraries (direkt gelinkt, zusätzlich zu `{AppName}.Core`) |
| `externals` | string[] | — | `[]` | Zusätzliche Externals |
| `external_options` | object | — | `{}` | Per-External Options für die Einträge in `externals` |
| `compile_options` | string[] | — | `[]` | Compiler-Flags nur für dieses Test-Target (PRIVATE) |
| `parallel` | bool | — | Typ-abhängig | Parallele Ausführung |
| `discover` | bool | — | `false` | Jeden Testfall als eigenen CTest-Test anmelden (§8.8, seit v0.16.0) |

`external_options` wirkt nur auf Externals, die in `externals` desselben Test-Targets stehen.
Das Test-Framework (`framework`) wird immer ohne Optionen angewandt — ein Eintrag wie
`external_options.doctest` bleibt ohne Wirkung.

`compile_options` gilt für jeden Compiler, mit dem das Projekt baut. Ein Flag, das nur einer
versteht, steht in einer Generator Expression:

```json
"compile_options": [ "$<$<CXX_COMPILER_ID:MSVC>:/bigobj>" ]
```

### 9.9 Test-Typen und Defaults

| Typ | Default Timeout | Default Parallel | Default Labels |
|-----|-----------------|------------------|----------------|
| `unit` | 30s | true | `["unit", "fast"]` |
| `integration` | 120s | true | `["integration"]` |
| `performance` | 300s | false | `["performance", "benchmark"]` |
| `system` | 180s | false | `["system", "e2e", "slow"]` |
| `smoke` | 10s | true | `["smoke", "critical", "fast"]` |
| `fuzz` | 60s | false | `["fuzz", "security"]` |
| `security` | 120s | false | `["security"]` |
| `ui` | 180s | false | `["ui", "slow"]` |
| `api` | 60s | true | `["api", "integration"]` |
| *(unbekannt)* | 60s | true | `["{type}"]` |

### 9.10 Skip-Logik

| `tests.skip` | `targets[].skip` | Ergebnis |
|--------------|------------------|----------|
| `true` | egal | Test übersprungen |
| `false`/fehlt | `true` | Test übersprungen |
| `false`/fehlt | `false`/fehlt | Test wird erstellt |

**Globales Skip hat Vorrang** — wenn `tests.skip: true`, werden alle Tests übersprungen.

### 9.11 Generierte Targets

Für jede App werden folgende CMake Targets erstellt:

| Target | Typ | Beschreibung |
|--------|-----|--------------|
| `{AppName}.Core` | STATIC Library | Business-Logik (include/ + src/) |
| `{AppName}` | Executable | Entry Point (main/) |
| `{AppName}.{TestName}` | Executable | Test (für jedes Target in tests.targets[]) |

**Beispiel:**

```
MyVisualizer.Core              ← STATIC Library
MyVisualizer                   ← GUI Executable
MyVisualizer.UnitTests         ← Test Executable
MyVisualizer.IntegrationTests  ← Test Executable
```

### 9.12 Ordnerstruktur

```
projects/apps/{AppName}/
├── include/                    # Öffentliche Header → {AppName}.Core
│   ├── Source.cmake
│   └── *.hpp
├── src/                        # Implementierung → {AppName}.Core
│   ├── Source.cmake
│   └── *.cpp
├── main/                       # Entry Point → {AppName}
│   ├── Source.cmake
│   └── main.cpp
├── pch/                        # Precompiled Header
│   └── pch.h
└── tests/
    └── {type}/
        └── {TestName}/         # → {AppName}.{TestName}
            ├── Source.cmake
            ├── test_main.cpp
            └── test_*.cpp
```

### 9.13 Vollständiges Beispiel

```json
{
    "apps": [
        {
            "name": "MyVisualizer",
            "displayName": "My Visualizer",
            "version": "0.1.0",
            
            "core": {
                "externals": ["bass"]
            },
            
            "runner": {
                "type": "GUI",
                "externals": ["glad", "glfw"]
            },
            
            "pch": {
                "enabled": true
            },
            
            "tests": {
                "framework": "doctest",
                "targets": [
                    {
                        "name": "UnitTests",
                        "type": "unit",
                        "path": "tests/unit/UnitTests"
                    },
                    {
                        "name": "IntegrationTests",
                        "type": "integration",
                        "path": "tests/integration/IntegrationTests",
                        "externals": ["bass"]
                    },
                    {
                        "name": "Benchmarks",
                        "type": "performance",
                        "skip": true
                    }
                ]
            }
        },
        {
            "name": "DemoPlayer",
            "tests": {
                "skip": true,
                "framework": "doctest",
                "targets": [
                    { "name": "UnitTests", "type": "unit" }
                ]
            }
        }
    ]
}
```

---

## 10. documentation Block

> **Seit:** CMakeCraft v0.15.0 · Modul: `cmake/project/Documentation.cmake`

Der optionale Block legt ein Bauziel für die API-Referenz an. Doxygen läuft mit der **Doxyfile des Projekts**; CMakeCraft übergibt sie unverändert und erzeugt keine eigene Konfiguration.

```json
"documentation": {
    "doxygen": {
        "doxyfile": "Doxyfile",
        "target": "docs"
    }
}
```

### 10.1 Felder von documentation.doxygen

| Feld | Pflicht | Default | Beschreibung |
|------|---------|---------|--------------|
| `doxyfile` | ✅ | – | Pfad der Doxyfile, relativ zum Projekt-Root (`CMAKE_SOURCE_DIR`) |
| `target` | – | `docs` | Name des Bauziels |

### 10.2 Verhalten

- **Arbeitsverzeichnis ist der Projekt-Root.** Relative Pfade der Doxyfile (`INPUT`, `OUTPUT_DIRECTORY`, `USE_MDFILE_AS_MAINPAGE` …) gelten wie bei `doxygen <doxyfile>` aus dem Root.
- **Nicht Teil von `ALL`.** Gebaut wird das Ziel ausdrücklich: `cmake --build <build> --target docs`. Unter Visual Studio baut „Projektmappe erstellen“ es nicht mit.
- **Der Exitcode von Doxygen wird durchgereicht.** Steht `WARN_AS_ERROR = YES` (oder `FAIL_ON_WARNINGS`) in der Doxyfile, scheitert das Ziel an einer Warnung. Die Einstellung gehört in die Doxyfile, nicht in Solution.json.
- **Doxygen** wird mit `find_package(Doxygen)` gesucht, ohne Mindestfassung — welche Tags gebraucht werden, steht in der Doxyfile. Die gefundene Fassung steht in der Ausgabe des Konfigurierens. Fehlt Doxygen, warnt das Konfigurieren mit W202; das Ziel gibt es trotzdem, beim Bauen meldet es, dass Doxygen fehlt, und scheitert.
- Doxygen legt von `OUTPUT_DIRECTORY` nur die **letzte Ebene** an: `out/docs` braucht ein vorhandenes `out/`.
- **Ohne den Block** wird Doxygen nicht gesucht und kein Ziel angelegt.
- Eine von CMakeCraft **erzeugte** Konfiguration gibt es nicht ([Future_Enhancements.md](../../konzepte/Future_Enhancements.md) §8.3); `doxyfile` ist Pflicht.

### 10.3 Fehler

| Code | Beschreibung |
|------|--------------|
| E001 | `doxyfile` fehlt oder ist leer |
| E004 | `documentation` bzw. `documentation.doxygen` ist kein Objekt (bis v0.18.0: E001) |
| E102 | Ein Ziel mit dem Namen aus `target` gibt es schon |
| E107 | Doxyfile nicht gefunden |
| W202 | Doxygen nicht gefunden — das Ziel scheitert beim Bauen |

---

## 11. Schnellreferenz

### 11.1 Pflichtfelder

| Block | Feld |
|-------|------|
| Root | `schemaVersion` |
| solution | `name`, `version` |
| executables[] | `name` |
| libraries[] | `name` |
| tests[] | `name` |
| apps[] | `name` |
| apps[].tests.targets[] | `name`, `type` |
| externals (local) | `path` (include optional) |
| externals (fetched) | `git`, (tag\|branch\|commit) |
| externals (system) | `system: true`, `package` |
| externals (archive) | `archive: true`, `pin` |
| packages[] | `name`, `contents` oder `library` |
| documentation.doxygen | `doxyfile` |


### 11.2 Defaults

| Einstellung | Default-Wert |
|-------------|--------------|
| C++ Standard | 20 |
| Library-Typ | STATIC |
| Executable-Typ | CONSOLE |
| Source-Mode | auto |
| Test-Framework | doctest |
| Test-Timeout | 60s |
| App runner.type | CONSOLE |
| App PCH | disabled |
| App tests.skip | false |
| documentation.doxygen.target | docs |

---

## 12. Vollständiges Beispiel

```json
{
    "schemaVersion": "1.0",
    "solution": {
        "name": "MyProject",
        "version": "1.0.0",
        "description": "Example project with Qt6 and Tests"
    },
    "settings": {
        "standards": { "cxx_standard": 20 },
        "defaults": {
            "library_type": "STATIC",
            "executable_type": "CONSOLE"
        },
        "sources": { "mode": "auto" }
    },
    "externals": {
        "bass": { "path": "externals/bass" },
        "doctest": { "path": "externals/doctest" },
        "glfw": {
            "git": "https://github.com/glfw/glfw.git",
            "tag": "3.4"
        },
        "imgui": {
            "git": "https://github.com/ocornut/imgui.git",
            "tag": "v1.91.6",
            "cmakeSupport": false
        },
        "qt6": {
            "system": true,
            "package": "Qt6",
            "components": ["Core", "Widgets", "Gui"],
            "hints": ["${QT_ROOT}"]
        }
    },
    "libraries": [
        {
            "name": "CoreLib",
            "version": "1.0.0",
            "type": "STATIC",
            "path": "projects/libs/CoreLib/src",
            "public_headers": "projects/libs/CoreLib/include"
        }
    ],
    "executables": [
        {
            "name": "ConsoleApp",
            "type": "CONSOLE",
            "dependencies": ["CoreLib"],
            "externals": ["bass"],
            "external_options": {
                "bass": { "BASS_FLAC": true }
            }
        },
        {
            "name": "QtApp",
            "type": "GUI",
            "externals": ["qt6"]
        }
    ],
    "tests": [
        {
            "name": "CoreLib_UnitTests",
            "type": "unit",
            "framework": "doctest",
            "dependencies": ["CoreLib"],
            "externals": ["doctest"],
            "labels": ["unit", "core", "fast"],
            "timeout": 30
        }
    ]
}
```
> **Hinweis:** Für lokale externals ist **kein** `include` Feld nötig — die Convention `cmake/externals/includes/{name}/Include.cmake` wird automatisch verwendet.

---


## 13. Fehler-Codes

### 13.1 External-bezogene Fehler

| Code | Beschreibung |
|------|--------------|
| E001 | `path`, `git`, `tag`, `branch` oder `commit` ist leer |
| E004 | Falscher Typ eines Feldes (§2, gilt für die ganze Datei) |
| E010 | External nicht in externals Block definiert |
| E012 | External hat nicht genau eines der Felder `path`, `git`, `system`, `archive` |
| E213 | Include.cmake für lokales External nicht gefunden |
| E214 | Local external path existiert nicht |
| E215 | `git`-External hat nicht genau eines von `tag`, `branch`, `commit` |
| E216 | Explizit angegebener Hook nicht gefunden |
| E217 | PostFetch Hook erforderlich (cmakeSupport: false) — derzeit nicht ausgelöst, gemeldet als E201 |
| E218 | Nicht im Cache und Offline-Modus aktiv |
| E220 | Archive external: `pin` Feld fehlt |
| **E502** | **System external: `package` Feld fehlt** |
| **E503** | **System external: find_package() fehlgeschlagen** |
| **E504** | **System external: Paket gefunden, aber nicht alle Komponenten aus `components`** |
| **E505** | **System external: keine Version passend zu `version` gefunden** |

### 13.2 Test-bezogene Fehler (standalone tests[])

| Code | Beschreibung |
|------|--------------|
| E001 | Test ohne `name` |
| E302 | Unbekanntes Test-Framework |
| E305 | Test-Pfad existiert nicht |
| E307 | `discover`: Skript des Frameworks nicht gefunden — nur v0.16.0, seit v0.16.1 nicht mehr ausgelöst |
| E308 | `source_from`: Executable nicht gefunden (seit v0.17.0, vorher E302) |

Bis v0.16.4 meldete `tests[]` ein unbekanntes Framework als E301 und einen fehlenden Pfad als E303.

### 13.3 App-Container Fehler (apps[])

| Code | Beschreibung |
|------|--------------|
| E401 | App: `name` ist Pflichtfeld |
| E402 | App-Pfad existiert nicht |
| E403 | App hat kein `src/` Verzeichnis |
| E404 | App hat keine Source-Dateien in `src/` |
| E405 | App-Dependency nicht gefunden |
| E406 | App hat kein `main/` Verzeichnis |
| E407 | App hat keine Source-Dateien in `main/` |

### 13.4 App-Tests Fehler (apps[].tests.targets[])

| Code | Beschreibung |
|------|--------------|
| E101 | Test-Dependency (interne Library) existiert nicht |
| E301 | Kein Framework angegeben (weder global noch per-target) |
| E302 | Unbekanntes Test-Framework |
| E303 | Test-Target: `name` fehlt |
| E304 | Test-Target: `type` fehlt |
| E305 | Test-Pfad existiert nicht |
| E307 | `discover`: Skript des Frameworks nicht gefunden — nur v0.16.0, seit v0.16.1 nicht mehr ausgelöst |

### 13.5 Warnungen

| Code | Bereich | Beschreibung |
|------|---------|--------------|
| W112 | Packages | Paket nennt ein Target, das es nicht gibt — `package_<name>` wird nicht angelegt |
| W113 | alle Targets | Keine Quelldateien gefunden (Library, Executable, `tests[]`, App-Test) |
| W114 | alle Targets | PCH aktiviert, aber Header nicht gefunden (Library, Executable, App) |
| W202 | Documentation | Doxygen nicht gefunden — das Ziel `docs` scheitert beim Bauen |
| W302 | Externals | Version weicht ab, Offline-Modus nutzt den Cache |
| W304 | Externals | Archive external nicht verfügbar — Targets bauen ohne es |
| W401 | App-Container | App hat kein `include/` Verzeichnis |
| W402 | App-Tests | Test mit seriellem Typ hat `parallel: true` gesetzt |
| W403 | App-Tests | `tests.targets` gesetzt, aber kein `tests/` Verzeichnis |
| W404 | App-Tests | `tests.targets` ist leer |
| **W501** | **System Externals** | **Backup-Pfad verwendet (nicht empfohlen)** |

**Hinweis zu W402:** Serielle Typen sind `performance`, `system`, `fuzz`, `security` und `ui`. Bis v0.17.0 meldete W402
auch den fehlenden PCH-Header einer App (jetzt W114).

---

## 14. Siehe auch

- [Packages.md](Packages.md) — Pakete schnüren und beziehen
- [Externals.md](Externals.md) — External Libraries Referenz
- [ErrorCodes.md](ErrorCodes.md) — Vollständige Fehlercode-Referenz
- [CMakePresets Reference](CMakePresets.md) — Build-Presets
- [App Tests Targets Concept](../../konzepte/abgeschlossen/App_Tests_Targets_Concept.md) — Konzept für flexible App-Tests

---

## 15. Changelog

| Version | Datum | Änderungen |
|---------|-------|------------|
| **1.1.5** | **2026-12-26** | **CMakeCraft v0.20.0: §2 mit den Typen (E004) und dem leeren `path` (E001)** |
| **1.1.4** | **2026-12-26** | **CMakeCraft v0.19.0: §10 und §13.1 — E004 für den Typ von `documentation`, E001 für leere Felder eines Externals, E012 und E215 als „nicht genau eines“; `schemaVersion` wird als Ganzes geprüft** |
| **1.1.3** | **2026-12-26** | **CMakeCraft v0.18.0: §13.5 mit W113, W114 und W404, W402 und W403 mit je einer Bedeutung; §4.2/§4.3 E004 bei ungültigem `library_type` bzw. `mode`. Berichtigt: Vorgabe von `sources.mode` ist `explicit`, nicht `auto` (`cmake/project/Solution.cmake`)** |
| **1.1.2** | **2026-12-26** | **CMakeCraft v0.17.0: §13.2 mit den Codes E302, E305, E308 (gleich wie bei App-Tests, §13.4); §8.3 `target` hat keine Wirkung** |
| **1.1.1** | **2026-12-16** | **CMakeCraft v0.16.1: §8.8 — Namen mit `;`, `,`, `[` behalten Labels und `timeout`; das External braucht kein Skript des Frameworks mehr (catch2 und doctest listet CMakeCraft selbst); E307 in §13.2/§13.4 als nicht mehr ausgelöst** |
| **1.1.0** | **2026-12-16** | **CMakeCraft v0.16.0: Feld `discover` für tests[] (§8.3, neuer §8.8) und apps[].tests.targets[] (§9.8) — jeder Testfall ein eigener CTest-Test, E307. Berichtigt: §13.4 nannte E306 (keine Source-Dateien), das der Code nicht auslöst; ein App-Test-Target ohne Sources meldet W403 (`cmake/project/AppCreate.cmake:727`)** |
| **1.0.8** | **2026-11-26** | **CMakeCraft v0.15.0: Block `documentation` (§10) — Ziel `docs` mit der Doxyfile des Projekts (`doxyfile`, `target`), E107, W202. Abschnitte 10–14 werden 11–15; ältere Einträge unten nennen die alte Nummerierung** |
| **1.0.7** | **2026-11-09** | **An den Code angeglichen: `schemaVersion` im vollständigen Beispiel §11 ist `"1.0"` (`cmake/project/Solution.cmake:50`); CMakeCraft v0.14.1: `required` ohne `find_package(… REQUIRED)`, E504/E505 in §12.1, E217 als nicht ausgelöst** |
| **1.0.6** | **2026-11-07** | **CMakeCraft v0.14.0: `compile_options` für libraries[] (§7, E105 bei INTERFACE); Quellpaket einer Library im Block `packages` (`library` statt `contents`, [Packages.md](Packages.md) §2.5, E106)** |
| **1.0.5** | **2026-10-23** | **CMakeCraft v0.12.0: Block `settings.msvc` mit `parallel_compile` (§4.4, Vorgabe 8), E004** |
| **1.0.4** | **2026-10-09** | **CMakeCraft v0.11.0: `compile_options` für apps[].tests.targets[] (§9.8); Laufzeitdateien eines Archive Externals kopiert ein eigenes Ziel bei jedem Bau (§5.8)** |
| **1.0.3** | **2026-10-09** | **CMakeCraft v0.10.0: Block `packages`, Archive Externals (§5.8), `output_name` und `defines` für libraries[], `{version}` in `defines`. Berichtigt: Hook-Pfade heißen `hooks.preFetch`/`hooks.postFetch` (§5.3), `version` eines System Externals ist eine Mindestversion ohne Operator (§5.4), Fehlertabelle §12.1 (E216–E220) und W302 an den Code angeglichen** |
| **1.0.2** | **2026-10-05** | **Fix: `external_options` für apps[].tests.targets[] (§9.8) wird angewandt — bisher bekam das Test-Target jedes External mit leeren Optionen. Vorhandene Einträge werden damit erstmals wirksam. Das Test-Framework bleibt ohne Optionen** |
| 1.0.1 | 2026-07-20 | Neu: `dependencies` für apps[].tests.targets[] (§9.8) — interne Libraries werden direkt ans Test-Target gelinkt (E101 bei unbekannter Dependency). Vorher wurde der Key ignoriert |
| 1.0.0 | 2025-12-26 | Release 1 (aus newCMake übernommen, `2e00db7`) |
| 0.7.2 | 2025-12-20 | Neu: `skip` für externals (§5.7) - Externals vorbereiten ohne zu laden. E013 bei Verwendung geskippter Externals |
| 0.7.1 | 2025-12-20 | Konsistente external_options: Für libraries[], apps.core, apps.runner hinzugefügt (fehlte bisher). Nun einheitlich wie executables[] und tests[] |
| 0.7.0 | 2025-12-18 | Phase 9: System Externals mit `system: true` Syntax, find_package() Integration, Package-Hooks (Qt6, Boost), Error-Codes E502/E503/W501, Pfad-Auflösung mit ENV-Variablen |
| 0.6.0 | 2025-12-18 | Neu: apps[] Array mit Core/Runner Separation, tests.targets[] flexible Test-Konfiguration, Skip-Feature (tests.skip, targets[].skip), App-Container Fehler-Codes (E4xx, W4xx) |
| 0.5.2 | 2025-12-18 | PCH-Objekt vollständig dokumentiert (§ 6.5): implizite Aktivierung, Suchpfad-Priorität, pch für libraries hinzugefügt |
| 0.5.1 | 2025-12-15 | Include.cmake Convention dokumentiert (§ 5.2), include Feld als optional, Hook-Pfade kleingeschrieben |
| 0.5.0 | 2025-12-14 | Blueprint v0.5.0 Format: Nummeriertes TOC, Reference-Header, Schnellreferenz, Änderungsblöcke ins Changelog integriert |
| 0.1.4 | 2025-12-12 | tests Array dokumentiert: Typen, Frameworks, source_from, CTest |
| 0.1.3 | 2025-12-11 | System Externals: options Feld (hint, backup, components) |
| 0.1.2 | 2025-12-10 | Hook-Wiederverwendung (hook Feld) |
| 0.1.1 | 2025-12-09 | Git Externals (git, tag, cmakeSupport) |
| 0.1.0 | 2025-12-05 | Initial Schema |
