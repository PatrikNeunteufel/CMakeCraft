# CMakeCraft_Session12_2026-12-16_discover-testfaelle

> **Zeitraum:** 2026-12-16 (mit einer Pause 15:45–17:49) · **Status:** abgeschlossen  
> **Tests am Ende:** voller Selbsttest `craft-selftest` Phasen 1–13 PASSED (Ninja/Clang 23.1.7); Phase 13 PASSED mit
> Generator `Visual Studio 18 2026` (MSVC); Novaseed Prüfung 1–4 bestanden  
> **Basis:** `master` @ `e307a53` → `cc9cde8` (v0.16.0) → `4f394e3` (v0.16.1); Commits, Tags und Push durch Patrik
>
> Auftrag von Novaseed über `../sync_ns_cc` (neuer Abschnitt, Leitung NOVA): Testfälle einzeln bei CTest anmelden,
> damit jeder Fall eine eigene Grenze hat (Entscheid ZG1 a in Novaseed; `NovaSimulation_Tests` braucht 91–104 s bei
> 90 s Grenze). Daneben: Hörtest-Sync für CC abgeschlossen.

## Schwerpunkt

**v0.16.0 / v0.16.1: Feld `discover`.** Mit `"discover": true` an einem Eintrag in `tests[]` oder
`apps[].tests.targets[]` wird jeder Testfall ein eigener CTest-Test `<Ziel>: <Fall>`, für catch2, googletest und
doctest; `timeout`, `labels` und `parallel` gelten je Fall. v0.16.0 setzte die Eigenschaften über die Namensliste der
Frameworks und verlor sie bei Fällen mit `;` im Namen (Befund Novaseed); v0.16.1 schreibt Name und Eigenschaften je
Fall zusammen.

## Sync

- **`../sync_ns_cc`** (Leitung NOVA, wieder gestartet 2026-12-16 12:39):
  - Erste Runde: Antwort auf T1–T8 (`CC-20261216-1311`), beide Seiten im Leerlauf, Freigabe Patriks (13:20), v0.16.0
    gebaut und getaggt (`CC-…-1344`, `CC-…-1447`).
  - Prüfung bei NOVA mit v0.16.0: Punkt 2 nicht bestanden (`NOVA-20261216-1453`). 4 von 35 Fällen mit `;` im Namen
    ohne Labels und Grenze; Ursache von NOVA richtig benannt.
  - Korrektur v0.16.1 (`CC-…-1519`, `-1800`, `-1812`). NOVA: Prüfung 1–4 bestanden (`NOVA-20261216-1817`), 35 Fälle
    unter `-L unit`, alle mit `TIMEOUT` 60 und Labels.
  - Beide Seiten im Leerlauf; Abschluss-Hälfte CC in `abschluss/2026-12-16-CC.md`. Bisher 1660 von 4000 Token.
- **`../sync_hoertest`** (Leitung HT):
  - Entscheid von LV (HF2 a / HF3 a, vom 2026-11-10) eingeordnet. Für CC ist nichts zu bauen: den Bezug als
    `archive` mit `runtime.dirs` kann CMakeCraft schon, und eine Auslieferung ohne Prüfwerkzeuge geht über `exclude`
    in `packages[]`.
  - `STATUS.md`: CC-1 erledigt, CC-4 (HF3 a) auf „später“. LV bestätigt (`CC-20261216-1420`).
  - Sync auf Patriks Wort abgeschlossen und gestoppt (14:45, alle drei Hälften in `abschluss/`).

## Entscheide (Patrik)

- **D1 a:** `discover` gilt für catch2, googletest und doctest.
- **Freigabe v0.16.0**, nachdem beide Seiten im Leerlauf waren.
- **D2 a:** doctest-Skript in der Fassung von `doctest.h` (2.4.12) geladen. Mit v0.16.1 wieder entfallen.
- **D4 a:** Labels über ein ctest-Verzeichnis je Target. Gebaut, durch Messung verworfen (siehe Stolperfallen).
- **D5 a:** doctest-Fälle listet CMakeCraft selbst; das Skript von doctest zerlegt Namen mit `;`.
- **D6 a:** auch Catch2-Fälle listet CMakeCraft selbst. Name und alle Eigenschaften werden je Fall zusammen
  geschrieben; googletest bleibt beim CMake-Modul.
- Hörtest: der Teil von CC ist abgeschlossen, es kommt kein Code in die Fassung.
- Von CC gesetzt, von NOVA mitgetragen:
  - die Fälle werden immer erst beim Start von ctest aufgelistet (`PRE_TEST`, kein Schalter);
  - die Platzhalter `<Ziel>_NOT_BUILT` und `<Ziel>_NO_TESTS`;
  - das Feld gilt auch für die App-Tests.

