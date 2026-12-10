# Review instructions: regression-first baseline probe

These checks add to the root `REVIEW.md` and `IntegrationTests/REVIEW.md` for
changes under `IntegrationTests/BaselineProbe/`. The probe builds one unedited
source tree against the audited revision `813c52e` and against the working
tree, and requires a different answer from each.

- **Only API that existed at `813c52e`.** The probe may use `XPCEncoder`,
  `XPCDecoder`, their string key and value strategies as they existed then,
  and `efficientlyEncodeBinaryData(_:count:)`. Any use of
  `XPCDecoder.ResourceLimits`, `Int128`/`UInt128` coding, `.passthrough`, or
  another API added by the remediation program breaks the old-revision build
  and is Important. If a new check needs newer API, it belongs in the
  current-revision suites or the fuzzing harness instead.
- **Disjoint expectations.** Every defect check declares the outcomes it
  requires at each revision, and those two sets must be disjoint, or the check
  could pass at both revisions and prove nothing. Every `control/*` check must
  declare identical sets. The inventory validation that enforces this must not
  be relaxed.
- **Controls stay.** The four `control/*` checks show that the probe was not
  simply broken or built against the wrong revision. Removing or weakening one
  is Important.
- **Both halves build in debug.** The unaligned-load defect is undefined
  behavior that an optimized build may complete silently. Switching either
  half to release, or building the halves differently, invalidates the
  comparison.
- **Pinned revision.** `Scripts/run-baseline-evidence.sh` resolves `813c52e`,
  verifies its tree hash, and extracts it with `git archive` without touching
  the checkout. It must keep failing clearly on a shallow clone rather than
  testing the wrong source. The manifest's `path: "../.."` dependency is
  load-bearing: the same manifest, unedited, must build next to either
  library.
- **Safe demonstrations only.** A check must be deterministic and must never
  describe memory the probe does not own. The `(non-nil pointer, negative
  count)` case is deliberately excluded because at `813c52e` it reads past a
  real allocation.
- **Budget checks** accept any terminating outcome because which resource
  gives out first depends on the host, but they must still exclude
  `unexpectedExit`, which is how a broken probe reports itself.
- A new or removed check updates the table and the finding count in
  `IntegrationTests/BaselineProbe/README.md`, and names the issue whose defect
  it reproduces.
