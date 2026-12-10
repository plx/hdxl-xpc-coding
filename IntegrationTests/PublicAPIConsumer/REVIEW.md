# Review instructions: public API consumer

These checks add to the root `REVIEW.md` and `IntegrationTests/REVIEW.md` for
changes under `IntegrationTests/PublicAPIConsumer/`. This package is the
external-module proof that the public API is sufficient on its own;
`Scripts/verify-public-api.sh` builds and runs it and type-checks the
compile-fail probes.

- **Plain import only.** Sources use `import XPCCoding`. An `@testable` or
  `@_spi` import defeats the purpose and is Important, even though the script
  also rejects it.
- **README mirrors.**
  `Sources/XPCCodingPublicAPIConsumer/READMEQuickStart.swift` and
  `READMEApplicationMessage.swift` begin with the exact Swift snippets from
  `README.md`'s "Quick start" and "Put the root in an application message"
  sections; verification helpers follow the mirrored part. No script diffs the
  two, so a change on either side must be made verbatim on the other. Flag any
  drift.
- **Compile-fail probes fail for the stated reason.** Each file in
  `CompileFailProbes/` must fail type-checking with the specific diagnostic
  `Scripts/verify-public-api.sh` expects: `_XPCEncoder` cannot be found from
  an external module, and the mutable `XPCEncoder`/`XPCDecoder` facades do not
  conform to `Sendable`. A probe
  that fails for an unrelated reason (a typo, a missing import, a changed
  initializer) proves nothing. When a probe or its expected diagnostic
  changes, check that the pair still pins the intended property.
- **New public API gets a consumer.** A new public type, member, or protocol
  is exercised here or in `Tests/XPCCodingPublicAPITests`. A new public
  guarantee about what must *not* compile (a type that must stay non-`Sendable`
  or internal) belongs in a new compile-fail probe.
- The manifest keeps the same three 26.0 platform declarations and Swift 6
  language mode as the root package. Do not narrow them to make a consumer
  compile.