## Neu und geändert

- **v0.16.0 (`cc9cde8`)**
  - `cmake/project/TestDiscover.cmake` 1.0.0 (neu). `TestCollect`, `TestCreate`, `AppCollect` und `AppCreate`
    je 1.1.0 (Feld bzw. Parameter `DISCOVER`). `Errors.cmake` 1.1.2 (E307). `CMakeCraft.cmake` 0.16.0
    (Phasenschleife 1–13).
  - Selbsttest `phase13.cmake` (neu). Ein verschachteltes Projekt mit allen drei Rahmen, einer App, einem Target ohne
    Fall und einem ohne `discover`, offline über den Fetch-Cache dieses Baus.
  - Doku de/en: `Solution_Schema.md` §8.8, `ErrorCodes.md` E307, `Testing.md` §9.7, `TestDiscover.md` und
    `Phase13_doc.md` (neu), Modul- und Phasenübersichten. Berichtigt: E306 in Schema §13.4, `Documentation.cmake` im
    Modulbaum, `PHASE13_TEST_PASSED` in `CMakeLists.md`, Kopf von `Neues_Projekt_Guide.md`.
- **v0.16.1 (`4f394e3`)**
  - `cmake/project/TestDiscoverList.cmake` (neu): läuft beim Start von ctest und listet Catch2-Fälle
    (`--list-tests --verbosity quiet`) und doctest-Fälle (`--list-test-cases`).
    - Vor dem Zerlegen in Zeilen sind `;`, `[` und `]` maskiert.
    - Je Fall schreibt es `add_test` und `set_tests_properties` mit `TIMEOUT`, `LABELS` als Bracket-Liste,
      `RUN_SERIAL` und bei catch2 `SKIP_RETURN_CODE 4`.
    - Filter: Catch2 maskiert `\ , [ ]`; doctest `--test-case=` mit `\,`.
  - `TestDiscover.cmake` 1.1.0 neu gefasst:
    - catch2 und doctest über ein eigenes `PRE_TEST`-Include je Konfiguration;
    - googletest über `gtest_discover_tests` mit `PROPERTIES`, die Labels mit `\;` getrennt;
    - eine zweite Include-Datei gibt den Platzhaltern von googletest die Labels;
    - kein Framework-Skript mehr nötig, E307 wird nicht mehr ausgelöst (`Errors.cmake` 1.1.3);
    - `externals/doctest/scripts/` entfernt.
  - `phase13.cmake` 1.1.0:
    - Fälle mit `;` (Catch2, doctest), `,` und `[` (doctest), 14 Tests nach dem Bau;
    - die Namen sind im Test maskiert (`<SEMI>`, `<LB>`);
    - Test 6 prüft, dass ein catch2-External ohne `extras/Catch.cmake` ohne Fehler konfiguriert.
  - `CMakeCraft.cmake` 0.16.1, Pin-Vorlage v0.16.1.
  - Doku de/en nachgeführt, `TestDiscoverList.md` neu. Die englische Spiegelung und die Modul-Doku hat beide Male ein
    Hilfsagent geschrieben; ich habe stichprobenartig nachgesehen und die Phasenangabe im Kopf von
    `TestDiscover.md` berichtigt.

## Verifikation

- **Voller Selbsttest** `craft-selftest` (Ninja, Clang 23.1.7, Debug): Phasen 1–13 PASSED, für v0.16.0 und für
  v0.16.1. Phase 11 Test 5 ist wieder grün: LLVM 23 hebt die STL1000-Sperre aus Session 11 auf.
- **Phase 13 unter `Visual Studio 18 2026`** (MSVC, CMake 4.3.1): PASSED für beide Fassungen.
  - Von Hand: mit `-C Release` stehen nur die Platzhalter in der Liste, mit `-C Debug` die Fälle; die Listen sind also
    je Konfiguration getrennt.
  - `-C Debug -L cat` findet auch `Cat_Tests: gamma; with semicolon`.
- **Messungen** (`out/labelprobe/`, außerhalb Git):
  - Catch2 3.5.2, `PROPERTIES LABELS "unit\;fast\;cat"` → nur `unit`.
  - googletest-Modul, `PROPERTIES LABELS "unit\;gt"` mit Arbeitsverzeichnis Build-Root → beide Labels.
  - `LABELS` eines Verzeichnisses: nur bei Tests, deren Arbeitsverzeichnis dieses Verzeichnis ist.
  - Von Hand geschriebenes `set_tests_properties([====[X: a; b]====] … LABELS [====[unit;fast;cat]====])` → alle
    Labels, Name ganz.
  - doctest: `--test-case=<Teilname>` wählt keinen Fall und endet mit Exit 0.
