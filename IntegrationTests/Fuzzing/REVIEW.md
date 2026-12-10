# Review instructions: deterministic fuzzing harness

These checks add to the root `REVIEW.md` and `IntegrationTests/REVIEW.md` for
changes under `IntegrationTests/Fuzzing/`. `IntegrationTests/Fuzzing/README.md`
describes the harness; this file lists what a review must hold it to.

## Corpus

- The reviewed origin of the corpus is the typed Swift source in
  `Sources/XPCCodingFuzzing/HistoricalCorpus.swift`; `Corpus/*.json` is its
  durable, replayable form. A JSON change without the matching Swift change
  (or the reverse) fails `corpus verify` and is a finding. JSON regenerated
  with `corpus regenerate` must be reviewed as a diff of expectations, not
  accepted because it matches current output.
- Historical reproducers are never deleted or weakened. That includes
  `keys/collision-9` and `keys/collision-10`, which guard against an oracle
  that confuses Swift canonical equivalence with XPC byte identity.
- A pull request that adds or removes cases updates the theme table and total
  in `IntegrationTests/Fuzzing/README.md`.
- Budget cases derive every non-target ceiling from the case's own observed
  count, so only the named resource can bind, and a rejection must name that
  exact public `ResourceLimits` property.
- Pointer cases never claim more bytes than the probe's initialized extent. A
  larger count would be undefined behavior, not a test.
- `deliberate-hang` is excluded from the ordinary corpus run and exercised
  only by `verify-timeout` and `verify-memory`.

## Expectations

- The three strengths keep their meaning: `pass` requires success and every
  assertion, `reject` requires a public `DecodingError` or `EncodingError`, and
  `tolerant` accepts either but forbids a crash, trap, hang, internal error
  type, or breached bound. Downgrading a case to `tolerant` to make a run green
  is Important.
- Every probe asserts the XPC kinds it observes (`xpc_get_type`), not just
  round-trip equality.
- Mutation rewrites typed descriptor fields rather than bytes. A mutated case
  recomputes any expectation that is a function of content (128-bit byte
  count, budget over or under, pointer/count validity, cyclic versus shared)
  and weakens to `tolerant` where it cannot. Inheriting an ancestor's verdict
  unchanged is a finding.
- A crash, trap, timeout, CPU overrun, or footprint overrun is always a
  failure, never a finding to triage later.

## Determinism and replay

- Generation uses the written-out SplitMix64. `SystemRandomNumberGenerator`
  and standard-library seeded generators are not acceptable substitutes,
  because their sequences are not a stability contract.
- Each case seed derives from the root seed and the case index alone, so any
  case replays without generating its predecessors. Every diagnostic prints
  the seed.
- Minimization enumerates reductions deterministically and accepts a
  candidate only when it fails at least as severely; minimizing the same input
  twice yields the same artifact. It preserves `reject` verdicts and weakens a
  `pass` verdict whose decoded text no longer describes the reduced bytes.
- Replay always crosses the process boundary.

## Scripts and tuning

`Scripts/run-fuzzing-smoke.sh` is the pull-request recipe and
`Scripts/run-fuzzing-campaign.sh` the scheduled one. Both build in release
with warnings as errors and run the controls before the campaign. Raising a
default bound or shrinking the smoke population needs a stated reason in the
pull request.
