# CMakeCraft_Session12_2026-12-16_discover-testfaelle

> **Zeitraum:** 2026-12-16 · **Status:** abgeschlossen  
> **Tests am Ende:** voller Selbsttest `craft-selftest` Phasen 1–13 PASSED (Ninja/Clang 23.1.7); Phase 13 PASSED mit
> Generator `Visual Studio 18 2026` (MSVC)  
> **Basis:** `master` @ `e307a53`; v0.16.0 in der Arbeitskopie, Commit und Tag durch Patrik
>
> Auftrag von Novaseed über `../sync_ns_cc` (neuer Abschnitt, Leitung NOVA): Testfälle einzeln bei CTest anmelden,
> damit jeder Fall eine eigene Grenze hat (Entscheid ZG1 a in Novaseed; `NovaSimulation_Tests` braucht 91–104 s bei
> 90 s Grenze). Daneben: Hörtest-Sync für CC abgeschlossen.

## Schwerpunkt

**v0.16.0: Feld `discover`.** Mit `"discover": true` an einem Eintrag in `tests[]` oder `apps[].tests.targets[]`
wird jeder Testfall ein eigener CTest-Test `<Ziel>: <Fall>`, für catch2, googletest und doctest. `timeout`, `labels`
und `parallel` gelten je Fall. Ohne das Feld ändert sich nichts.

## Sync

- **`../sync_ns_cc`** (Leitung NOVA, wieder gestartet 2026-12-16 12:39):
  - Ablauf: Empfang bestätigt, Antwort auf T1–T8 mit vier Punkten zur Umsetzung und einer Frage zu `ctest -C`
    (`CC-20261216-1311`). NOVA hatte keine Einwände und ruft immer mit `-C Release` auf.
  - Beide Seiten gingen in den Leerlauf. Die Freigabe Patriks hat NOVA weitergegeben (13:20). Danach Meldung
    „gebaut“ (`CC-20261216-1344`). C4 steht auf „gebaut, Commit und Tag offen“. Bisher 950 von 4000 Token.
  - **Der Sync läuft weiter:** NOVA wartet auf den Tag, hebt danach den Pin und prüft 1–4 aus dem Auftrag.
- **`../sync_hoertest`** (Leitung HT):
  - Den Entscheid von LV (HF2 a / HF3 a, vom 2026-11-10) gelesen und eingeordnet. Für CC ist nichts zu bauen: Den
    Bezug als `archive` mit `runtime.dirs` kann CMakeCraft schon, und für eine Auslieferung ohne Prüfwerkzeuge gibt es
    `exclude` in `packages[]`.
  - `STATUS.md`: CC-1 erledigt, CC-4 (HF3 a) auf „später“. LV bestätigt (`CC-20261216-1420`), Leerlauf.
  - Auf Patriks Wort den Sync abgeschlossen (`abschluss/2026-12-16-CC.md`). HT und LV hatten vorher schon
    abgeschlossen.

## Entscheide (Patrik)

- **D1 a:** `discover` gilt für catch2, googletest **und doctest**. Bei doctest muss das External
  `doctestAddTests.cmake` mitbringen, sonst E307.
- **Freigabe v0.16.0**, nachdem beide Seiten im Leerlauf waren.
- **D2 a:** das doctest-Skript in der Fassung von `doctest.h` (2.4.12) von GitHub geladen. Es ist inhaltlich gleich
  der Kopie 2.4.11 aus dem rmlui-Klon, nur mit LF statt CRLF.
- Hörtest: Der Teil von CC ist abgeschlossen, und es kommt kein Code in die Fassung.
- Von CC gesetzt, von NOVA mitgetragen:
  - Die Fälle werden immer erst beim Start von ctest aufgelistet (`PRE_TEST`), dafür gibt es keinen Schalter.
  - Die Eigenschaften setzt CMakeCraft selbst über `TEST_LIST`.
  - Fehlt die Exe, gibt es den Platzhalter `<Ziel>_NOT_BUILT`.
  - Das Feld gilt auch für die App-Tests.

## Neu und geändert (Arbeitskopie, v0.16.0)

