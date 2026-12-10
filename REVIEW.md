# Review instructions

These instructions tailor code review for `hdxl-xpc-coding`, the Swift package
that vends `XPCCoding`: a `Codable` encoder/decoder pair that maps Swift values
to and from `xpc_object_t` trees for applications and XPC services that are
built, configured, and deployed together on one Apple host. General project
context belongs in `AGENTS.md` and the `reference/` documents; this file only
changes what a review flags and how severely.

This root file is deliberately self-sufficient. Subdirectory `REVIEW.md` files
under `Sources/XPCCoding/`, `IntegrationTests/`, `Benchmarks/`, `Scripts/`,
`commands/`, `.github/`, `reference/`, and `Tools/SPIManifestValidator/` add
area-specific checks on top of it. Test guidance lives here because review
tooling skips `REVIEW.md` files inside directories named `Tests`.

Repository paths in every `REVIEW.md` are written as code spans, never as
Markdown links: a link to a file that a pull request modifies can make the
review skip the whole `REVIEW.md`. Keep it that way when editing these files.

## What Important means here

Mark a finding Important when the change would:

- silently lose, alter, or alias data: a value that no longer round-trips
  exactly under a total strategy (`.percentEscape`, `.useDataRepresentation`,
  numeric, and `Data` paths); two distinct Swift keys that collide under
  `.percentEscape`; or a numeric narrowing that rounds, truncates, or clamps
  instead of throwing;
- let decoder input crash, trap, hang, recurse without bound, or allocate
  before the relevant resource-limit check. XPC input can cross a privilege
  boundary even on one host, and same-build scope never relaxes
  malformed-input handling;
- introduce undefined behavior: a typed (aligned) load from XPC-managed
  storage, a read past a pointer/count extent, a pointer escaping its
  `withUnsafe…`/`withCString` closure, or an unvalidated pointer/count pair
  reaching libxpc;
- change an emitted or accepted XPC object kind, scalar value, byte layout,
  string transform, container shape, standard-library schema, or error
  classification without updating `reference/WireFormat.md` and the same-build
  fixtures in the same pull request;
- change the public Swift source API without the policy steps listed under
  "Always check" below;
- expose an internal type (`_XPCEncoder`, `_XPCDecoder`, the container
  classes, internal error enums) through public API or a thrown error;
- make concurrency unsound: a new `@unchecked Sendable`, `nonisolated(unsafe)`,
  global or static mutable state, or mutable state shared through `XPCCodec`;
- weaken a gate: a known issue or expected failure on a green run,
  `continue-on-error`, an ignored exit status, a lowered coverage floor or
  benchmark threshold without a reviewed rationale, a removed negative control
  or self-test, an unpinned tool or GitHub Action, or a fixture or fuzz corpus
  regenerated so that it now matches defective output; or
- leave the toolchain and platform pins inconsistent across `Package.swift`,
  `reference/SupportPolicy.md`, `Scripts/verify-support-policy.sh`, the CI
  workflows, and `README.md`.

Naming, style, file placement, doc-comment wording, test readability, and
refactoring suggestions are Nit at most. A documentation claim that
contradicts the code or a gate script is Important only when a caller would
rely on it to stay safe or correct (a resource limit, an error case, a
pointer/count contract, a compatibility promise); otherwise it is a Nit.

A defect that the pull request neither introduces nor worsens is
Pre-existing, even in lines the pull request touches.

## Cap the nits

Report at most five Nits per review. Prefer Nits that would mislead a future
maintainer over cosmetic ones.

## Do not report

- Anything CI already enforces: swift-format layout, SwiftLint rules
  (including force unwraps and force tries in production code), missing
  documentation comments on public declarations, unresolved DocC symbol links,
  warnings under `-warnings-as-errors`, `.inlining-annotations.allowlist`
  line drift, api-digester source breaks, and source-coverage ratios. Do
  report a change that weakens or bypasses one of those gates.
- The mixed implementation and test styles described in
  `reference/ProjectHistory.md`. The legacy suites under
  `Tests/XPCCodingTests/LegacyTests/` and the two inventories of test types
  are known. Flag style only when the pull request adds a new inconsistency in
  code it introduces.
- The deliberate lossiness of the `.assumeAbsent` key and value strategies
  when tests assert the exact truncation and collision outcomes. That is the
  documented, retained minimum-overhead behavior.
- The absence of a wire-format version, message envelope, runtime negotiation,
  previous-release compatibility decoder, or support for persistence, network
  transport, or independently versioned peers. These are explicit non-goals.
  `.throwOnDiscovery` and `.useDataRepresentation` for keys are impossible by
  design (`reference/EmbeddedNullByteHandling.md` explains why).
