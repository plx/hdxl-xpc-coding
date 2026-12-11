# Review instructions: GitHub configuration and workflows

These checks add to the root `REVIEW.md` for changes under `.github/`.

## Required-check contract

- The `name:` of each job in `workflows/swift.yml` (the `Supported
  Configuration` workflow) is a required status-check context in the
  `Protect main` ruleset. Renaming, adding, or removing a required job must
  update `rulesets/protect-main.json`, `reference/ContinuousIntegration.md`,
  `reference/MainBranchProtection.md`, and the "15 protected checks" count in
  `CONTRIBUTING.md` in the same pull request, and the live ruleset must be
  updated and checked with `Scripts/verify-main-ruleset.sh`. A rename that
  touches only the workflow leaves `main` with a requirement nothing reports,
  which is Important.
- `rulesets/protect-main.json` is the declarative copy of the live ruleset.
  Adding bypass actors, dropping required checks, disabling up-to-date
  enforcement, or removing the deletion and force-push rules is Important.
  Zero required approvals is a recorded maintainer decision; do not report it.

## Workflow hygiene

- Every `uses:` is pinned to a full 40-character commit SHA with a trailing
  version comment. A tag or branch reference is Important. A Dependabot bump
  keeps the SHA form and updates the comment.
- Workflows default to `permissions: contents: read`. Any widening is
  job-scoped and justified. Workflows never approve pull requests.
- Checkout uses `persist-credentials: false`. Jobs that resolve pinned
  revisions or scan history use `fetch-depth: 0`.
- Never interpolate attacker-controllable event data (pull request titles,
  bodies, branch names) directly into a `run:` script; pass it through an
  environment variable. Do not introduce `pull_request_target`.
- Release tag filters must match the repository's bare-semver tags (for
  example `0.1.0`, with no `v` prefix) described in `RELEASING.md`.

## Supported toolchain in CI

- macOS jobs run on `macos-26` and select
  `/Applications/Xcode_26.6.app/Contents/Developer` explicitly through
  `DEVELOPER_DIR`; they never rely on the runner's default Xcode. Each job
  verifies the support policy before building.
- Builds use `-warnings-as-errors` where they do today.

## Fail-closed jobs

- No `continue-on-error` on any gate. Commands piped to `tee` run under
  `set -o pipefail`.
- Every job sets `timeout-minutes`.
- Steps call the canonical `Scripts/` implementation rather than inlining
  gate logic.
- Uploaded artifacts are diagnostic evidence with short retention (14 days),
  not release artifacts.

## Security and scheduled workflows

- `workflows/security.yml` runs the pinned Gitleaks version, verifies its
  SHA-256 digest, scans every reachable commit (`--log-opts=--all`, full
  history), and uses no baseline or allowlist. Weakening any of those is
  Important.
- `workflows/codeql.yml` is the advanced setup: build-free Actions analysis
  and a manual Xcode 26.6 iOS build for Swift. Default setup stays disabled so
  the two do not conflict.
- `workflows/fuzzing.yml` runs the long campaign on a schedule and on manual
  dispatch. Dispatch inputs must stay bounded, and the campaign keeps its
  controls and durable counterexample artifacts.

## Templates and automation

- `pull_request_template.md` sections are referenced by `CONTRIBUTING.md`.
  Keep the two in step, and keep the regression-first, validation,
  compatibility-impact, and sensitive-data items.
- `dependabot.yml` keeps weekly checks for the pinned GitHub Actions.
