# CMakeCraft_Session13_2026-12-18_vs-generator-generisch

> **Zeitraum:** 2026-12-18 · **Status:** abgeschlossen  
> **Tests am Ende:** voller Selbsttest `craft-selftest` Phasen 1–13 PASSED (Ninja/Clang, 1:39); Demo-Solution
> `windows-vs-x64-debug_dynamic` mit `Visual Studio 18 2026` konfiguriert und Debug gebaut; W305/E221 am
> VS-Build-Ordner ausgelöst  
> **Basis:** `master` @ `04461c0` → v0.16.2 (nicht committet; Commit und Tag durch Patrik)
>
> Auftrag von LumiViz S285 (Lead, als Seitensitzung gestartet): Auf dem Rechner ist nur noch Visual Studio 18 (2026)
> installiert, kein `windows-vs-*`-Preset baute mehr. Entscheid MS1 a in LumiViz: keine Neuinstallation von VS 2022,
> sondern die Presets generisch auf die neueste VS-Fassung — über CMakeCraft, damit alle Nutzer den Fix haben.

## Schwerpunkt

**v0.16.2: VS-Generator generisch.** Die `windows-vs-*`-Presets nennen keinen Generator mehr; CMake nimmt die neueste
installierte VS-Fassung. `architecture` und `toolset` stehen auf `strategy: set`. Einen FetchContent-Unterbau mit
anderem Generator, anderer Plattform oder anderem Toolset entfernt CMakeCraft selbst (W305); E221, wenn das Löschen
scheitert.

## Entscheide (Patrik)

- **MS1 a** (in LumiViz S285): Presets generisch, VS 2022 nicht neu installieren. Der generische Weg trägt; ein fester
  Generator `Visual Studio 18 2026` mit Legacy-Presets für VS 2022 war nicht nötig.
- **Zusatz über LumiViz:** den Umstieg eines alten Build-Ordners in die Anleitung, und „Does not match the generator
  used previously“ prominent melden — Prüfung, welche Stelle CMakeCraft vor CMake erreicht.
- **W305 a (Empfehlung angenommen):** einen abweichenden Unterbau selbst löschen und warnen (wie W303), statt mit E221
  abzubrechen. E221 bleibt für ein gescheitertes Löschen.

## Neu und geändert

- **`CMakePresets.json`** (Vendor-Version 0.2.0):
  - `windows-vs-base` ohne `"generator"`; Erklärung im Feld `description`.
  - `vs-Win32/x64/ARM/ARM64-base` und die `toolset`-Blöcke der beiden ClangCL-Presets: `"strategy": "set"` statt
    `"external"`.
- **`cmake/externals/core/Fetch.cmake` 1.2.0:** `_check_subbuild_generator` vor `FetchContent_MakeAvailable`.
  - Liest `CMAKE_GENERATOR`, `_PLATFORM` und `_TOOLSET` aus `<FETCHCONTENT_BASE_DIR>/<name>-subbuild/CMakeCache.txt`;
    ein fehlender Eintrag zählt als leer.
  - Abweichung → W305 und `file(REMOVE_RECURSE)`; bleibt das Verzeichnis, E221.
  - Bei `CMP0168 NEW` (kein Unterbau) entfällt die Prüfung; `if(POLICY CMP0168)` schützt CMake < 3.30.
- **`cmake/core/Errors.cmake` 1.1.4:** E221 und W305 im Katalog. **`CMakeCraft.cmake` 0.16.2**, Pin-Vorlage v0.16.2.
- **Doku de/en:**
  - `BUILDING.md` §1 (Zeile Visual Studio, CMake ≥ 4.2 für VS 2026), §3, §6 (zwei neue Fehlerbilder).
  - `Neues_Projekt_Guide.md` 1.5.0: §2, Pin-Beispiel, §5.1 Schritt 5 „Presets nachziehen“, zwei Zeilen in §7.
  - `ErrorCodes.md` 1.9.0 (E221, W305), `Guidelines.md` 1.0.5 (§3.3), `Getting_Started.md` 1.0.5,
    `CMakeUserPresets.md` 1.0.2, `Compiler_Speicherprobleme_Troubleshooting.md` 1.0.1.
  - `templates/consumer/README.md`: Abschnitt „Pin heben: Presets nachziehen“.
  - Issue-Vorlage `build_problem.yml`: Beispiel CMake 4.3.1 · Visual Studio 18 2026.

## Verifikation

- **Generischer Weg (Probeprojekt `out/probe_vsgen/`, CMake 4.3.1-msvc1):** ohne Generator → `Visual Studio 18 2026`,
  Release-Bau grün.
- **`strategy` gemessen:**
  - `external` unter VS-Generator: Plattform und Toolset leer, das ClangCL-Preset baute mit `cl.exe`.
  - `set`: `-A x64`, `-T ClangCL` → `clang-cl.exe`. ARM64 mit `set` bricht ab, weil die ARM64-Werkzeuge nicht
    installiert sind (vorher still x64).
  - CMake 4.1.2 (kennt VS 2026 nicht) und `CMAKE_GENERATOR=Ninja`: mit `external` still auf NMake bzw. Ninja, mit `set`
    Abbruch „does not support platform specification“. Am Repo-Preset `windows-vs-x64-testing_dynamic` bestätigt.