- Requests to support other Xcode or Swift versions, deployment targets below
  26.0, Intel hosts, x86_64 simulators, or other Apple platforms.
- The absence of `CODEOWNERS`, the zero-approval branch ruleset, and benchmark
  thresholds that are not CI gates. These are recorded maintainer decisions.
- Dated historical records describing a past state of the code:
  `reference/ProductionReadinessDueDiligence-2026-07-25.md`,
  `reference/ProductionReadinessIssueProgram.md`,
  `reference/ProductionReadinessRemediationGoal.md`, and the signed
  determination in `reference/UpstreamProvenance.md`.

## Always check

### Keep the compatibility axes separate

The project tracks three independent axes. Name which one or ones a change
moves, and check that it follows that axis's rules:

1. **Swift source API** (`reference/ApiStabilityPolicy.md`). A public addition
   needs a documentation comment that states its throws, preconditions, and
   ownership or lifetime rules; a `CHANGELOG.md` entry under
   `## [Unreleased]`; and black-box coverage in `Tests/XPCCodingPublicAPITests`
   or `IntegrationTests/PublicAPIConsumer`. An intentional break (permitted
   pre-1.0) additionally needs a **Removed** or **Changed** changelog entry
   with a migration, a `reference/MigrationGuide.md` update when a caller
   recipe changes, and a *later* commit in the same pull request that advances
   `Scripts/api-baseline.env` (revision and tree hash) to the commit containing
   the break. A baseline advanced in the same commit as the break, advanced
   without a break, or advanced to a commit that does not contain the break is
   a finding.

   Any pull request that pins one of its own commit SHAs (the API baseline,
   the coverage baseline in `Scripts/source-coverage-policy.json`, or
   benchmark evidence quoted in `reference/`) must be merged with a merge
   commit. A squash or rebase merge orphans the pinned SHA, and the gates that
   resolve it fail later. Say so in the review summary when such a pin
   appears.
