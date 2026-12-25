# Konsumenten-Vorlage

Diese drei Dateien sind alles, was ein Projekt braucht, um CMakeCraft zu nutzen.
Kopiere sie in den **Root** deines Projekts:

```bash
cp templates/consumer/CMakeCraftBootstrap.cmake  <dein-projekt>/
cp templates/consumer/cmakecraft.pin             <dein-projekt>/
cp templates/consumer/CMakeLists.txt             <dein-projekt>/
```

| Datei | Anpassen? |
|---|---|
| `CMakeCraftBootstrap.cmake` | **nein** — unveraendert uebernehmen |
| `cmakecraft.pin` | **ja** — Version (Git-Tag) und ggf. Fallback-Pfade |
| `CMakeLists.txt` | Kommentarkopf und Name in `project(<Name> LANGUAGES NONE)` — die Zeile selbst ist Pflicht (seit v0.13.0, sonst E005) |

Dazu kommt eine `Solution.json` — die beschreibt, *was* gebaut wird. Vorlage:
[`../Solution.json`](../Solution.json).

Die vollstaendige Anleitung mit allen weiteren Dateien (`CMakePresets.json`,
`.gitignore`, `clang-format`) steht in
[`docs/de/guide/userguides/Neues_Projekt_Guide.md`](../../docs/de/guide/userguides/Neues_Projekt_Guide.md).

## Warum kein Snapshot mehr?

Frueher trug jedes Projekt eine Kopie des `cmake/`-Ordners. Das ging so lange
gut, bis zwei Projekte auseinanderliefen. Jetzt steht in `cmakecraft.pin` nur
noch **welche Version** gelten soll; geholt wird sie beim Konfigurieren nach
`.externals/cmakecraft/<version>/`. Divergenz ist damit technisch ausgeschlossen
statt nur verboten.

Hintergrund: [`docs/de/konzepte/Konzept_Versionierter_Bezug.md`](../../docs/de/konzepte/Konzept_Versionierter_Bezug.md).

## Pin heben: Presets nachziehen

Der Pin hebt nur die Module. `CMakePresets.json` ist eine Kopie im Projekt und
bleibt, wie sie ist. Nennt der Changelog der neuen Version (Kopf von
`CMakeCraft.cmake`) eine Aenderung an den Presets, sie von Hand uebernehmen.

Seit v0.16.3 nennt `windows-vs-base` den Generator `"Visual Studio 18 2026"`, und
alle `windows-vs-*`-Presets erben ihn (CMake ab 4.2). Die Zeile muss da sein: Ohne
sie nimmt Visual Studio beim Oeffnen des Ordners Ninja und bricht ab (Presets aus
v0.16.2). Fuer eine andere VS-Fassung diese eine Zeile aendern. Seit v0.16.2 setzen
die Presets `architecture` und `toolset` mit `"strategy": "set"`. Ein Build-Ordner
von einem anderen Generator oder aus der Zeit vor v0.16.2 wird einmal
mit `cmake --preset <preset> --fresh` konfiguriert. Unterbauten von FetchContent
(`_deps/*-subbuild`) mit altem Generator entfernt CMakeCraft dabei selbst (W305).

Seit v0.16.4 traegt `win-ninja-clang` einen `vendor`-Block mit
`"intelliSenseMode": "windows-clang-x64"`. Er betrifft nur die Anzeige in Visual
Studio: Ohne ihn liest IntelliSense den Code der clang++-Presets als C++17.

## Am Build-System selbst arbeiten

Wenn du CMakeCraft parallel zum Projekt aenderst, willst du nicht bei jeder
Aenderung einen Tag setzen. Dafuer gibt es den Override — er umgeht Pin und
Cache und nutzt deine Arbeitskopie direkt:

```bash
cmake --preset <dein-preset> -DCMAKECRAFT_LOCAL_DIR=../CMakeCraft
```
