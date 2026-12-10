# Review instructions: benchmarks

These checks add to the root `REVIEW.md` for changes under `Benchmarks/`.
`XPCCodingBenchmarks` is a release-only microbenchmark executable that
produces the evidence the inlining and performance policies require.
`Benchmarks/README.md` describes how to run and compare it.

- **Client optimization boundary.** The harness uses a plain
  `import XPCCoding`, never `@testable`, so it measures exactly what package
  clients get. A benchmark that needs internal access, or a library change made
  only so the benchmark can reach something, is a finding.
- **Work must be observable.** Every timed operation's result feeds the
  reported checksum so the optimizer cannot discard it. A new scenario whose
  result is not consumed measures nothing and is Important for performance
  evidence.
- **Stable scenario names.** The comparator fails when either report lacks a
  scenario, and the policy documents cite scenario names (for example
  `collections/large-dictionary/encode`). Renaming or removing a scenario
  breaks comparison across revisions, so the pull request must say so and
  update every document that cites the old name.
- **Report schema.** A change to the JSON report's shape increments
  `schemaVersion` everywhere a report is constructed (the runner and the CLI's
  self-test fixtures) and keeps the comparator's schema-mismatch check. The
  recorded environment (OS, architecture, hardware model, Swift and Xcode
  versions, measured and harness commits, dirty state, and the `-O` release
  configuration) must stay; evidence without it cannot be compared.
- **Audit-baseline build.** Code behind `#if BENCHMARK_AUDIT_BASELINE` exists
  so the current harness still compiles against revision `813c52e`. It may
  omit only API that revision lacked (the decoder resource-limit argument) and
  must not change what is measured.
- **Bounded calibration.** Large payloads keep bounded batch sizes so
  calibration does not become a memory-pressure test.
- **Smoke stays small.** CI runs only the scenarios marked
  `includedInSmokeRun`, with short samples, to catch build, execution, schema,
  and checksum failures. Keep that set representative and short. Do not
  turn median thresholds into a CI gate; shared runners are too noisy for
  that.
- **Evidence claims.** A pull request that cites benchmark results names the
  measured revisions and the shared harness revision, used the same machine
  for baseline and candidate, and ran a release build. Comparing reports
  produced by different harness revisions is not valid evidence.
