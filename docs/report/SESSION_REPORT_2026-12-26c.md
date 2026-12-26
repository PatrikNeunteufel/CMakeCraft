# CMakeCraft_Session16_2026-12-26_fehlercodes-eindeutig

> **Zeitraum:** 2026-12-26 · **Status:** abgeschlossen, Tag v0.20.0 gepusht (`f85df21`)  
> **Tests am Ende:** voller Selbsttest `craft-selftest` Phasen 1–13 PASSED für v0.20.0  
> **Basis:** `master` @ `271fa60` (v0.17.0) → v0.18.0, v0.19.0, v0.20.0
>
> Der offene Punkt aus Session 15, mehrfach belegte Codes, ist erledigt. Aus den Proben dazu kamen zwei weitere
> Fassungen: E001/E002 aufgeteilt und stille Lücken beim Lesen der Solution.json geschlossen.

## Schwerpunkt

| Fassung | Inhalt |
|---------|--------|
| v0.18.0 | W101, W401–W403, E003 und E400/E401 mit je einer Bedeutung, gleich für alle Target-Arten |
| v0.19.0 | E001 nur „Pflichtfeld fehlt oder ist leer“, E002 nur „Solution.json fehlt“; neu E006, E007, E108, E109 |
| v0.20.0 | Typ aller Listen, Objekte und Pfade geprüft (E004, mit Ort in der Datei); leerer `path` und leere Quelle im Paket E001 |

## Entscheide (Patrik)

Alle Vorlagen nach Option a:

- **MC1–MC6 (v0.18.0):** W113 (Target ohne Quelldateien), W114 (PCH-Header), W306 (External nicht bereit) und W404
  (`tests.targets` leer) neu; ein ungültiger `settings.sources.mode` bricht mit E004 ab; Library-Typ E003 → E004;
  App ohne `name` immer E401.
- **MD1–MD8 (v0.19.0):** E108 (Pfad existiert nicht), E006 (Feldkombination), E109 (`headers_of` ohne öffentliche Header),
  E007 (Pflichtargument einer Funktion); ungültiges JSON und das Format von `schemaVersion` E004, streng geprüft; E012
  und E215 bleiben als „nicht genau eines“; leere Felder eines Externals E001.
- **ML1–ML4 (v0.20.0):** Typen einmal zentral gegen eine Tabelle prüfen (verworfen: nur oberste Ebene; Prüfung in den
  Helfern, die den Ort nicht kennt); `null` ist ein falscher Typ; leerer `path` bricht überall ab, das Projekt-Root heißt
  `"."`; leere Quelle im Paket bricht ab.

## Verhaltensänderungen für Konsumenten

- Abbruch statt Warnung oder Stille: ungültiger `sources.mode`, `schemaVersion` wie `1.0-beta`, leeres `tag` (holte
  bisher den Standardbranch), falscher Typ (`"dependencies": "CoreLib"` verlor die Abhängigkeit), leerer `path` (nahm im
  Modus `glob` den ganzen Projektordner, bei Apps die Vorgabe).
- Die Solution.json der acht Projekte (LumiViz, SichtTest_Helper, HoerTest_Helper, Code2Diagram, Point-and-Click, Skinz,
  Novaseed, CMakeCraft) bestehen die Typprüfung und enthalten keinen leeren `path`.

## Neu und geändert

- **`Validation.cmake` 1.1.0:** Tabellen `_SOLUTION_TYPES_*`, `validate_solution_types()`, `_json_get_path_or_default()`.
- **`Solution.cmake` 1.1.3**, `LibraryCollect` 1.1.2, `ExecutableCollect` 1.0.1, `TestCollect` 1.1.1, `AppCollect` 1.1.2,
  `Packages` 1.1.2, `Documentation` 1.0.2, `Errors` 1.1.8; dazu aus v0.18.0/v0.19.0 `LibraryCreate`, `ExecutableCreate`,
  `SourcePackage`, `SourceCollect`, `Fetch` und weitere (Changelog in `CMakeCraft.cmake`).
- **`phase7.cmake` 1.4.0:** Test 9 (v0.18.0), Test 10 (v0.19.0), Test 11 (v0.20.0). Test 11 vergleicht zuerst die
  Typtabelle mit allen Stellen, an denen die Module Listen und Objekte lesen (70).
- **Doku de/en:** `ErrorCodes.md` 1.13.0, `Solution_Schema.md` 1.1.5 (§2 Typen), `Packages.md` 1.2.2, `Validation.md`
  1.1.0, `Phase7_doc.md` 1.4.0, weitere Modul-Dokus, Pin-Beispiele v0.20.0. Berichtigt: Vorgabepfad von `tests[]` in
  `TestCollect.md` (`{type}` fehlte).

## Verifikation

- **Je Fassung zuerst rot:** Der neue Test in Phase 7 schlug gegen den alten Code fehl und lief danach grün.
- **Voller Selbsttest** je Fassung: Phasen 1–13 PASSED, zuletzt für v0.20.0 in frischem Bauordner.
- **Probefälle v0.20.0:** 46 Fälle, 38 falsche Eingaben brechen mit E004 oder E001 ab, gültige laufen weiter.
- **Gegenprobe des Abgleichs:** Mit einem entfernten Tabelleneintrag bricht Test 11 ab.
- **Nicht geprüft:** MSVC, der Visual-Studio-Generator, Linux und ein Bau in einem Konsumenten.

## Stolperfallen

- **Die JSON-Helfer verbergen falsche Typen:** `_json_array_length()` und die Objekt-Helfer liefern dabei dasselbe wie bei
  einem fehlenden Feld. Neue Listen, Objekte und Pfade deshalb in `_SOLUTION_TYPES_*` eintragen. Bei Listen und Objekten
  erzwingt das der Selbsttest, bei Pfaden (`STRING`) nicht.
- **Drei Fassungen in einem Arbeitsbaum:** Ohne Zwischencommit mussten v0.18.0 und v0.19.0 als Patches in `out/`
  gesichert werden. Am Ende kam alles in einen Commit: v0.18.0 und v0.19.0 haben weder Commit noch Tag, ein Pin darauf
  schlägt fehl; v0.20.0 enthält beide. Vor der nächsten Fassung committen.
- **Hook-Bedarf:** Zeilenverweise in der Doku (`Datei.cmake:NN`) mussten in jeder der drei Fassungen nachgezogen werden,
  bisher mit Wegwerfskripten. Kandidat für ein Werkzeug, das Verweise nach einer Moduländerung prüft und nachzieht.

## Zusammenarbeit

- Kein Sync aktiv. Über v0.18.0 bis v0.20.0 ist niemand informiert.

## Offene Punkte / Plan für die nächste Session

1. LumiViz gegen v0.20.0 konfigurieren und bauen (`-DCMAKECRAFT_LOCAL_DIR=<checkout>`), auch unter MSVC; danach Pin heben.
2. Beim nächsten Pin-Wechsel die Presets nachziehen: Code2Diagram, HoerTest_Helper, Point-and-Click, SichtTest_Helper und
   Skinz (Stände im Report 2026-12-26b).
3. Unbekannte Feldnamen (`"dependancies"`) bleiben still. Eine Warnung bräuchte eine Regel für Kommentarfelder:
   Point-and-Click nutzt `//libraries`, Novaseed `_comment`. Nicht entschieden.
4. `target` in `tests[]` und `platforms` an einer Library haben keine Wirkung. Nicht entschieden.
