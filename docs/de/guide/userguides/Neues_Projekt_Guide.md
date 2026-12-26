# Neues Projekt mit CMakeCraft — Bedienungsanleitung

> **Version:** 1.5.8  
> **Datum:** 2026-12-27  
> **Typ:** Guide  
> **Status:** Entwurf  
> **Zielgruppe:** Entwickler, die ein neues, eigenständiges Projekt-Repo auf Basis von CMakeCraft aufsetzen  
> **Sprache:** Deutsch  
> **English:** [Neues_Projekt_Guide.md](../../../en/guide/userguides/Neues_Projekt_Guide.md)

---

## Inhaltsverzeichnis

1. [Übersicht & Rollenverteilung](#1-übersicht--rollenverteilung)
2. [Voraussetzungen](#2-voraussetzungen)
3. [Neues Projekt anlegen — Schritt für Schritt](#3-neues-projekt-anlegen--schritt-für-schritt)
4. [Externals & proprietäre Libraries (BASS & Co.)](#4-externals--proprietäre-libraries-bass--co)
5. [CMakeCraft erweitern oder korrigieren](#5-cmakecraft-erweitern-oder-korrigieren)
6. [Was wird wo versioniert?](#6-was-wird-wo-versioniert)
7. [Troubleshooting](#7-troubleshooting)
8. [Siehe auch](#8-siehe-auch)

---

## 1. Übersicht & Rollenverteilung

CMakeCraft ist der **Werkzeugkasten**, dein Projekt ist das **Werkstück**. Daraus folgt die
wichtigste Regel dieses Guides:

> **Versioniert wird das Projekt (z. B. LumiViz) in seinem eigenen Repo.
> CMakeCraft wird separat in seinem eigenen Repo versioniert und ist die
> Single Source of Truth (SSOT) für alle `cmake/`-Module.
> Das Projekt trägt nur die Versionsangabe (`cmakecraft.pin`); das Build-System wird
> beim Konfigurieren in dieser Version geholt.**

| Rolle | Repo | Enthält | Ändert sich durch |
|---|---|---|---|
| **Build-System** | `CMakeCraft/` | `cmake/` (core, project, externals, buildSystemTest), `templates/`, Build-System-Doku | Build-System-Entwicklung (eigene Commits/Tags) |
| **Projekt** | z. B. `LumiViz/` | `Solution.json`, `projects/`, `externals/`, Presets, App-Doku — **plus `CMakeCraftBootstrap.cmake` und `cmakecraft.pin`** | Projektentwicklung; Build-System nur per Pin-Wechsel (§5) |

> **Bezug (seit v0.7.0, 2026-07-18):** **Bootstrap-Fetch** — das Projekt committet nur
> `CMakeCraftBootstrap.cmake` + `cmakecraft.pin` (Version); das Build-System wird beim Configure
> nach `.externals/cmakecraft/<version>/` geholt. Das frühere Snapshot-Verfahren (`cmake/`-Kopie
> im Projekt) ist damit abgelöst (Konzept: `docs/de/konzepte/Konzept_Versionierter_Bezug.md`).

---

## 2. Voraussetzungen

- **CMake ≥ 3.26**, ein C++20-Compiler (MSVC, Clang), **Ninja** und/oder Visual Studio 2026 (die `windows-vs-*`-Presets
  nennen diese Fassung und brauchen CMake ≥ 4.2; andere Fassung: §5.1 Schritt 5)
- **Git**
- Optional je nach Projekt: **Qt6** (Pfad für `QT_ROOT`), weitere SDKs
- Eine lokale **CMakeCraft-Arbeitskopie** (dieses Repo)

---

## 3. Neues Projekt anlegen — Schritt für Schritt

### Schritt 1: Projektordner und Git-Repo

```bash
mkdir MeinProjekt && cd MeinProjekt
git init
```

### Schritt 2: Bootstrap-Dateien übernehmen (KEIN cmake/-Snapshot mehr)

Die drei Bezugsdateien (`CMakeCraftBootstrap.cmake`, `cmakecraft.pin`, `CMakeLists.txt`) liegen
als Vorlage in CMakeCraft unter [`templates/consumer/`](../../../../templates/consumer/) — von dort
in den Projekt-Root kopieren. Die übrigen Pflichtdateien der Tabelle kommen aus dem CMakeCraft-Root
bzw. werden für das Projekt angelegt:

| Datei | Zweck | Pflicht? |
|---|---|---|
| `CMakeCraftBootstrap.cmake` | holt CMakeCraft in der gepinnten Version nach `.externals/` — **unverändert** übernehmen | ✅ |
| `cmakecraft.pin` | **die** Versionsangabe (Tag) + Quellen (GitHub-URL, lokale Fallbacks) | ✅ |
| `CMakeLists.txt` | Dünnfassung (s. u.) | ✅ |
| `CMakePresets.json` | Projekt-Presets (aus CMakeCraft kopieren) | ✅ |
| `.gitignore`, `.gitattributes` | inkl. der bewussten Externals-Regeln (§4!) | ✅ |
| `clang-format`, `clang-tidy` | Code-Konventionen | empfohlen |
| `templates/` + `templates/Solution.json` | Vorlagen für Apps/Source.cmake/Solution | empfohlen |

Die komplette Top-Level-`CMakeLists.txt` eines Konsumenten:

```cmake
cmake_minimum_required(VERSION 3.26)
project(MeinProjekt LANGUAGES NONE)   # Name/Version kommen aus Solution.json
include("${CMAKE_CURRENT_LIST_DIR}/CMakeCraftBootstrap.cmake")
```

Die Zeile `project(... LANGUAGES NONE)` ist Pflicht (seit v0.13.0, sonst E005). Ohne sie setzt
CMake ein eigenes `project()` **vor** `cmake_minimum_required()` und richtet die Compiler nach
alten Regeln ein: `CMAKE_MSVC_RUNTIME_LIBRARY` greift nicht, und die Konfiguration `Testing`
baut mit der statischen CRT. Name und Version setzt weiterhin CMakeCraft aus der Solution.json.
Wer die Zeile in ein bestehendes Projekt nachträgt, konfiguriert einmal mit `--fresh`.

### Schritt 3: Version pinnen

In `cmakecraft.pin` die gewünschte CMakeCraft-Version (Git-Tag) eintragen — das ist der
**einzige** Ort, an dem die Build-System-Version steht:

```cmake
set(CMAKECRAFT_VERSION "v0.21.0")
set(CMAKECRAFT_GIT_URL "https://github.com/PatrikNeunteufel/CMakeCraft.git")
set(CMAKECRAFT_FALLBACK_PATHS "../CMakeCraft")
```

Für die **Build-System-Entwicklung** gegen eine Arbeitskopie (ohne Klon/Tag):
Configure mit `-DCMAKECRAFT_LOCAL_DIR=../CMakeCraft`.

### Schritt 4: Benutzer-Presets anlegen (lokal, nicht committen)

`CMakeUserPresets.json` enthält **maschinenspezifische** Pfade (z. B. `QT_ROOT`) und gehört
darum nicht ins Repo — committe stattdessen eine `CMakeUserPresets.example.json` als Vorlage:

```jsonc
// CMakeUserPresets.json (lokal)
{
  "version": 6,
  "configurePresets": [
    {
      "name": "user-paths", "hidden": true,
      "environment": { "QT_ROOT": "C:/Qt/6.10.1/msvc2022_64" }
    }
  ]
}
```

Details: [CMakeUserPresets.md](CMakeUserPresets.md)

### Schritt 5: Solution.json aufsetzen

Die Solution.json ist das Herzstück — **was nicht drinsteht, existiert nicht**. Minimal:

```jsonc
{
  "schemaVersion": "1.0",
  "solution": { "name": "MeinProjekt", "version": "0.1.0" },
  "settings": {
    "standards": { "cxx_standard": 20 },
    "sources": { "mode": "explicit" }
  },
  "externals": { },
  "libraries": [ ],
  "executables": [ ],
  "apps": [ ]
}
```

Unter MSVC kompiliert jedes Ziel seine Dateien mit 8 parallelen Compilern (`/MP8`, seit
v0.12.0) — ohne Eintrag. Eine andere Zahl oder `0` (aus) steht in
`"settings": { "msvc": { "parallel_compile": 16 } }` und gilt für die ganze Solution
([Solution_Schema.md §4.4](../references/Solution_Schema.md#44-msvc)).

Referenz aller Felder: [Solution_Schema.md](../references/Solution_Schema.md) ·
Cheatsheet: [Solution_Cheatsheet.md](../cheatsheets/Solution_Cheatsheet.md)

### Schritt 6: Erste App / erstes Executable

- **App-Container** (Core-Lib + Runner + Tests + PCH): [App_Creation_Guide.md](App_Creation_Guide.md)
  — Startpunkt ist eine Kopie von `templates/App/` nach `projects/apps/<Name>/`.
- **Einfaches Executable / Library**: [Getting_Started.md](Getting_Started.md), Abschnitte 6–7.
- **Source-Listen sind explizit**: jede neue Datei in die zugehörige `Source.cmake` eintragen
  (`list(APPEND …)`, nie globben) — Format siehe [templates/README.md](../../../../templates/README.md).

### Schritt 7: Konfigurieren und Bauen

```bash
cmake --preset windows-vs-x64-debug_dynamic   # oder: windows-ninja-debug-msvc / windows-ninja-release-clang
cmake --build --preset build-vs-x64-Debug   # passend: build-ninja-debug-msvc / build-ninja-release-clang
```

Beim ersten Configure werden Git-Externals (falls deklariert) nach `.externals/` gefetcht —
dafür ist einmalig Netz nötig. Build-Ausgaben landen unter `out/`.

### Schritt 8: Erster Commit

```bash
git add .
git commit -m "chore: Projekt-Setup mit CMakeCraft <version> (cmakecraft.pin)"
```

Checkliste, was im ersten Commit **nicht** enthalten sein darf: `out/`, `.externals/`,
`CMakeUserPresets.json`, proprietäre Binaries (§4). Die kopierte `.gitignore` regelt das —
**nicht aufweichen** (§4).

---

## 4. Externals & proprietäre Libraries (BASS & Co.)

### 4.1 Die vier Externals-Quellen

| Quelle | Deklaration in Solution.json | Beispiel |
|---|---|---|
| **local** | `"path": "externals/<name>"` — liegt im Projekt-Repo | doctest, bass (SDK-Struktur), glad, lua54 |
| **fetched** | `"git": "<url>", "tag": "…"` — wird beim Configure nach `.externals/` geholt | qt-ads, googletest |
| **system** | `"system": true, "package": "…"` — via find_package | Qt6, onnxruntime |
| **archive** | `"archive": true, "pin": "<name>.pin"` — fertiges Paket in gepinnter Version, wird beim Configure nach `.externals/<name>/<version>/` geholt (seit v0.10.0) | sichttest |

Anleitung zum Einbinden: [Adding_Externals.md](Adding_Externals.md) · [Externals.md](Externals.md) ·
Pakete schnüren und beziehen: [Packages.md](../references/Packages.md)

### 4.2 Proprietäre Binaries: bewusst NICHT im Repo

Bei lizenzpflichtigen Libraries (namentlich **BASS**, un4seen) gilt:

- **Getrackt:** die SDK-*Struktur* (Header, Beispiel-Quellen, Doku) unter `externals/bass/`.
- **Bewusst untracked:** alle *Binaries* — Import-Libs (`win/c/x64/*.lib`), DLLs (`win/x64/`),
  Linux-Libs (`linux/libs/`), Beispiel-EXEs (`bin/`). Die .gitignore-Regeln `x64/`, `x86/`,
  `[Bb]in/` halten sie draußen. **Das ist Absicht (Lizenz) — niemals per `!externals/**`
  „reparieren" und niemals committen.**

**Konsequenz:** Ein frischer Klon/Checkout baut erst, wenn die Binaries lokal beschafft wurden.
Der typische Fehler sieht so aus:

```
…/externals/bass/bass24/win/c/x64/bass.lib', needed by '…', missing and no known rule to make it
```

### 4.3 Binaries bei Bedarf beschaffen

**Variante A — aus einer bestehenden Arbeitskopie kopieren** (übernimmt exakt die
ignorierten Dateien in korrekter Struktur):

```bash
cd <funktionierende-Arbeitskopie>
git ls-files -o -i --exclude-standard -z -- externals \
  | tar --null -cf - -T - | (cd <neues-Projekt> && tar -xf -)
```

**Variante B — Download von un4seen.com:** je benötigtem Addon das ZIP laden und in die
vorhandene SDK-Struktur entpacken. Was wohin gehört und welche Pakete ein Projekt braucht,
steht in der `externals/bass/SETUP.md` des jeweiligen Projekts
(Vorlage: [LumiViz/externals/bass/SETUP.md](../../../../../LumiViz/externals/bass/SETUP.md)).

**Regeln für neue Projekte mit BASS:**
1. SDK-Struktur aus einem bestehenden Projekt oder von un4seen übernehmen und committen
   (ohne Binaries — die .gitignore erledigt das).
2. `externals/bass/SETUP.md` mitkopieren/anpassen und **committen**, damit sich jeder
   frische Checkout selbst erklärt.
3. Binaries per Variante A oder B lokal beschaffen.
4. In Solution.json deklarieren, z. B. `"bass": { "path": "externals/bass" }` und im
   App-Block `"external_options": { "bass": { "BASS_FLAC": true } }`.

---

## 5. CMakeCraft erweitern oder korrigieren

Früher oder später braucht ein Projekt etwas, das CMakeCraft (noch) nicht kann — ein neues
External-Include, einen Fetch-Hook, einen Fix in einem core-Modul. **Der Reflex „ich ändere
schnell die cmake/-Datei im Projekt" ist der Anfang der Divergenz** — genau so sind früher
Projekt- und Template-Stand auseinandergelaufen. Darum:

### 5.1 Standard-Weg (Erweiterung/Korrektur)

```
CMakeCraft ändern → gegen das Projekt testen → committen + taggen → Pin bumpen
```

1. **In der CMakeCraft-Arbeitskopie ändern** (einzig zulässiger Ort — im Projekt liegt kein
   Build-System-Code mehr).
2. **Testen:**
   ```bash
   # Selbsttest des Build-Systems (im CMakeCraft-Repo):
   cmake --preset craft-selftest
   # das anfordernde Projekt DIREKT gegen die Arbeitskopie bauen (kein Klon/Tag noetig):
   cmake --preset <projekt-preset> -DCMAKECRAFT_LOCAL_DIR=../CMakeCraft
   ```
3. **In CMakeCraft committen und Tag setzen** (z. B. `v0.7.1`) — Konsumenten pinnen Tags.
4. **Im Projekt den Pin bumpen:** in `cmakecraft.pin` die neue Version eintragen,
   `CMAKECRAFT_LOCAL_DIR` wieder leeren (Cache-Variable löschen oder auf "" setzen),
   Configure prüft den frischen Klon. Commit:
   ```
   chore(buildsystem): CMakeCraft v0.7.1 — <was die Version bringt>
   ```
5. **Presets nachziehen:** Der Pin hebt nur die Module. `CMakePresets.json` ist eine Kopie im
   Projekt und bleibt, wie sie ist. Nennt der Changelog der neuen Version (Kopf von
   `CMakeCraft.cmake`) eine Änderung an `CMakePresets.json`, sie von Hand übernehmen —
   etwa v0.16.2 und v0.16.3: in `windows-vs-base` die Zeile
   `"generator": "Visual Studio 18 2026"`, in den Blöcken `architecture` und `toolset` der
   VS-Presets `"strategy": "set"`; v0.16.4: in `win-ninja-clang` der Block `vendor`
   (IntelliSense, [CMakePresets.md](../references/CMakePresets.md) §8.2).

   **Andere Visual-Studio-Fassung:** Der Generator steht nur in `windows-vs-base`, alle
   `windows-vs-*`-Presets erben ihn. Dort die eine Zeile ändern und jeden VS-Build-Ordner auf der
   Kommandozeile einmal mit `--fresh` konfigurieren. Für einen einzelnen Lauf genügt
   `cmake --preset <preset> --fresh -G "Visual Studio 17 2022"`. Die Zeile nie weglassen: CMake sucht
   dann die neueste Fassung selbst, Visual Studio (Ordner öffnen) nimmt aber Ninja und bricht ab.

### 5.2 Notfall-Weg (Fix fällt mitten in der Projektarbeit an)

1. Fix in der CMakeCraft-**Arbeitskopie** machen und im Projekt sofort mit
   `-DCMAKECRAFT_LOCAL_DIR=../CMakeCraft` weiterarbeiten — kein Warten auf Tag/Release.
2. Sobald der Fix steht: in CMakeCraft committen, Tag setzen, Pin bumpen (§5.1 Schritt 3–4).
3. **Nie** mit dauerhaft gesetztem `CMAKECRAFT_LOCAL_DIR` committen/abschließen — der Override
   ist ein Arbeitszustand, kein Projektzustand (er steht bewusst nur im CMake-Cache, nie im Repo).
   Übergangsweise darf der Pin auch auf einen **Branch** zeigen (`CMAKECRAFT_VERSION "master"`),
   muss aber vor Projekt-Releases wieder auf einen Tag.

### 5.3 Was gehört wohin?

| Änderung | Ort |
|---|---|
| Neues Target, neue App, External **deklarieren**, Optionen | **Projekt** (Solution.json, projects/) |
| Neues External-**Include** (`cmake/externals/includes/<name>/`), Pre-/Post-Fetch-**Hook**, neuer **Error-Code**, Fix in core/project-Modulen, neue Template-Variante | **CMakeCraft** (dann Tag + Pin-Wechsel, §5.1) |
| Projekt-spezifische Presets | **Projekt** (`CMakePresets.json` des Projekts / UserPresets lokal) |
| Doku zum Build-System | **CMakeCraft** (`docs/`) |
| Doku zur App | **Projekt** |

Faustregel: **Könnte ein zweites Projekt davon profitieren → CMakeCraft.**

---

## 6. Was wird wo versioniert?

| Artefakt | Projekt-Repo | CMakeCraft-Repo | nur lokal |
|---|---|---|---|
| Solution.json, projects/, App-Doku | ✅ | | |
| `CMakeCraftBootstrap.cmake` + `cmakecraft.pin` (Version) | ✅ | (Vorlage in `templates/consumer/`) | |
| `cmake/` (Build-System-Module) | ❌ (geholt nach `.externals/cmakecraft/<version>/`) | ✅ (SSOT) | |
| templates/, Build-System-Doku | (Kopie optional) | ✅ | |
| externals/ SDK-Strukturen + SETUP.md | ✅ | | |
| **Proprietäre Binaries (bass.lib, DLLs, …)** | ❌ nie | ❌ nie | ✅ |
| CMakeUserPresets.json (lokale Pfade) | ❌ (nur .example) | ❌ | ✅ |
| out/, .externals/, .vs/ | ❌ | ❌ | ✅ |

Empfehlung: für beide Repos ein **gehostetes Remote** (z. B. GitHub) zusätzlich zu lokalen
Kopien/USB — Klone von USB-Sticks haben schon Dateien verloren.

---

## 7. Troubleshooting

| Symptom | Ursache | Lösung |
|---|---|---|
| `…/externals/bass/…/x64/bass.lib … missing and no known rule to make it` | Proprietäre Binaries sind bewusst untracked (§4.2) | Beschaffen nach §4.3 / SETUP.md |
| Configure-Fehler `E002 Solution.json not found` | Solution.json fehlt/falscher Ort | Solution.json im Projekt-Root anlegen (§3.5) |
| `E010 External not defined` | Target referenziert External, das im `externals`-Block fehlt | Solution.json ergänzen; [ErrorCodes.md](../references/ErrorCodes.md) |
| qt-ads/Git-External fehlt | `.externals/` noch nicht gefetcht (erster Configure braucht Netz) | Configure mit Netzverbindung wiederholen |
| Qt nicht gefunden | `QT_ROOT` nicht gesetzt | `CMakeUserPresets.json` (§3.4) |
| Neue Datei wird nicht gebaut | nicht in `Source.cmake` eingetragen | `list(APPEND …)` ergänzen (§3.6) |
| Linker: `undefined symbol … staticMetaObject / qt_metacall / Signale` | AUTOMOC lief nicht — `cmake/externals/system/packages/Qt6.cmake` fehlt in der bezogenen CMakeCraft-Fassung (historisch: VS-Regel `**/packages/*` hatte sie verschluckt) | Pin auf eine Version heben, die die Datei enthält (§5.1 Schritt 4); danach mit `--fresh` konfigurieren |
| `[Bootstrap] … could not be fetched from any source` | kein Netz + kein Cache + kein lokaler Fallback | Netz herstellen, `CMAKECRAFT_FALLBACK_PATHS` auf lokalen Checkout zeigen lassen, oder `-DCMAKECRAFT_LOCAL_DIR=<pfad>` |
| `[E005] /path/to/MyProject/CMakeLists.txt has no project() line. Add 'project(<Name> LANGUAGES NONE)' directly after cmake_minimum_required() - name and version still come from Solution.json. Then configure with --fresh.` | Pflichtzeile `project(<Name> LANGUAGES NONE)` fehlt in der Dünnfassung (Pflicht seit v0.13.0) | Zeile nach `cmake_minimum_required()` ergänzen (§3 Schritt 2), dann mit `--fresh` konfigurieren |
| Build-System verhält sich „alt" trotz neuem Pin | `.externals/cmakecraft/<version>/` ist ein Cache pro Version; gleicher Tag wird nie neu geholt | Tags nie umhängen! Neuer Stand = neuer Tag. Notfalls `.externals/cmakecraft/` löschen |
| Build-System verhält sich anders als erwartet | vergessener `CMAKECRAFT_LOCAL_DIR`-Override im Cache | Configure-Ausgabe prüfen (`[Bootstrap] … LOCAL OVERRIDE`); Variable leeren |
| `Generator Ninja` (oder `NMake Makefiles`) `does not support platform specification, but platform x64 was specified` | In `windows-vs-base` fehlt die Zeile `"generator"` (Presets aus v0.16.2). Visual Studio nimmt beim Öffnen des Ordners dann Ninja und verwirft den Cache des Build-Ordners; auf der Kommandozeile fällt ein CMake, das die installierte Fassung nicht kennt, auf NMake zurück | `"generator": "Visual Studio 18 2026"` in `windows-vs-base` eintragen (§5.1 Schritt 5) |
| `Could not create named generator Visual Studio 18 2026` | Das CMake ist älter als 4.2 und kennt VS 2026 nicht | Neueres CMake nehmen (das aus der VS-Installation genügt); mit einer anderen VS-Fassung §5.1 Schritt 5 |
| Visual Studio unterstreicht C++20 (`consteval`, `std::numbers`), der Bau mit clang++ läuft aber durch | IntelliSense liest den Code als C++17 (gesehen mit VS 18.13); in `win-ninja-clang` fehlt der `vendor`-Block (Presets vor v0.16.4) | Block übernehmen (§5.1 Schritt 5) |
| `Does not match the generator used previously` | Build-Ordner einer anderen VS-Fassung oder Plattform (VS-Presets vor v0.16.2 setzten keine) | Einmal mit `--fresh` konfigurieren — den obersten Cache prüft CMake, bevor CMakeCraft läuft. Unterbauten von FetchContent (`_deps/*-subbuild`) mit altem Generator entfernt CMakeCraft selbst (W305; E221, wenn das Löschen scheitert) |
| CLI: `Could not read presets` / VS zeigt nur noch x64-Debug-Standardkonfigurationen | Preset-Datei verletzt das Schema. Achtung: **Preset-JSONs vertragen KEINE Kommentare** — `/* */` bricht das CLI, `"$comment"` bräuchte Schema v10 (CMake ≥ 3.31), aber Visual Studio kann nur v2–v9 und fällt bei v10 still auf Default-Konfigurationen zurück | Presets über `displayName`/`description` dokumentieren, Schema-Version 6 belassen. Kommentar-Konvention `"_comment"` gilt nur für **Nicht-Preset-JSONs** (z. B. Solution.json). Nach Reparatur: in VS den Ordner neu laden |

Mehr: [Getting_Started.md](Getting_Started.md) Abschnitt 12–13 · Debug-Ausgaben via
`-DDEBUG_MESSAGES=ON -DDEBUG_DEFAULT_LEVEL=3`

---

## 8. Siehe auch

- [Getting_Started.md](Getting_Started.md) — Grundlagen, erstes Executable/Library
- [App_Creation_Guide.md](App_Creation_Guide.md) — App-Container (Core/Runner/Tests/PCH)
- [Adding_Externals.md](Adding_Externals.md) · [Externals.md](Externals.md) — Externals einbinden
- [CMakeUserPresets.md](CMakeUserPresets.md) — Benutzer-Presets
- [Solution_Schema.md](../references/Solution_Schema.md) — Schema-Referenz
- [Testing.md](Testing.md) — Tests mit doctest
- `externals/bass/SETUP.md` (im jeweiligen Projekt) — BASS-Binaries beschaffen

---

## Changelog

- **1.5.8** (2026-12-27): Meldungen des Bootstraps englisch, wie in der Vorlage (`templates/consumer/`); ältere Kopien melden deutsch
- **1.5.7** (2026-12-26): Pin-Beispiel v0.21.0
- **1.5.6** (2026-12-26): Pin-Beispiel v0.20.0
- **1.5.5** (2026-12-26): Pin-Beispiel v0.19.0
- **1.5.4** (2026-12-26): Pin-Beispiel v0.18.0
- **1.5.3** (2026-12-26): Pin-Beispiel v0.17.0
- **1.5.2** (2026-12-26): Pin-Beispiel v0.16.4; §5.1 Schritt 5 — `vendor`-Block in `win-ninja-clang`; Troubleshooting IntelliSense
- **1.5.1** (2026-12-25): Pin-Beispiel v0.16.3; Voraussetzung VS 2026 (§2); §5.1 Schritt 5 — Generator fest in `windows-vs-base`, Wechsel der VS-Fassung; Troubleshooting dazu
- **1.5.0** (2026-12-18): Pin-Beispiel v0.16.2; Voraussetzung VS 2022 oder neuer (§2); §5.1 Schritt 5 — Presets beim Pin-Wechsel von Hand nachziehen; zwei Troubleshooting-Zeilen zum Generator der VS-Presets
- **1.4.5** (2026-12-16): Pin-Beispiel v0.16.1 (CMakeCraft v0.16.1: `discover` mit Namen mit `;`, ohne Skript eines Frameworks)
- **1.4.4** (2026-12-16): Pin-Beispiel v0.16.0 (Feld `discover`: Testfälle einzeln bei CTest anmelden)
- **1.4.3** (2026-11-26): Pin-Beispiel v0.15.0 (Ziel `docs` für die API-Referenz mit der Doxyfile des Projekts)
- **1.4.2** (2026-11-09): An den Code angeglichen: Reste des Snapshot-Verfahrens auf den Bezug mit `cmakecraft.pin` umgestellt (§1, §5.3, §6, Schritt 8, Troubleshooting Qt6/AUTOMOC), „drei Pflichtdateien“ gegen die Tabelle berichtigt (Schritt 2), Troubleshooting-Zeile `No project() command is present` durch E005 ersetzt; `QT_ROOT` als `environment` statt `cacheVariables` (der Resolver liest nur Umgebungsvariablen, `PathResolver.cmake:108-116`), vorhandene Preset-Namen (Schritt 7)
- **1.4.1** (2026-11-09): Pin-Beispiel v0.14.1 (ausdrücklicher Einstiegspunkt für Qt-GUI-Programme unter Windows)
- **1.4.0** (2026-11-07): Pin-Beispiel v0.14.0 (`compile_options` je Bibliothek, Quellpaket einer Bibliothek)
- **1.3.0** (2026-10-24): Pin-Beispiel v0.13.0, Pflichtzeile `project(<Name> LANGUAGES NONE)` (Schritt 2)
- **1.2.0** (2026-10-23): Pin-Beispiel v0.12.0, parallele Kompilierung unter MSVC (`settings.msvc`, Schritt 5)
- **1.1.0** (2026-10-09): CMake 3.26, Pin-Beispiel v0.10.0, vierte Externals-Quelle `archive` (§4.1)
- **1.0.0** (2026-07-17): Erstfassung — Projekt-Setup, Lib-Beschaffung, Sync-Workflow (SSOT CMakeCraft)