- **Demo-Solution `windows-vs-x64-debug_dynamic` unter VS 18:**
  - nur `--fresh` auf altem VS-17-Ordner: „Does not match the generator used previously“ aus FetchContent
    (Befund LumiViz reproduziert);
  - nach Neuaufbau: Konfigurieren 3:42, Debug-Bau grün 6:37 (inkl. erneutem Konfigurieren über ZERO_CHECK).
- **`windows-vs-x64-debug_clangcl_asan`:** Konfigurieren grün, `CMAKE_GENERATOR_TOOLSET=ClangCL`.
- **Plattformwechsel leer → `x64`** im selben Build-Ordner: CMake bricht ab („Does not match the platform used
  previously“). Deshalb vergleicht die Prüfung auch Plattform und Toolset.
- **W305:** Generator (glfw) und Plattform (catch2) im Unterbau-Cache verfälscht → beide entfernt und neu aufgebaut,
  Konfigurieren grün in 23 s; passende Unterbauten → keine Meldung.
- **E221:** Datei im Unterbau exklusiv gesperrt → W305, dann E221 mit Pfad und Abhilfe; nach Aufheben der Sperre
  sauberer Neuaufbau.
- **Voller Selbsttest** `craft-selftest --fresh`: Phasen 1–13 PASSED, 1:19 (erste Fassung mit E221-Abbruch) und 1:39
  (W305). Den Selbsttest berühren die VS-Presets nicht; er lief wegen `Fetch.cmake` und vor dem Tag.
- **Nicht geprüft:** Visual-Studio-IDE (Ordner öffnen) bei Preset ohne Generator — die Microsoft-Doku sagt dazu
  nichts; Linux (keine Änderung dort).

## Stolperfallen

- **`strategy: external` ist für Ninja in der IDE gedacht** (Microsoft: „set“ mit VS-Generatoren). Unter einem
  VS-Generator ignoriert CMake damit Architektur und Toolset ganz. Der Fehler war seit Anlage der Presets da und fiel
  nur nicht auf, weil x64 die Vorgabe des Generators ist.
- **Ohne Generator-Zeile wählt CMake < 4.2 bei nur VS 2026 NMake** — still, die Meldung kam erst als „nmake not
  found“. Erst `set` macht den Fehlgriff sichtbar.
- **`--fresh` leert nur den obersten Cache.** FetchContent-Unterbauten behalten Generator und Plattform. Den obersten
  Cache prüft CMake, bevor CMakeCraft eine Zeile läuft — dort kann CMakeCraft nichts melden.
- **`cmake_policy(GET CMP0168)`** ist unter CMake < 3.30 ein Fehler; Mindestfassung des Projekts ist 3.26.
- **ZERO_CHECK konfiguriert neu**, wenn sich Module ändern, während ein Bau läuft — der Demo-Bau lief so ungeplant
  schon mit der neuen Prüfung (positiver Nebenbefund).
- **Heredoc-Hook:** Python-Skripte mit `\n` im Heredoc werden abgewiesen; Patch-Skripte mit Write ablegen (bekannt aus
  Session 12, diesmal ohne Leerzeichen-Folgen).
- **Hook-Bedarf:** keine Regel diesmal von Hand durchgesetzt; kein neuer Kandidat.

## Zusammenarbeit

- LumiViz S285 (Lead) per Nachricht unterrichtet: Ergebnis, Nachtrag W305 und was LumiViz beim Pin-Wechsel tut (Pin
  v0.16.2 nach dem Tag; sechs Zeilen `strategy` von `external` auf `set`; je VS-Build-Ordner einmal `--fresh`, vorher
  Visual Studio schließen; CMake ≥ 4.2). Notiz: `side-session-notes/…/CC13_vs-generator-generisch_v0.16.2.md`.
- `../sync_ns_cc`: unberührt (gestoppt; Hinweis des Hooks auf die Stopp-Nachricht von NOVA nicht bearbeitet).

## Offene Punkte / Plan für die nächste Session

1. Commit und Tag `v0.16.2` (Patrik); danach Pin-Wechsel in LumiViz (LumiViz-Seite).
2. Fünf weitere Konsumenten tragen noch `"generator": "Visual Studio 17 2022"` und `external`: Code2Diagram,
   HoerTest_Helper, Point-and-Click, SichtTest_Helper, Skinz. Unter nur VS 18 baut dort kein VS-Preset.
3. Verhalten der VS-IDE bei Preset ohne Generator einmal von Hand prüfen (Ordner in VS 18 öffnen, Preset wählen).
4. Aus Session 12 weiter offen: `TestCreate.md` (`gtest`, E001), uneinheitliche Vergabe von E301/E302.
