# CMakeCraft_Session17_2026-12-26_qt-uebersetzungen

> **Zeitraum:** 2026-12-26 bis 2026-12-27 · **Status:** abgeschlossen, Tag v0.21.0 gepusht (`2b9b5d8`)  
> **Tests am Ende:** voller Selbsttest `craft-selftest` Phasen 1–14 PASSED (clang/Ninja), Phase 14 auch unter MSVC  
> **Basis:** `master` @ `0b64ad8` (v0.20.0) → v0.21.0
>
> Auftrag von SichtTest_Helper (`../sync_sichttest`, CC-15): Qt-Übersetzungen (`.ts`) als Bauschritt. Danach die
> deutschen Reste in Skripten, Vorlagen, Presets und GitHub-Formularen auf Englisch umgestellt (nach v0.21.0, kein Tag).

## Schwerpunkt

Ein Target nennt seine `.ts`-Dateien in `Source.cmake` unter `<Target>_TRANSLATIONS`. `lrelease` und `rcc` bauen sie als
`:/i18n/<name>_<Sprache>.qm` ein, dazu je Sprache einmal `:/i18n/qtbase_<Sprache>.qm` mit den Texten von Qt selbst. Das
gilt für Libraries, Executables, Apps und Tests; ohne die Liste ändert sich nichts.

## Entscheide

- **QT1 a (Patrik):** eigene Liste in `Source.cmake`, nicht unter `_SOURCES`.
- **Beim Bau festgelegt:** Die Sprache kommt aus dem Dateinamen, nicht aus dem Attribut `language` der Datei, weil der
  Name den Pfad im Programm bestimmt. Unfertige Texte bleiben in der Sprache des Quelltexts (`-nounfinished`).

## Neu und geändert

- **`project/Translations.cmake` 1.0.0:** prüft die Liste, aufgerufen nach den Externals des Targets.
- **`Qt6.cmake` 1.2.0:** `_Qt6_configure_translations()` legt den Bauschritt an.
- **`SourceCollect` 1.1.0** liest die Liste; `LibraryCreate` 1.2.0, `ExecutableCreate` 1.1.0, `AppCreate` 1.2.0,
  `TestCreate` 1.2.0 rufen das Modul auf; `SourcePackage` 1.0.2, `Errors` 1.1.9.
- **Fehlercodes:** neu E110 (Target ohne Qt6), E111 (Dateiname ohne Sprache oder doppelt), E506 (Qt ohne `lrelease` oder
  `qtbase`-Katalog); erweitert E108 (fehlende `.ts`) und E106 (Quellpaket einer Library mit Übersetzungen).
- **Selbsttest Phase 14** (`phase14.cmake` 1.0.0).
- **Doku de/en:** neu `Translations.md` und `Phase14_doc.md`; `ErrorCodes.md` 1.14.0, `Qt6_Integration.md` 1.1.0 (§5.8),
  `SourceCollect.md` 1.1.0, `Qt6_cmake.md` 1.2.0, weitere Modul-Dokus, Pin-Beispiele v0.21.0.

## Skripte und Vorlagen englisch (nach v0.21.0)

Entscheid Patrik: alles umstellen, die deutschen Dokumentationen bleiben.

- **`templates/consumer/`:** Bootstrap samt Meldungen, `CMakeLists.txt` (`MyProject`), `cmakecraft.pin`. Bestehende
  Projekte behalten ihre deutsche Kopie, bis sie die Vorlage neu übernehmen; am Ablauf ändert sich nichts.
- **Kommentare** in `CMakeCraft.cmake`, `TestCollect`, `TestCreate`, `LibraryCreate`, `hooks/prefetch/googletest.cmake`,
  `MinimalWindow/src/main.cpp` (dort auch der Fenstertitel), `.gitignore`, `.gitattributes`.
- **Presets** (Beschreibungen), **`.githooks/pre-commit`**, **GitHub-Formulare** samt Pull-Request-Vorlage;
  `frage.yml` heißt jetzt `question.yml`, die Links zeigen auf `docs/en`.