- **Novaseed** (Seite NOVA, v0.16.1): Prüfung 1–4 bestanden, 45 von 45 Tests in 194 s.
- **Nicht gemessen:** Linux; Sonderzeichen `*`, `?` und ein führendes `~` in Fallnamen. Sie wirken in den Filtern von
  Catch2 und doctest als Muster, so wie in den Skripten der Frameworks.

## Stolperfallen

- **Eine Namensliste trägt keine Fallnamen:** Eine CMake-Liste zerlegt am `;`, und eine unpaarige `[` verbindet
  Einträge.
  - v0.16.0 setzte die Eigenschaften über `TEST_LIST`, und Novaseed fand den Fehler.
  - Mein Test hatte nur ein Komma im Namen, kein Semikolon. Die Grenzfälle der Namen gehören von Anfang an in den
    Selbsttest.
- **Die Messung für D4 war unvollständig:** Die Probe setzte kein `WORKING_DIRECTORY` und zeigte die Labels des
  Verzeichnisses deshalb als tragfähig. Mit dem Build-Root als Arbeitsverzeichnis (T5) greifen sie nicht. Eine Probe
  muss die Bedingungen des Ernstfalls nachstellen, hier das Arbeitsverzeichnis.
- **Stilles Grün bei doctest:** Ein Filter, der keinen Fall trifft, endet mit Exit 0. Jede Zerlegung eines Namens wird
  so zu einem grünen Test, der nichts prüft.
- **`BUILD_TESTS` ist standardmäßig aus:** Ein Selbsttest, der Tests anmelden will, muss `-DBUILD_TESTS=ON` setzen.
- **Catch2 schreibt `set(<Liste>)` ohne Wert**, wenn eine Exe keinen Fall listet, und das löscht die Variable. „Kein
  Fall“ und „nicht gebaut“ unterscheidet deshalb die Frage, ob die Exe existiert.
- **ctest `--show-only=json-v1`** liefert `TIMEOUT` als Zahl (`7.0`) und `LABELS` sortiert.
- **Ohne `-C` unter Multi-Config** bricht das GoogleTest-Modul von CMake 4.3.1 mit einem Include-Fehler ab. Das liegt
  an CMake; die Doku verlangt `-C`.
- **E306 ist belegt,** ohne ausgelöst zu werden (abgeschlossene Konzepte), deshalb E307. E307 ist seit v0.16.1 wieder
  frei von Auslösern, bleibt aber belegt.
- **Sitzungsabschluss ohne Auftrag:** Der Skill `sync-abschluss` ruft `session-abschluss` auf. Beim Hörtest-Abschluss
  habe ich ihn ausgeführt, ohne zu fragen, obwohl die Sitzung weiterlief. Der Berichtsentwurf ging so in `cc9cde8`
  mit. Ein Sync-Abschluss mitten in einer laufenden Sitzung braucht vorher die Frage, ob auch die Sitzung endet.
- **Write-Werkzeug entfernt Leerzeichen am Zeilenende**, auch auf Leerzeilen in Python-Ankern für patchlib. Zweiter
  Fall nach Session 11; diesmal kamen dadurch Zeilen nur aus Leerzeichen in den Code (bereinigt).
  - **Hook-Kandidat**, jetzt mit Wiederholung: Ein mit Write geschriebenes `.py`, das `patch(` mit mehrzeiligen Ankern
    und Leerzeilen aufruft, wird angemahnt.
  - Alternativ eine `patchlib`-Option, die Leerzeilen in Ankern leerraum-tolerant vergleicht.
- **Heredoc-Hook:** Backslashes im Python-Heredoc werden abgewiesen; Patch-Skripte als Datei schreiben.

## Offene Punkte / Plan für die nächste Session

1. Novaseed: Commit von Pin v0.16.1 und `Solution.json` (Patrik). Den Sync `ns_cc` stoppen, sobald NOVA seine
   Abschluss-Hälfte abgelegt hat.
2. Vom Hilfsagenten gemeldet, alter Bestand:
   - `TestCreate.md` nennt `gtest` statt `googletest` und für einen fehlenden Quellpfad E001 statt E303;
   - E301 und E302 sind zwischen TestCreate, AppCreate und TestDiscover uneinheitlich vergeben.
3. Hook-Kandidat Write/patchlib (oben) umsetzen.
4. Aus Session 10 weiter offen: LumiViz gegen den neuen Pin bauen; zaunfester Markdown-Scanner.
5. Hörtest: CC-4 (Auslieferung ohne Prüfwerkzeuge), sobald LV anfragt.
