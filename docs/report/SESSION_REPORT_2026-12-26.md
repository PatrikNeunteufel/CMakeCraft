# CMakeCraft_Session14_2026-12-25_vs-presets-generator

> **Zeitraum:** 2026-12-25 bis 2026-12-26 · **Status:** abgeschlossen  
> **Tests am Ende:** voller Selbsttest `craft-selftest` Phasen 1–13 PASSED für v0.16.3 (1:51) und v0.16.4 (1:55)  
> **Basis:** `master` @ `a935fa0` (v0.16.2) → v0.16.3 (`81200a8`) → v0.16.4 (`1f12521`), beide getaggt und gepusht
>
> Auftrag von Novaseed (NOVA_Session101, als Seitensitzung gestartet) über `../sync_ns_cc`: VS-Presets ohne Generator
> scheitern in Visual Studio (BP2 a), danach IntelliSense-Modus für clang++ (IM1).

## Schwerpunkt

**v0.16.3: Generator fest in `windows-vs-base`.** v0.16.2 hatte die Generator-Zeile gestrichen, damit CMake die neueste
VS-Fassung nimmt. Visual Studio (Ordner öffnen) sucht aber nicht wie CMake, sondern nimmt Ninja und bricht mit `-A x64`
ab. Der offene Punkt 3 aus Session 13 (IDE-Verhalten ungeprüft) war genau dieser Fehler.

**v0.16.4: IntelliSense-Modus.** Visual Studio liest den Code der clang++-Presets als C++17; ein Vendor-Block in
`win-ninja-clang` behebt das.

## Entscheide (Patrik)

- **GN1 a:** `"generator": "Visual Studio 18 2026"` an einer Stelle, in `windows-vs-base`. Verworfen: b (ohne Generator,
  VS-Presets nur für die Kommandozeile) und c (Generator aus einer Datei, über Umgebungsvariable gewählt; verlangt
  Preset-Version 7, und ohne die Datei lässt sich kein Preset mehr lesen). Die automatische Wahl der VS-Fassung entfällt.
- **IM1 a:** Vendor-Block in die Vorlage, nicht nur in Novaseed.
- **Konsumenten:** nur LumiViz sofort informiert (steht auf v0.16.2 und hat den Fehler); die übrigen beim nächsten
  Pin-Wechsel.

## Neu und geändert

- **`CMakePresets.json`** (Vendor-Version 0.2.2): Generator in `windows-vs-base`; `vendor`-Block
  `microsoft.com/VisualStudioSettings/CMake/1.0` mit `intelliSenseMode: windows-clang-x64` in `win-ninja-clang`.
- **`CMakeCraft.cmake` 0.16.4**, Pin-Vorlage v0.16.4. Kein Modul geändert.
- **Doku de/en:** `Neues_Projekt_Guide.md` 1.5.2 (§2, §5.1 Schritt 5 mit Wechsel der VS-Fassung, Troubleshooting),
  `CMakePresets.md` 1.1.4 (§8.2), `CMakeUserPresets.md` 1.0.3 (§3.3), `Getting_Started.md` 1.0.7; nur deutsch:
  `BUILDING.md` (§1, §3, §6), `templates/consumer/README.md`.

## Verifikation

- **Ursache belegt:** Das Preset-Schema in Visual Studio 18.13 (`Microsoft.VisualStudio.CMake.CMakeSettings.dll`) sagt
  zu `generator`: „For version 3 it defaults to Ninja“. Die Microsoft-Doku im Netz nennt das nicht.
- **In der IDE beobachtet** (eigene `devenv`-Fenster, kleine Projekte unter `out/`, danach entfernt):
  - ohne Generator: Cache auf Ninja + x64, keine Projektdateien; gelöscht werden Cache, `CMakeFiles` und `.cmake`,
    Programme bleiben;
  - mit Generator: generiert im leeren und im gebauten Ordner, auch mit ClangCL; einen Ninja-Cache räumt die IDE selbst.
- **v0.16.3, echte Preset-Datei:** alle sechs x64-VS-Presets generieren (CMake 4.3.1-msvc1). ARM64 bricht ab, die
  Werkzeuge sind nicht installiert.
- **v0.16.4:** die drei `windows-ninja-*-clang`-Presets konfigurieren und bauen, CMake 4.1.2 und 4.3.1-msvc1.
- **Von Novaseed bestätigt:** Fehlerliste von 16 auf 0; Umschalten des Presets im laufenden VS lässt den alten Ordner
  stehen. Eine Leerung am 26.12. um 00:12 kam vom Befehl „Cache löschen und neu konfigurieren“, der den ganzen Ordner
  leert. Ob das auch die Leerung am 25.12. erklärt, ist nicht belegt.
- **Nicht geprüft:** Demo-Solution nicht neu konfiguriert (nur Preset-Datei und Doku geändert); Linux; ARM64.

## Stolperfallen

- **Ein offener Prüfpunkt ging mit in die Auslieferung.** Session 13 hat das IDE-Verhalten als ungeprüft notiert und
  v0.16.2 trotzdem ausgeliefert. Änderungen an VS-Presets immer auch in der IDE prüfen: `devenv.exe <Ordner>`
  konfiguriert beim Öffnen von selbst, das Ergebnis steht im `CMakeCache.txt`; das Preset wählt
  `.vs/ProjectSettings.json` (`CurrentProjectSetting` = `displayName` des Build-Presets).
- **Der Generator „Visual Studio 17 2022“ nimmt auch eine VS-18-Installation**, wenn CMake neu genug ist (gemessen mit
  4.3.1-msvc1 und installiertem v143; 4.1.2 bricht ab). Ob das bei der nächsten VS-Fassung wieder gilt, ist offen.
- **`-G` mit anderer Fassung im selben Bauordner** braucht `--fresh`.
- **Git Bash wandelt `/m:1` in einen Pfad um**, MSBuild bricht ab; `-m:1` schreiben.
- **Hook-Bedarf:** kein neuer Kandidat; der Heredoc-Hook hat zweimal gegriffen.

## Zusammenarbeit

- **`../sync_ns_cc`:** C5 und C6 erledigt, von CC nichts offen. Der Sync läuft weiter, Leitung NOVA.
- **LumiViz S309** per Nachricht unterrichtet (Pin v0.16.4, Generator-Zeile, Vendor-Block). Der Bauordner
  `windows-vs-x64-debug_clangcl_asan` steht dort auf Ninja und braucht einmal `--fresh`.

## Offene Punkte / Plan für die nächste Session

1. Novaseed: Prüfung 4 aus BP2 a (`windows-vs-x64-release_dynamic` in Visual Studio, `AnflugEigen`); Ergebnis kommt
   über den Sync.
2. LumiViz: Umstellung auf v0.16.4 (Entscheid dort).
3. Beim nächsten Pin-Wechsel nachziehen: Code2Diagram (v0.11.1), HoerTest_Helper (v0.14.1), Point-and-Click (v0.9.0),
   SichtTest_Helper (v0.13.1), Skinz (v0.15.0). Sie nennen „Visual Studio 17 2022“ und setzen `strategy: external`
   (das ClangCL-Preset baut dort mit `cl`).
4. Aus Session 12 weiter offen: `TestCreate.md` (`gtest`, E001), uneinheitliche Vergabe von E301/E302.