- **Code**
  - `cmake/project/TestDiscover.cmake` 1.0.0 (neu): `_craft_discover_tests()`.
    - catch2 über `catch_discover_tests`; `Catch.cmake` aus `extras/` des Externals oder aus `Catch2_DIR`.
    - googletest über `gtest_discover_tests`.
    - doctest: eigenes `PRE_TEST`-Include um `doctestAddTests.cmake`, weil doctests eigene Funktion nur
      `POST_BUILD` kennt.
    - Alle mit `DISCOVERY_MODE PRE_TEST`, Vorsatz `<Ziel>: `, `TEST_LIST` `CRAFT_DISCOVERED_<Ziel>`.
    - Eine zweite ctest-Include-Datei je Konfiguration setzt `TIMEOUT`, `LABELS`, `RUN_SERIAL` und bei catch2
      `SKIP_RETURN_CODE 4`.
    - Platzhalter `<Ziel>_NOT_BUILT` (Exe fehlt) und `<Ziel>_NO_TESTS` (Exe listet keinen Fall), beide scheitern
      und tragen die Labels.
    - E307, wenn das Skript des Frameworks fehlt.
  - `TestCollect.cmake`, `TestCreate.cmake`, `AppCollect.cmake`, `AppCreate.cmake` je 1.1.0: Feld bzw. Parameter
    `DISCOVER`, Verzweigung bei der CTest-Anmeldung.
  - `Errors.cmake` 1.1.2 (Katalog E307). `CMakeCraft.cmake` 0.16.0 (Phasenschleife 1–13, Changelog).
    `templates/consumer/cmakecraft.pin` → v0.16.0.
  - Selbsttest `phase13.cmake` (neu). Ein verschachteltes Projekt mit allen drei Rahmen, einer App, einem Target ohne
    Fall und einem ohne `discover` nutzt den Fetch-Cache dieses Baus, offline. Es prüft:
    - Platzhalter vor dem Bau, gefunden über die Labels;
    - die Fälle nach dem Bau, ohne `[.]`, ein Komma im Namen eingeschlossen;
    - Grenze, Labels, `RUN_SERIAL` und `SKIP_RETURN_CODE` je Fall;
    - `-L`, `-R` und den Lauf, wobei `SKIP` als übersprungen zählt und `_NO_TESTS` scheitert;
    - E307.
  - Demo-External `externals/doctest/scripts/cmake/doctestAddTests.cmake` (doctest v2.4.12).
- **Doku** (deutsche Referenz durch mich; deutsche Modul-Doku und alles Englische durch einen Hilfsagenten,
  stichprobenartig geprüft):
  - `Solution_Schema.md` 1.1.0: neuer §8.8, Zeilen in §8.3, §9.8, §13.2 und §13.4. Berichtigt: §13.4 nannte E306,
    das der Code nicht auslöst.
  - `ErrorCodes.md` 1.8.0 (E307), `Guidelines.md` 1.0.3, `Solution_Cheatsheet.md` 1.2.0, `Testing.md` 1.1.0
    (neuer §9.7).
  - `Neues_Projekt_Guide.md` 1.4.4 und `Getting_Started.md` 1.0.3 (Pin-Beispiel).
  - Modul-Doku `TestDiscover.md` und `Phase13_doc.md` neu; `TestCreate.md`, `TestCollect.md`, `AppCreate.md`,
    `AppCollect.md`, `project_README.md`, `module/README.md`, `CMakeLists.md`, `buildSystemTest_README.md` und
    `cmake/buildSystemTest/README.md` nachgeführt.
  - Was der Hilfsagent am Bestand nebenbei berichtigt hat:
    - der Kopf von `Neues_Projekt_Guide.md` und von `module/README.md`;
    - `Documentation.cmake` im Modulbaum;
    - `PHASE13_TEST_PASSED` in `CMakeLists.md` §7.2.

## Verifikation

- **Voller Selbsttest** `craft-selftest` (Ninja, Clang 23.1.7, Debug): Phasen 1–13 PASSED. Phase 11 Test 5 ist
  wieder grün: LLVM ist inzwischen 23.1.7, die STL1000-Sperre aus Session 11 ist weg.
