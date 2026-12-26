# CMakeCraft

> **German:** [README_de.md](README_de.md)

**A modular CMake build system that builds its solution from a JSON file.**

Instead of spreading CMake code across a dozen `CMakeLists.txt` files, a project
describes in **one** `Solution.json` what it consists of — libraries,
executables, app containers, tests, dependencies and external libraries.
CMakeCraft reads that file and creates the targets from it.

This shrinks a project's top-level `CMakeLists.txt` to three lines:

```cmake
cmake_minimum_required(VERSION 3.26)
project(MyProject LANGUAGES NONE)   # name/version come from Solution.json
include("${CMAKE_CURRENT_LIST_DIR}/CMakeCraftBootstrap.cmake")
```

> **Status:** in active development, a single-developer project. The API
> (the `Solution.json` schema) is not frozen yet; versions are marked as Git
> tags so that projects can stay on a fixed state.

---

## What It Is Good For

Build systems that have grown over time share a recurring pattern: the
definition of a target lives in three places, nobody remembers why an include
path is set, and adding a new program means copying an existing `CMakeLists.txt`
and hoping for the best.

CMakeCraft turns this around:

- **A single source of truth.** What is not in `Solution.json` does not exist.
  Targets, dependencies, externals and test runs are in one place and can be
  read in one go.
- **Understandable errors instead of CMake noise.** Errors have numbered codes
  with an explanatory text — `E104 Source.cmake not found (mode=explicit)`
  instead of an error message from the depths of the generator.
  Reference: [ErrorCodes.md](docs/en/guide/references/ErrorCodes.md).
- **One way to handle external libraries**, wherever they come from: local in
  the project folder, via `git clone` while configuring, from a system
  installation via `find_package`, or as a prebuilt package.
- **Explicit source file lists.** Globbing is deliberately not the default: a
  new file is added to the list. In return, the build notices when a file
  disappears.
- **Reusable across projects.** The build system does not live in the project;
  the project fetches a pinned version of it (see below).

The main platform is Windows (MSVC, Clang-CL, Ninja); Linux (GCC/Clang) and
macOS are intended and covered by the presets, but are not built regularly.

---

## Adding It to a Project

Copy three files into the project root — templates are in
[`templates/consumer/`](templates/consumer/):

| File | Purpose |
|---|---|
| `CMakeCraftBootstrap.cmake` | fetches CMakeCraft in the pinned version, use it unchanged |
| `cmakecraft.pin` | **the** version declaration — a Git tag plus the sources to fetch from |
| `CMakeLists.txt` | the three lines from above |

`cmakecraft.pin` is the only place that states the build system version:

```cmake
set(CMAKECRAFT_VERSION "v0.21.0")
set(CMAKECRAFT_GIT_URL "https://github.com/PatrikNeunteufel/CMakeCraft.git")
set(CMAKECRAFT_FALLBACK_PATHS "../CMakeCraft")
```

On the first configure, CMake clones this tag to
`.externals/cmakecraft/v0.21.0/` and loads the entry point `CMakeCraft.cmake`
from there. After that everything is cached and the build works offline.
**Changing the version means changing one line in the pin** — no copying, no
syncing, no submodule.

If you work on the build system itself, bypass pin and cache:

```bash
cmake --preset <preset> -DCMAKECRAFT_LOCAL_DIR=../CMakeCraft
```

CMakeCraft then comes directly from the working copy.

**Complete guide for a new project:**
[docs/en/guide/userguides/Neues_Projekt_Guide.md](docs/en/guide/userguides/Neues_Projekt_Guide.md)

---

## What a Solution Looks Like

```jsonc
{
  "schemaVersion": "1.0",
  "solution": { "name": "MyProject", "version": "0.1.0" },
  "settings": {
    "standards": { "cxx_standard": 20 },
    "sources":   { "mode": "explicit" }
  },

  "externals": {
    "doctest": { "path": "externals/doctest" },
    "glfw":    { "git": "https://github.com/glfw/glfw.git", "tag": "3.4" },
    "qt6":     { "system": true, "package": "Qt6", "components": ["Core", "Widgets"] }
  },

  "libraries": [
    { "name": "BasicLogger", "type": "INTERFACE",
      "public_headers": "projects/libs/BasicLogger/include" }
  ],

  "executables": [
    { "name": "MyTool", "path": "projects/exec/MyTool/src",
      "dependencies": ["BasicLogger"], "externals": ["glfw"] }
  ]
}
```