- **Doku:** Zitate der geänderten Meldungen in `Doku_Standard.md` 1.0.2 und `Neues_Projekt_Guide.md` 1.5.8 (de/en).
- **Weiter deutsch:** `docs/de`, `README_de.md`, `BUILDING.md`, die READMEs unter `templates/`, `CONTRIBUTING.md`,
  `SECURITY.md` und weitere Markdown-Dateien ohne englische Fassung.

Geprüft: Bootstrap ohne erreichbare Quelle, über Fallback, aus dem Cache, mit Override und mit falschem Override; Hook mit
allen vier Hinweisen (git durch ein Skript ersetzt); beide Preset-Dateien; `MinimalWindow` übersetzt. Die Formulare sind
nicht auf GitHub angesehen.

## Verifikation

- **Zuerst rot:** Phase 14 schlug gegen den alten Code fehl und lief danach grün.
- **Voller Selbsttest** Phasen 1–14 PASSED (clang/Ninja). Danach änderten sich nur Doku und der Kopf von
  `CMakeCraft.cmake`; mit diesem Stand lief noch Phase 1.
- **Phase 14 mit Visual Studio 18 2026/MSVC** PASSED. Dauer: 30 s (Ninja), 80 s (Visual Studio).
- **Qt ohne `lrelease`** von Hand geprobt: bricht mit E506 ab.
- **Kopie von SichtTest_Helper** mit der neuen Zeile: Konfigurieren und Bau Exit 0, zweiter Bau ohne Arbeit.
- **Bei SH bestätigt** (`SH-20261226-2358-…`): Pin v0.21.0, Bau clang/Ninja, Selbsttest 210 Prüfungen, Anzeige deutsch.
- **Nicht geprüft:** LumiViz, Linux, macOS, die übrigen Phasen unter MSVC.

## Stolperfallen

- **Statische Library (auch der Core einer App):** Ohne `Q_INIT_RESOURCE(<Target>_i18n)` im Programm lässt der Linker die
  Ressource weg.
- **Gleicher Dateiname in zwei Targets eines Programms** ergibt denselben Ressourcenpfad, geladen wird nur eine. Das Modul
  prüft das nicht (dokumentiert in `Translations.md` §6).
- **Variablenpräfix ist der volle Target-Name**, auch bei Apps: `<App>.Core_TRANSLATIONS`, `<App>.<Test>_TRANSLATIONS`.
- **Hook-Bedarf, vierter Fall:** Zeilenverweise der Doku (`Datei.cmake:NN`) wieder mit einem Wegwerfskript nachgezogen.
  Gefunden, nicht behoben: `CMakeCraft.cmake:132–133` in `Konzept_Versionierter_Bezug.md` und `:133` in
  `System_Externals_Concept.md` (de/en) zeigen in den Changelog; er wächst mit jeder Fassung. Besser ohne Zeilennummer.

## Zusammenarbeit

- `../sync_sichttest`: Tag an SH gemeldet, LV und CS zur Kenntnis; CC-Hälfte von `STATUS.md` nachgeführt.
- LumiViz hat einen eigenen Weg (`Language.cmake`, `:/language/…`); er läuft weiter, eine Umstellung ist freiwillig.

## Offene Punkte / Plan für die nächste Session

1. LumiViz gegen v0.21.0 konfigurieren und bauen, auch unter MSVC.
2. Werkzeug für die Zeilenverweise der Doku.
3. Bootstrap bei SH: beim ersten Lauf scheiterten beide Quellen (GitHub 128, lokal „Access violation“), der nächste gelang.
   Dritte Beobachtung zu CC-8, Ursache offen.
4. Weiter offen aus Session 16: unbekannte Feldnamen bleiben still; `target` in `tests[]` und `platforms` an einer Library
   haben keine Wirkung; Presets beim nächsten Pin-Wechsel der Konsumenten nachziehen.
