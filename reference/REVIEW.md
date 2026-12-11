# Review instructions: reference documents

These checks add to the root `REVIEW.md` for changes under `reference/`.

## Know which kind of document changed

- **Normative contracts and policies** must describe what the code, scripts,
  workflows, and configuration actually do: `WireFormat.md`,
  `EmbeddedNullByteHandling.md`, `ApiStabilityPolicy.md`, `SupportPolicy.md`,
  `InliningPolicy.md`, `ValidationRecipes.md`, `ContinuousIntegration.md`,
  `MainBranchProtection.md`, `RepositorySecurity.md`, `SanitizerTesting.md`,
  `SwiftLint.md`, `SwiftFormat.md`, `ApiDocumentation.md`,
  `SwiftPackageIndex.md`, and `MigrationGuide.md`. Changing one is changing
  policy: the implementing code, script, or configuration change belongs in
  the same pull request, and a contract that drifts from the implementation
  is a finding against whichever side is wrong.
- **The audit definition** in `PostRemediationProductionReadinessAudit.md` is
  the release GO/NO-GO gate. Loosening a phase, a verdict rule, or required
  evidence weakens the release gate and is Important.
- **Dated historical records** (`ProductionReadinessDueDiligence-2026-07-25.md`,
  `ProductionReadinessIssueProgram.md`, `ProductionReadinessRemediationGoal.md`,
  the signed determination in `UpstreamProvenance.md`, and the narrative in
  `ProjectHistory.md`) describe a past state. Do not report them for
  disagreeing with current code. Do flag edits that rewrite their findings,
  dates, or verdicts instead of adding a clearly dated note.

## Specific checks

- `WireFormat.md` and the fixtures in
  `Tests/XPCCodingTests/Fixtures/RepresentationFixtureTests.swift` change
  together (see its "Contribution rule"). A contract edit with no fixture or
  implementation change, or the reverse, is Important unless the edit is
  purely editorial.
- Keep the three compatibility axes in their own documents: source API in
  `ApiStabilityPolicy.md`, representation in `WireFormat.md`, and toolchain
  and platforms in `SupportPolicy.md`. Prose that ties a representation change
  to a semver bump, or promises cross-release, persistent, or network
  compatibility, contradicts the project's scope.
- Quoted evidence (benchmark percentages, coverage counts, annotation counts,
  corpus sizes, required-check lists) names the revision, toolchain, and,
  for performance, the hardware it came from. Editing a measured number
  without new evidence, or mixing numbers from different runs into one table,
  is a finding.
- Status language tied to an issue ("tracked by #N", "can lose data", "not yet
  implemented") goes stale when that issue closes. Flag stale status in text
  the pull request touches, and flag a pull request that resolves an issue
  without updating text that cites it.
- `MigrationGuide.md` sections are per release, with before and after code
  that compiles against the respective APIs, and agree with `CHANGELOG.md`.
- `UpstreamProvenance.md`'s file map changes whenever a derived file is
  split, renamed, merged, or deleted under `Sources/` or `Tests/`.
- Commands shown in these documents must exist and use the canonical scripts
  and `just` recipe names; a renamed script or recipe needs every reference
  updated.
