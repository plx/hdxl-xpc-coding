# Review instructions: gate and helper scripts

These checks add to the root `REVIEW.md` for changes under `Scripts/`. These
scripts are the canonical implementation of every quality gate: CI jobs,
`just` recipes, and the contributor documentation all call the same script,
so a script defect is a gate defect.

## One implementation, fail-closed

- A gate's logic lives in exactly one script. Flag a pull request that copies
  gate logic into workflow YAML, a `just` recipe, or a second script instead
  of calling the canonical one.
- Scripts start with `#!/usr/bin/env bash` and `set -euo pipefail`, quote every
  expansion, and report failures through a `fail` helper that exits nonzero.
  `|| true`, an unchecked pipeline, a swallowed exit status, or a missing tool
  treated as success is Important.
- Scripts verify the toolchain or tool version they rely on before doing work
  (`verify-support-policy.sh`, `verify-swift-format-version.sh`,
  `verify-swiftlint-version.sh`).
- Temporary state uses `mktemp` plus a `trap … EXIT` cleanup, removes paths
  with `rm -rf --`, and never writes into the checkout outside `.build/` or a
  caller-supplied output directory. Instrumented and extracted builds use
  their own scratch paths.
- Scripts that need full Git history (`verify-api-stability.sh`,
  `run-baseline-evidence.sh`) must fail with a specific message on a shallow
  clone rather than test the wrong revision.
- Scripts run on macOS with the BSD userland, and contributors may run them
  with the stock bash 3.2. Avoid GNU-only flags (`sed -i` without a suffix
  argument, `grep -P`, GNU `date`/`stat` options) and bash 4+ features
  (`mapfile`, associative arrays, `${var,,}`) unless the script guarantees a
  newer shell.

## Self-tests and negative controls

- Detectors with a `self-test` mode (`run-tests-with-zero-known-issues.sh`,
  `verify-source-coverage.sh`, `generate-source-coverage.sh`,
  `verify-just-recipe-contracts.sh`) must keep a positive and a negative case
  for every rule. A new or changed detector rule needs a matching self-test
  case; a self-test that can no longer fail is Important.
- `run-tests-with-zero-known-issues.sh` must keep rejecting `withKnownIssue`
  and `XCTExpectFailure` in first-party sources, known-issue or
  expected-failure markers in output, raw NUL bytes in output, and a run with
  no passing summary.
- Sanitizer scripts append `halt_on_error=1` after caller-supplied options and
  never add suppressions. Analyzers are never combined in one run.

## Pinned inputs

Each pin below is a reviewed decision, and its documentation changes with it:

- `install-ci-quality-tools.sh`: exact versions and SHA-256 digests of just,
  ripgrep, and SwiftLint. Update `reference/ContinuousIntegration.md`,
  `reference/SwiftLint.md`, and `CONTRIBUTING.md` with any version change. A
  removed or unchecked digest is Important.
- `api-baseline.env`: the revision and its tree hash move together, only to
  accept a documented source break (see the root file).
- `source-coverage-policy.json`: the baseline revision, tree, toolchain, and
  counts describe a real measured report. Lowering a floor to accept a
  regression is Important unless the pull request gives a reviewed rationale
  for the new floor.
- `.inlining-annotations.allowlist` (at the repository root, checked by
  `verify-inlining-annotations.sh`): every entry names an exact line and
  carries a measured rationale.

A pin that refers to a commit introduced by the same pull request needs a
merge-commit merge; the root file explains why.

## Repository-administration scripts

`verify-main-ruleset.sh` and similar scripts read GitHub state through `gh
api`. They must stay read-only, never print tokens or authentication headers,
and compare against the checked-in `.github/rulesets/protect-main.json`.