The three externals lines show three ways to obtain a library: **local**,
**git**, **system**. The fourth is a prebuilt package in a pinned version, see
[Packages.md](docs/en/guide/references/Packages.md). On top of that there are
app containers (`apps`) — core library, runner, tests and precompiled header as
one unit — and standalone test targets (`tests`) for doctest, GoogleTest and
Catch2.

All fields: [Solution_Schema.md](docs/en/guide/references/Solution_Schema.md) ·
Short version: [Solution_Cheatsheet.md](docs/en/guide/cheatsheets/Solution_Cheatsheet.md)

---

## Trying Out This Repository

CMakeCraft builds itself — its own `CMakeLists.txt` is just as thin as the one a
consumer writes, and the included `Solution.json` is a demo solution with
libraries, executables, an app container and tests.

```bash
git clone https://github.com/PatrikNeunteufel/CMakeCraft.git
```

```bash
cmake --preset craft-selftest
```

The preset configures with `RUN_BUILD_SYSTEM_TESTS=ON` and runs **phase tests
1–14** along the way: fourteen checks with which the build system examines
itself — JSON evaluation, target creation, externals, app containers, tests,
packages. If configuring completes without errors, the build system is healthy.
For a single phase, add `-DTEST_PHASE=5`.

> **Two demo programs need BASS.** `MinimalConsole` and `consolePlayer` link
> against the proprietary audio library BASS, which must not be redistributed
> here. **Configuring** and the phase tests work without it; only a full
> `cmake --build` fails. To build the two programs, see
> [`externals/bass/SETUP.md`](externals/bass/SETUP.md) (in German). If you do
> not need them, set them to `"skip": true` in `Solution.json`.

More presets (Visual Studio, Ninja, MSVC/Clang, Linux) are in
[`CMakePresets.json`](CMakePresets.json). For local paths — Qt, vcpkg — copy
`CMakeUserPresets.example.json` to `CMakeUserPresets.json`.

---

## Repository Layout

| Path | Content |
|---|---|
| `CMakeCraft.cmake` | entry point, self-locating — the only way in |
| `cmake/core/` | foundation: error codes, debug output, JSON evaluation, validation, compiler options, output directories |
| `CMakeCraftPackage.cmake` | consumes prebuilt packages, also usable without CMakeCraft |
| `cmake/project/` | `Solution.json` → targets: libraries, executables, apps, tests, packages, documentation target |
| `cmake/externals/` | orchestrator plus the handlers `local/`, `fetched/`, `system/`; PreFetch/PostFetch hooks; include definitions |
| `cmake/buildSystemTest/` | phase tests 1–14 |
| `templates/` | templates to copy: `consumer/` (bootstrap), `App/` (app container), `Source_*.cmake`, `Solution.json` |
| `projects/`, `Solution.json` | the demo solution |
| `externals/` | local externals of the demo solution (doctest, glad, Lua headers, calcext; BASS as instructions only) |
| `docs/` | the documentation |

## Documentation

The leading language is **German** (`docs/de/`); `docs/en/` is the translation
and may lag behind.

| Area | Who it is for |
|---|---|
| [docs/en/guide/](docs/en/guide/) | I **use** the build system — guides, references, cheat sheets, module docs |
| [docs/en/konzepte/](docs/en/konzepte/) | I **change** the build system — guidelines, architecture concepts |
| [docs/en/autorenwerk/](docs/en/autorenwerk/) | I **write** code or documentation — blueprints and coding standards, independent of any project |

Starting points: [Getting_Started.md](docs/en/guide/userguides/Getting_Started.md) ·
[Neues_Projekt_Guide.md](docs/en/guide/userguides/Neues_Projekt_Guide.md) (new project guide) ·
[Glossar.md](docs/en/guide/references/Glossar.md) (glossary)

## Contributing

Bug reports and suggestions are welcome — see
[.github/CONTRIBUTING.md](.github/CONTRIBUTING.md) (in German). For anything
beyond a typo, please open an issue first: `Solution.json` is a public
interface, and changes to it affect every project that uses CMakeCraft.

---

## License

CMakeCraft is available under either **MIT** ([LICENSE-MIT](LICENSE-MIT)) or
**Apache-2.0** ([LICENSE-APACHE](LICENSE-APACHE)), at your option.

A project that uses CMakeCraft to build does **not** become a derivative work
and does not have to adopt either of these licenses. A build system does not
generate code that ends up in your binaries.

The included demo solution contains third-party code with its own terms and
refers to the proprietary **BASS**, which is not part of this repository.
Full list: **[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)** (in German).

Unless you explicitly state otherwise, any contribution you submit for inclusion
is licensed under the same two licenses.
