# Pull Request

## What changes, and why?

<!-- Short and specific. Example: "A local external with backslashes in path
     was silently treated as missing — E214 instead of a hint at the way the
     path is written." -->

## Related issue

<!-- Closes #123 — please fill in if there is one. Changes to the Solution.json
     schema require an issue beforehand. -->

## Kind of change

- [ ] Bug fix in the build system
- [ ] New feature
- [ ] Change to the `Solution.json` schema
- [ ] Documentation
- [ ] Cleanup without a change in behaviour

## Checklist

- [ ] `cmake --preset craft-selftest` runs without errors
- [ ] The demo solution configures **and** builds with at least one preset
      (which one: …)
- [ ] New behaviour has a phase test
- [ ] New/changed error codes are in `cmake/core/Errors.cmake` **and** in
      `docs/de/guide/references/ErrorCodes.md`
- [ ] The module documentation concerned below `docs/de/guide/module/` is up to date
- [ ] Build system modules refer to `${CMAKECRAFT_DIR}`, not to
      `${CMAKE_SOURCE_DIR}/cmake/…`
- [ ] No absolute paths, no local peculiarities
- [ ] No binary files, no third-party material — for third-party code taken over:
      origin in the file header **and** an entry in `THIRD_PARTY_NOTICES.md`

## For changes to the `Solution.json` schema

- [ ] New fields are optional and have a sensible default
- [ ] Existing fields were not renamed and did not change their meaning
- [ ] `docs/de/guide/references/Solution_Schema.md` is up to date
- [ ] `docs/de/guide/cheatsheets/Solution_Cheatsheet.md` is up to date
- [ ] `templates/Solution.json` shows the new field if it is of general use

<!-- Existing projects raise their cmakecraft.pin at some point. What happens
     then with a Solution.json that does not know your new field? -->

## What did you test it with?

<!-- Operating system, compiler, generator, presets used. And if you built a
     Solution.json of your own for testing: feel free to paste it here. -->

## What should I look at in particular during the review?

<!-- Optional, but helpful. -->