- **Phase 13 unter `Visual Studio 18 2026`** (MSVC, CMake 4.3.1, `out/vsp13`): PASSED in 2 min 39 s.
  - Von Hand: `ctest -C Release -N` zeigt fünf Platzhalter und `Plain_Tests`, weil Release nicht gebaut war;
    `-C Debug` zeigt 10 Tests. Die Listen sind also je Konfiguration getrennt.
- **Nur gelesen, nicht gemessen:**
  - dass `CatchAddTests.cmake` und `doctestAddTests.cmake` Listen in `PROPERTIES` zerlegen (Grund für den Weg über
    `TEST_LIST`);
  - dass `POST_BUILD` unter Multi-Config eine einzige Liste mit der Exe des letzten Baus schreibt (`Catch.cmake`
    3.5.2).
- **Nicht gemessen:** Novaseed gegen v0.16.0 (Seite NOVA, nach dem Tag); Linux.

## Stolperfallen

- **`BUILD_TESTS` ist standardmäßig aus:** Das verschachtelte Projekt im Selbsttest hatte zuerst null Tests. Ein
  Selbsttest, der Tests anmelden will, muss `-DBUILD_TESTS=ON` setzen.
- **Catch2 schreibt `set(<Liste>)` ohne Wert, wenn eine Exe keinen Fall listet,** und das löscht die Variable.
  Ein Test auf `DEFINED` kann „kein Fall“ deshalb nicht von „nicht gebaut“ unterscheiden. Gelöst über die Prüfung, ob
  die Exe existiert, in einer Include-Datei je Konfiguration.
- **ctest `--show-only=json-v1`** liefert `TIMEOUT` als Zahl (`7.0`) und `LABELS` sortiert. Vergleiche im Test
  müssen das ausgleichen.
- **Ohne `-C` unter Multi-Config** bricht das GoogleTest-Modul von CMake 4.3.1 mit einem Include-Fehler ab. Das liegt
  an CMake, nicht an CMakeCraft; die Doku verlangt `-C`.
- **E306 ist belegt,** ohne ausgelöst zu werden: Die abgeschlossenen Konzepte nennen ihn für „keine Source-Dateien“.
  Deshalb E307.
- **Write-Werkzeug entfernt Leerzeichen am Zeilenende**, und zwar auch auf Leerzeilen in Python-Ankern für patchlib.
  Die Quellen haben dort vier Leerzeichen, der Anker passte nicht. Das ist der **zweite Fall** nach Session 11; diesmal
  auf beiden Seiten, im Anker und im neuen Text, sodass Zeilen nur aus Leerzeichen in den Code kamen (nachträglich
  bereinigt). **Hook-Kandidat** (wie Session 11, jetzt mit Wiederholung): Ein mit Write geschriebenes `.py`, das
  `patch(` aufruft und mehrzeilige Anker mit Leerzeilen enthält, wird angemahnt. Alternativ eine
  `patchlib`-Option, die Leerzeilen in Ankern leerraum-tolerant vergleicht.
- **Heredoc-Hook:** Backslashes im Python-Heredoc werden abgewiesen. Patch-Skripte deshalb als Datei schreiben, wie
  die Regel es vorsieht.

## Offene Punkte / Plan für die nächste Session

1. Commit und Tag `v0.16.0` (Patrik). Danach den Tag an NOVA melden; NOVA hebt den Pin und prüft 1–4.
2. Vom Hilfsagenten gemeldet, alter Bestand, nicht angefasst:
   - `TestCreate.md` nennt das Framework `gtest` statt `googletest` und für einen fehlenden Quellpfad E001 statt
     E303;
   - TestCreate und AppCreate vergeben E301 und E302 uneinheitlich (`TestCreate.cmake:250`,
     `AppCreate.cmake:631/634`).
3. Aus Session 10 weiter offen: LumiViz gegen den neuen Pin bauen; zaunfester Markdown-Scanner.
4. Hörtest: CC-4 (Auslieferung ohne Prüfwerkzeuge), sobald LV anfragt.
