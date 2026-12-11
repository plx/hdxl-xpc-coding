# Review instructions: `just` recipe modules

These checks add to the root `REVIEW.md` for changes under `commands/` (the
modules imported by the root `justfile`).

- **Thin wrappers.** Recipes call the canonical script in `Scripts/` and add
  no gate logic of their own. CI calls the scripts directly, so logic that
  lives only in a recipe silently diverges from the hosted gate.
- **Checks never mutate.** `check-*` recipes only report. Formatting, file
  rewrites, and regeneration happen only in explicitly named mutating recipes
  (`just format all`, `just format file …`, and so on).
- **Blocking versus summarizing.** Only recipes named `summarize-*` may be
  lenient about lint findings, and even they must fail on a missing tool, a
  version mismatch, or a configuration error. Any other lint, docs, or TODO
  recipe that stops returning nonzero on findings is Important.
- **Aggregate contracts.** The dependency sets of `build all`,
  `test all-standard`, `test all-validation`, `test all-sanitizers`, and
  `test all` are pinned by `Scripts/verify-just-recipe-contracts.sh` and
  described in `reference/ValidationRecipes.md`. Changing an aggregate means
  changing all three together. The contract script also rejects obsolete
  variant names and any `HEAVY_VALIDATION` reference; do not reintroduce
  them.
- **Version checks first.** Lint, format, documentation, and TODO recipes run
  the relevant version-verification script before invoking the tool.
- **Release recipes** invoke the real validators
  (`Scripts/verify-api-stability.sh`,
  `Scripts/verify-swift-package-index-metadata.sh`,
  `Scripts/release-rehearsal.sh`). A recipe that echoes success, skips a
  validator, or publishes anything (tags, releases, Package Index submission)
  is Important.
