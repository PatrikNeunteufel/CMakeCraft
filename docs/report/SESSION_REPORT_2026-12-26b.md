# CMakeCraft_Session15_2026-12-26_testprojekte-loeschen

> **Zeitraum:** 2026-12-26 · **Status:** abgeschlossen  
> **Tests am Ende:** voller Selbsttest `craft-selftest` Phasen 1–13 PASSED für v0.17.0 (99 s)  
> **Basis:** `master` @ `e7f049a` (v0.16.4) → v0.17.0 (`e466cdf`), getaggt und gepusht
>
> Zuerst die Reste der Testprojekte aus Session 14 und der Novaseed-Session gelöscht, danach die beiden offenen Punkte
> aus Session 12 erledigt: `TestCreate.md` und die Vergabe von E301/E302.

## Schwerpunkt

**v0.17.0: ein Fehlercode je Ursache.** E301, E302 und E303 bedeuteten bei `tests[]` etwas anderes als bei App-Tests, und
derselbe Fehler hatte je nach Herkunft zwei Nummern. Jetzt gelten die App-Nummern für beide:

| Code | Bedeutung | bis v0.16.4 bei `tests[]` |
|------|-----------|---------------------------|
| E301 | App-Test ohne Framework | – |
| E302 | unbekanntes Framework | E301 |
| E303 | App-Test ohne `name` | – |
| E304 | App-Test ohne `type` | – |
| E305 | Quellpfad fehlt | E303 |
| E308 (neu) | Executable aus `source_from` fehlt | E302 |

## Entscheide (Patrik)

- **EC1 a:** Die App-Nummern gelten überall. Verworfen: b (die Nummern von `tests[]` gelten, zwei neue Codes, E305
  entfällt) und c (Code bleibt, nur der Katalog wird berichtigt).
- **Aufräumen:** 7 Einträge der Projektliste und fünf alte Probeordner in `out/` löschen; danach auch die 23 Projekte
  der Novaseed-Session.

## Neu und geändert

- **`TestCreate.cmake` 1.1.1, `TestDiscover.cmake` 1.1.1:** vier Aufrufe mit neuer Nummer.
- **`Errors.cmake` 1.1.5:** Katalog E301–E305 mit je einer Bedeutung, E308.
- **`phase7.cmake` 1.1.0:** Test 8 konfiguriert einen kleinen Konsumenten unter `<build>/phase7/`. Eine gültige Solution
  muss gelingen, danach lösen acht Fehlerfälle je genau ihren Code aus.
- **`CMakeCraft.cmake` 0.17.0**, Pin-Vorlage v0.17.0.
- **Doku de/en:**
  - `TestCreate.md` 1.1.3: `googletest` statt `gtest`, Ablauf, Context-Keys, `_check_platform_filter()`, Modulversionen
  - `ErrorCodes.md` 1.10.0, `Solution_Schema.md` 1.1.2, `Testing.md` 1.1.2, `TestDiscover.md` 1.1.1, `Guidelines.md` 1.0.6
  - `Phase7_doc.md` 1.1.0, `Getting_Started.md` 1.0.8, `Neues_Projekt_Guide.md` 1.5.3
- **Außerhalb des Repos:** 30 Einträge aus der Projektliste von Visual Studio 18 entfernt (81 → 51). Probeordner in `out/`
  (`cc7`, `v0111`, `labelprobe`, `vsp13`, `probe_vsgen`, rund 360 MB) und neun `vsprobe_…`-Ordner im Temp-Ordner der
  Novaseed-Session (rund 1,8 GB) gelöscht. Ältere Reports nennen die Ordner noch als Fundort von Protokollen.

## Verifikation

- **Test 8 zuerst rot:** gegen den alten Code brach er beim ersten Fehlerfall ab (E301 statt E302), der gültige Fall lief
  durch. Mit dem neuen Code sind alle neun Fälle grün.
- **Voller Selbsttest** in frischem Bauordner: Phasen 1–13 PASSED.
- **Konsumenten:** In den sieben Projekten mit Pin nennt keine Textdatei E301–E306; `target` und `source_from` benutzt
  keines.
- **Nicht geprüft:** MSVC, der Visual-Studio-Generator und Linux; `discover` mit unbekanntem Framework (nicht erreichbar,
  TestCreate und AppCreate fangen es vorher ab); die Projektliste im neu gestarteten Visual Studio.

## Stolperfallen

- **Aufräumen nach dem Gesuchten statt nach dem Vorhandenen:** Gesucht wurde nur nach den Ordnernamen der eigenen Session.
  Die 23 Projekte der Novaseed-Session fielen erst auf, als Patrik die Liste zeigte. Bei solchen Listen alle Einträge
  ansehen.
- **IDE-Proben hinterlassen Einträge in der Projektliste.** Wer mit `devenv.exe <Ordner>` prüft, räumt danach auch die
  Liste auf: `CodeContainers.Offline` in `%LOCALAPPDATA%\Microsoft\VisualStudio\18.0_…\ApplicationPrivateSettings.xml`.
  Vorher Visual Studio schließen, sonst kann es die Datei selbst neu schreiben.
- **Leere Treffer gegenprüfen:** Die Konsumentensuche nach E30x war zuerst leer und erst mit Kontrollbegriff belastbar.
- **CMake bricht lange Fehlermeldungen um.** Test 8 fasst Leerraum zusammen, bevor er Texte vergleicht.
- **Hook-Bedarf:** kein neuer Kandidat; der Heredoc-Hook hat einmal gegriffen.

## Zusammenarbeit

- **`../sync_ns_cc`:** Novaseed hat Prüfung 4 bestanden, BP2 a und IM1 sind erledigt, der Sync ist gestoppt (Leitung NOVA).
  Über v0.17.0 ist niemand informiert; Konsumenten müssen nichts anpassen.

## Offene Punkte / Plan für die nächste Session

1. LumiViz: Umstellung auf v0.16.4 oder neuer (Entscheid dort).
2. Beim nächsten Pin-Wechsel die Presets nachziehen: Code2Diagram (v0.11.1), HoerTest_Helper (v0.14.1), Point-and-Click
   (v0.9.0), SichtTest_Helper (v0.13.1), Skinz (v0.15.0).
3. `target` in `tests[]` wird eingelesen, hat aber keine Wirkung. Dokumentiert; ob das Feld entfällt oder eine Wirkung
   bekommt, ist nicht entschieden.
4. Weitere mehrfach belegte Codes aus `Doku_Befunde_2026-11-09.md`: W101 (rund zehn Bedeutungen), E003, W401–W403,
   E400/E401.