2. **XPC object representation** (`reference/WireFormat.md`, "Contribution
   rule"). The contract, the bidirectional fixtures in
   `Tests/XPCCodingTests/Fixtures/RepresentationFixtureTests.swift`, affected
   README or API documentation, and the changelog change in the same pull
   request as the implementation. Fixture expectations are reviewed constants:
   a diff that edits expectations to match new output without a matching
   contract change is Important. A reviewed representation change carries no
   format version; the pull request must say that every participating process
   rebuilds and redeploys together.
3. **Toolchain and platform support** (`reference/SupportPolicy.md`): Xcode
   26.6 (17F113), Apple Swift 6.3.3, tools version 6.3, Swift 6 language mode,
   arm64, and macOS, iOS, and Mac Catalyst 26.0. These pins move together, as
   a deliberate policy change, or not at all.

### Facade and implementation split

`XPCEncoder` and `XPCDecoder` conform to `TopLevelEncoder` and
`TopLevelDecoder` only, and delegate to the internal `_XPCEncoder` and
`_XPCDecoder`. Flag any change that makes a facade conform to `Encoder` or
`Decoder`, makes an `_XPC*` type or container visible outside the module, or
gives `XPCCodec` mutable coder references again. `XPCCodec` stores only its
immutable `Configuration`; facades snapshot their strategies, resource limits,
and `userInfo` into locals at the start of every operation.

### Package manifest

The root `Package.swift` declares no dependencies; documentation builds with
the toolchain's own DocC rather than the Swift-DocC plugin
(`reference/ApiDocumentation.md` explains why). Adding a package dependency
is a project-level decision that needs explicit justification. Every target
keeps the Swift 6 language mode and the `StrictConcurrency` setting, and the
`XPCCoding` product vends only the `XPCCoding` target.

### Strings, keys, and embedded nulls

Any change touching string keys or values must preserve the semantics in
`reference/EmbeddedNullByteHandling.md` and `reference/WireFormat.md`:

- the percent-escape grammar is exactly `%00` for U+0000 and `%25` for `%`;
  decoding is single-pass and non-recursive, and rejects every other `%`
  sequence (`%`, `%0`, `%GG`, `%41`);
- external UTF-8 is validated strictly at its exact byte length and is never
  repaired with U+FFFD;
- encoder key writes and decoder key lookups apply the same transform for a
  given strategy pair;
- `.assumeAbsent` and `.passthrough` dispatch before any null or percent scan
  or escaped copy (a measured performance property); and
- the default (`.standard`) configurations of `XPCCodec`, `XPCEncoder`, and
  `XPCDecoder` stay mutually compatible and safe (`.percentEscape` for keys and
  values).

### Errors

Decoding uses exactly the documented taxonomy, at the most specific coding
path: an absent key is `keyNotFound`; explicit XPC null for a nonoptional is
`valueNotFound`; the wrong XPC kind is `typeMismatch`; the right kind with a
bad length, range, content, UTF-8, escape grammar, or an exhausted resource
limit is `dataCorrupted`. XPCCoding-originated encoding failures are
`EncodingError.invalidValue` with the active coding path. Errors thrown by a
caller's `Codable` implementation propagate unchanged and are never wrapped.
Internal error enums appear only as an error context's `underlyingError`.

### Evidence that matches the claim

- A defect fix needs a regression test that fails before the fix and passes
  after it; the pull request template asks for the failing-before revision and
  command. A fix without one, or with a test that would also have passed
  before the fix, is a finding.
- A performance claim, and any added or removed `@inlinable`,
  `@usableFromInline`, or `@inline(__always)`, needs same-machine release
  benchmark evidence per `reference/InliningPolicy.md` and
  `Benchmarks/README.md`, an adjacent rationale comment, and a matching
  `.inlining-annotations.allowlist` entry.
- A user-visible change updates `CHANGELOG.md` under `## [Unreleased]`;
  otherwise the pull request states why no entry is needed.

### Provenance

Files that `reference/UpstreamProvenance.md` maps as derived from CodableXPC
carry the "Derived from CodableXPC; substantially modified by hdxl-xpc-coding
contributors." header. Removing that header from a derived file, or moving
derived code into a new file without carrying the header and updating the
provenance file map, is Important because it breaks Apache-2.0 notice
compliance. Do not add the header to locally authored files.

## Tests

Review tooling skips `REVIEW.md` files inside `Tests/`, so these checks live
here and apply to every change under `Tests/`.

- `Tests/XPCCodingPublicAPITests` and `IntegrationTests/PublicAPIConsumer`
  must not use `@testable import XPCCoding` or an `@_spi` import; they are the
  black-box proof that the public API suffices. `Tests/XPCCodingTests` may use
  `@testable`.
- Zero known issues: no `withKnownIssue`, `XCTExpectFailure`, or other
  expected-failure marker on a green run. A temporarily unfixable defect is a
  skipped test with a linked issue, never a known issue.
- Intentionally lossy behavior is asserted exactly: the precise truncated
  value or collided dictionary, plus inequality with the source value. A test
  that only checks that a lossy path does not throw is too weak.
- Error-path tests assert the specific `DecodingError` or `EncodingError` case
  and its coding path, not merely that something was thrown.
- Round-trip tests of string-bearing values cover
  `XPCCodec.Configuration.allCases`, or say why a narrower set suffices, and
  assert exact equality under the safe strategies.
- Embedded-null probes never print raw NUL bytes: they compare UTF-8 byte
  arrays and use null-free labels in test names. The canonical test runner
  fails the run when a raw NUL reaches its output.
- Representation fixtures follow `reference/WireFormat.md`'s "Fixture
  derivation rules": decoder inputs are built with XPC creation APIs, never by
  calling `XPCEncoder`; dictionary order is sorted only for comparison; finite
  doubles compare exactly with signed zero distinguished; NaNs compare by
  classification.
- Exit tests (`#expect(processExitsWith:)`) may skip only their subprocess copy
  under AddressSanitizer or ThreadSanitizer, and only when an in-process
  equivalent still runs. A broader sanitizer skip is a finding.
- Assertions must not depend on XPC dictionary enumeration order, `Set`
  iteration order, or `Dictionary` iteration order.
- Force unwraps in tests are acceptable only for fixed literals or values
  proven valid by construction.
- A new production behavior should be reachable from tests without widening
  production visibility for testing's sake; flag `internal` members made
  `public`, or `private` members made `internal`, solely for a test.

## Documentation at the repository root

- The Swift snippets in `README.md`'s "Quick start" and "Put the root in an
  application message" sections are compiled as the leading content of
  `IntegrationTests/PublicAPIConsumer/Sources/XPCCodingPublicAPIConsumer/READMEQuickStart.swift`
  and `READMEApplicationMessage.swift` in the same directory. No script diffs
  them, so a change to either side must update the other verbatim.
- Numbers quoted in prose (resource limits, the required-check count, fuzz
  corpus counts, coverage baselines, tool versions and digests) must match
  their source of truth in code, scripts, or configuration.
- `CHANGELOG.md` follows Keep a Changelog: new entries go under
  `## [Unreleased]`, and released sections are not rewritten.
- `CONTRIBUTING.md`, `RELEASING.md`, and `SECURITY.md` describe enforced
  process. A change there that contradicts a script, workflow, or ruleset is a
  finding against whichever side is wrong.
